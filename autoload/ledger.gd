extends Node

const LOG_NAME: String = "captains_log.cfg"
const LOG_PATH: String = "user://" + LOG_NAME
const LOG_TEMP: String = LOG_PATH + ".tmp"
const LOG_VERSION: int = 1

const RULES_PATH: String = "res://data/voyage_rules_default.tres"
const RANKS_PATH: String = "res://data/rank_table.tres"
const REALMS_PATH: String = "res://data/realm_table.tres"
const FLEET_PATH: String = "res://data/fleet_book.tres"
const CHEST_PATH: String = "res://data/chest_rewards.tres"
const WHEEL_PATH: String = "res://data/wheel_rewards.tres"

const REVEAL: StringName = &"reveal"
const SHIELD: StringName = &"shield"
const SKIP: StringName = &"skip"
const POWER_UP_KEYS: Array[StringName] = [REVEAL, SHIELD, SKIP]

const XP_BOOST_MULTIPLIER: int = 2

var rules: VoyageRules = null
var ranks: RankTable = null
var realms: RealmTable = null
var fleet: FleetBook = null
var chest_rewards: RewardTable = null
var wheel_rewards: RewardTable = null

var coins: int = 0
var ranking: RankBook = null
var records: Records = null

var ship_id: StringName = &""
var captain_id: StringName = &""
var ships_owned: Array[StringName] = []
var captains_owned: Array[StringName] = []

var power_ups: Dictionary = {}
var xp_boost_until: int = 0
var current_streak: int = 0
var last_bet: int = 0

var chest_claimed_on: String = ""
var wheel_spun_on: String = ""

var sound_on: bool = true
var music_on: bool = true
var haptics_on: bool = true
var adult_confirmed: bool = false

var open_voyage: Voyage = null
var open_voyage_realm: int = 0

var rng: RandomNumberGenerator = null

var _purser: Purser = null


class Purser extends RefCounted:
	var _cfg: ConfigFile = ConfigFile.new()
	var loaded: bool = false

	func read(path: String) -> bool:
		_cfg = ConfigFile.new()
		var err: Error = _cfg.load(path)
		loaded = err == OK
		return loaded

	func write(path: String, temp: String, dir_name: String) -> bool:
		var err: Error = _cfg.save(temp)
		if err != OK:
			push_error("Ledger: could not stage the captain's log (%d)." % err)
			return false

		var dir: DirAccess = DirAccess.open("user://")
		if dir == null:
			push_error("Ledger: cannot open user:// to commit the captain's log.")
			return false

		err = dir.rename(temp.get_file(), dir_name)
		if err != OK:
			push_error("Ledger: could not commit the captain's log (%d)." % err)
			return false
		return true

	func put(section: String, key: String, value: Variant) -> void:
		_cfg.set_value(section, key, value)

	func take_int(section: String, key: String, fallback: int) -> int:
		return int(_cfg.get_value(section, key, fallback))

	func take_float(section: String, key: String, fallback: float) -> float:
		return float(_cfg.get_value(section, key, fallback))

	func take_bool(section: String, key: String, fallback: bool) -> bool:
		return bool(_cfg.get_value(section, key, fallback))

	func take_text(section: String, key: String, fallback: String) -> String:
		return String(_cfg.get_value(section, key, fallback))


func _ready() -> void:
	rng = RandomNumberGenerator.new()
	rng.randomize()
	_load_tunables()
	_purser = Purser.new()
	load_log()


func load_log() -> void:
	var found: bool = _purser.read(LOG_PATH)
	if found and _purser.take_int("log", "version", 0) != LOG_VERSION:
		push_warning("Ledger: unknown log version, starting a fresh captain's log.")
		found = false

	if found:
		_read_all()
	else:
		_set_defaults()
		save()


func save() -> void:
	_write_all()
	_purser.write(LOG_PATH, LOG_TEMP, LOG_NAME)


func reset() -> void:
	_set_defaults()
	save()
	Crier.log_reset.emit()
	Crier.purse_changed.emit(coins)
	Crier.power_ups_changed.emit(count_of(REVEAL), count_of(SHIELD), count_of(SKIP))


func earn(amount: int) -> void:
	if amount <= 0:
		return
	coins += amount
	save()
	Crier.purse_changed.emit(coins)


func spend(amount: int) -> bool:
	if amount <= 0 or amount > coins:
		return false
	coins -= amount
	save()
	Crier.purse_changed.emit(coins)
	return true


func award_xp(amount: int) -> void:
	if amount <= 0:
		return

	var boosted: bool = is_xp_boosted()
	var granted: int = amount * XP_BOOST_MULTIPLIER if boosted else amount
	var climbed: Array[int] = ranking.absorb(granted)
	Crier.xp_gained.emit(granted, boosted)

	for reached: int in climbed:
		coins += ranks.coins_for_reaching(reached)
		Crier.rank_advanced.emit(reached, ranks.title_for(reached))

	if not climbed.is_empty():
		Crier.purse_changed.emit(coins)
		refresh_unlocks()
	save()


func refresh_unlocks() -> void:
	var best_multiplier: float = records.value_of(Records.HIGHEST_MULTIPLIER)
	var total_won: int = int(records.value_of(Records.TOTAL_WON))

	var fresh_ships: Array[StringName] = fleet.newly_earned(
		FleetEntry.Berth.SHIP, ships_owned, ranking.rank, best_multiplier, total_won
	)
	for entry_id: StringName in fresh_ships:
		ships_owned.append(entry_id)
		Crier.fleet_unlocked.emit(FleetEntry.Berth.SHIP, entry_id)

	var fresh_captains: Array[StringName] = fleet.newly_earned(
		FleetEntry.Berth.CAPTAIN, captains_owned, ranking.rank, best_multiplier, total_won
	)
	for entry_id: StringName in fresh_captains:
		captains_owned.append(entry_id)
		Crier.fleet_unlocked.emit(FleetEntry.Berth.CAPTAIN, entry_id)


func owns(berth: FleetEntry.Berth, entry_id: StringName) -> bool:
	if berth == FleetEntry.Berth.CAPTAIN:
		return captains_owned.has(entry_id)
	return ships_owned.has(entry_id)


func select(berth: FleetEntry.Berth, entry_id: StringName) -> bool:
	if not owns(berth, entry_id):
		return false
	if berth == FleetEntry.Berth.CAPTAIN:
		captain_id = entry_id
	else:
		ship_id = entry_id
	save()
	Crier.fleet_changed.emit(berth, entry_id)
	return true


func selected_id(berth: FleetEntry.Berth) -> StringName:
	if berth == FleetEntry.Berth.CAPTAIN:
		return captain_id
	return ship_id


func count_of(key: StringName) -> int:
	return int(power_ups.get(key, 0))


func grant_power_up(key: StringName, amount: int = 1) -> void:
	if not POWER_UP_KEYS.has(key) or amount <= 0:
		return
	power_ups[key] = count_of(key) + amount
	save()
	Crier.power_ups_changed.emit(count_of(REVEAL), count_of(SHIELD), count_of(SKIP))


func consume_power_up(key: StringName) -> bool:
	if count_of(key) <= 0:
		return false
	power_ups[key] = count_of(key) - 1
	save()
	Crier.power_ups_changed.emit(count_of(REVEAL), count_of(SHIELD), count_of(SKIP))
	return true


func grant(reward: Reward) -> void:
	if reward == null:
		return

	if reward.is_coins():
		coins += reward.amount
		Crier.purse_changed.emit(coins)
	elif reward.is_power_up():
		var key: StringName = reward.power_up_key()
		power_ups[key] = count_of(key) + reward.amount
		Crier.power_ups_changed.emit(count_of(REVEAL), count_of(SHIELD), count_of(SKIP))
	elif reward.kind == Reward.Kind.XP_BOOST:
		xp_boost_until = _now() + reward.amount * 60

	save()


func is_xp_boosted() -> bool:
	return xp_boost_until > _now()


func xp_boost_remaining() -> int:
	return maxi(xp_boost_until - _now(), 0)


func can_claim_chest() -> bool:
	return chest_claimed_on != _today()


func can_spin_wheel() -> bool:
	return wheel_spun_on != _today()


func mark_chest_claimed() -> void:
	chest_claimed_on = _today()
	save()


func mark_wheel_spun() -> void:
	wheel_spun_on = _today()
	save()


func seconds_until_reset() -> int:
	var now: Dictionary = Time.get_datetime_dict_from_system()
	var elapsed: int = int(now.hour) * 3600 + int(now.minute) * 60 + int(now.second)
	return maxi(86400 - elapsed, 0)


func stash_voyage(voyage: Voyage, realm: int) -> void:
	open_voyage = voyage
	open_voyage_realm = realm
	save()


func clear_voyage() -> void:
	if open_voyage == null:
		return
	open_voyage = null
	open_voyage_realm = 0
	save()


func enable_dev_mode() -> void:
	coins = 999999999
	ranking = RankBook.new(ranks, ranks.max_rank, 0)

	ships_owned = []
	for entry: FleetEntry in fleet.ships:
		ships_owned.append(entry.entry_id)
	captains_owned = []
	for entry: FleetEntry in fleet.captains:
		captains_owned.append(entry.entry_id)

	power_ups = {REVEAL: 99, SHIELD: 99, SKIP: 99}

	save()
	Crier.purse_changed.emit(coins)
	Crier.power_ups_changed.emit(count_of(REVEAL), count_of(SHIELD), count_of(SKIP))


func castaway_relief() -> int:
	var shortfall: int = rules.min_bet - coins
	if shortfall <= 0:
		return 0
	coins = rules.min_bet
	save()
	Crier.purse_changed.emit(coins)
	return shortfall


func note_safe_isle() -> void:
	current_streak += 1
	if records.submit(Records.LONGEST_STREAK, float(current_streak)):
		Crier.record_beaten.emit(Records.LONGEST_STREAK, float(current_streak))


func note_sinking() -> void:
	current_streak = 0
	save()


func note_collect(payout: int, multiplier: float) -> void:
	if records.submit(Records.HIGHEST_WIN, float(payout)):
		Crier.record_beaten.emit(Records.HIGHEST_WIN, float(payout))
	if records.submit(Records.HIGHEST_MULTIPLIER, multiplier):
		Crier.record_beaten.emit(Records.HIGHEST_MULTIPLIER, multiplier)
	records.submit(Records.TOTAL_WON, float(payout))
	refresh_unlocks()
	save()


func remember_bet(amount: int) -> void:
	last_bet = amount


func set_options(sound: bool, music: bool, haptics: bool) -> void:
	sound_on = sound
	music_on = music
	haptics_on = haptics
	save()
	Crier.options_changed.emit()


func confirm_adult() -> void:
	adult_confirmed = true
	save()


func _load_tunables() -> void:
	rules = _fetch(RULES_PATH, "VoyageRules") as VoyageRules
	if rules == null:
		rules = VoyageRules.new()

	ranks = _fetch(RANKS_PATH, "RankTable") as RankTable
	if ranks == null:
		ranks = RankTable.new()

	realms = _fetch(REALMS_PATH, "RealmTable") as RealmTable
	if realms == null:
		realms = RealmTable.new()

	fleet = _fetch(FLEET_PATH, "FleetBook") as FleetBook
	if fleet == null:
		fleet = FleetBook.new()

	chest_rewards = _fetch(CHEST_PATH, "RewardTable") as RewardTable
	if chest_rewards == null:
		chest_rewards = RewardTable.new()

	wheel_rewards = _fetch(WHEEL_PATH, "RewardTable") as RewardTable
	if wheel_rewards == null:
		wheel_rewards = RewardTable.new()


func _fetch(path: String, label: String) -> Resource:
	if not ResourceLoader.exists(path):
		push_error("Ledger: missing %s at %s — run tools/forge_data.gd." % [label, path])
		return null
	return load(path)


func _set_defaults() -> void:
	coins = rules.starting_purse
	ranking = RankBook.new(ranks, 1, 0)
	records = Records.new()
	ship_id = fleet.starter_id(FleetEntry.Berth.SHIP)
	captain_id = fleet.starter_id(FleetEntry.Berth.CAPTAIN)
	ships_owned = []
	captains_owned = []
	power_ups = {REVEAL: 0, SHIELD: 0, SKIP: 0}
	xp_boost_until = 0
	current_streak = 0
	last_bet = rules.default_bet
	chest_claimed_on = ""
	wheel_spun_on = ""
	open_voyage = null
	open_voyage_realm = 0
	sound_on = true
	music_on = true
	haptics_on = true
	adult_confirmed = false
	refresh_unlocks()


func _read_all() -> void:
	coins = _purser.take_int("purse", "coins", rules.starting_purse)

	var rank: int = _purser.take_int("rank", "level", 1)
	var xp: int = _purser.take_int("rank", "xp", 0)
	ranking = RankBook.new(ranks, rank, xp)
	xp_boost_until = _purser.take_int("rank", "xp_boost_until", 0)

	ship_id = StringName(_purser.take_text("fleet", "ship", ""))
	captain_id = StringName(_purser.take_text("fleet", "captain", ""))
	ships_owned = _split_ids(_purser.take_text("fleet", "ships_unlocked", ""))
	captains_owned = _split_ids(_purser.take_text("fleet", "captains_unlocked", ""))

	power_ups = {}
	for key: StringName in POWER_UP_KEYS:
		power_ups[key] = _purser.take_int("powerups", String(key), 0)

	open_voyage = null
	open_voyage_realm = 0
	if _purser.take_bool("voyage", "active", false):
		var dealt: Array[Isle] = []
		for piece: String in _purser.take_text("voyage", "spread", "").split("|", false):
			var isle: Isle = Isle.unpack(piece)
			if isle != null:
				dealt.append(isle)
		if dealt.size() == rules.isles_per_stage:
			var held := Voyage.new(rules, rng)
			held.resume(
				_purser.take_int("voyage", "bet", rules.default_bet),
				_purser.take_int("voyage", "stage", 0),
				_purser.take_int("voyage", "safe_picks", 0),
				_purser.take_float("voyage", "payout_factor", 1.0),
				_purser.take_int("voyage", "shields", 0),
				dealt
			)
			open_voyage = held
			open_voyage_realm = _purser.take_int("voyage", "realm", 0)

	chest_claimed_on = _purser.take_text("daily", "chest_claimed", "")
	wheel_spun_on = _purser.take_text("daily", "wheel_spun", "")

	records = Records.new()
	records.set_value(Records.HIGHEST_WIN, _purser.take_float("records", "highest_win", 0.0))
	records.set_value(
		Records.HIGHEST_MULTIPLIER, _purser.take_float("records", "highest_multiplier", 0.0)
	)
	records.set_value(Records.LONGEST_STREAK, _purser.take_float("records", "longest_streak", 0.0))
	records.set_value(Records.TOTAL_WON, _purser.take_float("records", "total_won", 0.0))
	current_streak = _purser.take_int("records", "current_streak", 0)

	last_bet = _purser.take_int("purse", "last_bet", rules.default_bet)
	sound_on = _purser.take_bool("options", "sound", true)
	music_on = _purser.take_bool("options", "music", true)
	haptics_on = _purser.take_bool("options", "haptics", true)
	adult_confirmed = _purser.take_bool("gate", "adult_confirmed", false)

	refresh_unlocks()
	if ship_id.is_empty() or not owns(FleetEntry.Berth.SHIP, ship_id):
		ship_id = fleet.starter_id(FleetEntry.Berth.SHIP)
	if captain_id.is_empty() or not owns(FleetEntry.Berth.CAPTAIN, captain_id):
		captain_id = fleet.starter_id(FleetEntry.Berth.CAPTAIN)


func _write_all() -> void:
	_purser.put("log", "version", LOG_VERSION)

	_purser.put("purse", "coins", coins)
	_purser.put("purse", "last_bet", last_bet)

	_purser.put("rank", "level", ranking.rank)
	_purser.put("rank", "xp", ranking.xp)
	_purser.put("rank", "xp_boost_until", xp_boost_until)

	_purser.put("fleet", "ship", String(ship_id))
	_purser.put("fleet", "captain", String(captain_id))
	_purser.put("fleet", "ships_unlocked", _join_ids(ships_owned))
	_purser.put("fleet", "captains_unlocked", _join_ids(captains_owned))

	for key: StringName in POWER_UP_KEYS:
		_purser.put("powerups", String(key), count_of(key))

	_purser.put("voyage", "active", open_voyage != null)
	if open_voyage != null:
		var pieces: PackedStringArray = []
		for isle: Isle in open_voyage.spread:
			pieces.append(isle.pack())
		_purser.put("voyage", "bet", open_voyage.bet)
		_purser.put("voyage", "stage", open_voyage.stage)
		_purser.put("voyage", "safe_picks", open_voyage.safe_count)
		_purser.put("voyage", "payout_factor", open_voyage.payout_factor())
		_purser.put("voyage", "shields", open_voyage.shields_held)
		_purser.put("voyage", "realm", open_voyage_realm)
		_purser.put("voyage", "spread", "|".join(pieces))

	_purser.put("daily", "chest_claimed", chest_claimed_on)
	_purser.put("daily", "wheel_spun", wheel_spun_on)

	_purser.put("records", "highest_win", records.value_of(Records.HIGHEST_WIN))
	_purser.put("records", "highest_multiplier", records.value_of(Records.HIGHEST_MULTIPLIER))
	_purser.put("records", "longest_streak", records.value_of(Records.LONGEST_STREAK))
	_purser.put("records", "total_won", records.value_of(Records.TOTAL_WON))
	_purser.put("records", "current_streak", current_streak)

	_purser.put("options", "sound", sound_on)
	_purser.put("options", "music", music_on)
	_purser.put("options", "haptics", haptics_on)
	_purser.put("gate", "adult_confirmed", adult_confirmed)


func _split_ids(packed: String) -> Array[StringName]:
	var ids: Array[StringName] = []
	if packed.strip_edges().is_empty():
		return ids
	for piece: String in packed.split(",", false):
		var trimmed: String = piece.strip_edges()
		if not trimmed.is_empty():
			ids.append(StringName(trimmed))
	return ids


func _join_ids(ids: Array[StringName]) -> String:
	var pieces: PackedStringArray = []
	for entry_id: StringName in ids:
		pieces.append(String(entry_id))
	return ",".join(pieces)


func _today() -> String:
	return Time.get_date_string_from_system()


func _now() -> int:
	return int(Time.get_unix_time_from_system())
