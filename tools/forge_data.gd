extends SceneTree

const OUT_DIR: String = "res://data"

var _forced: bool = false
var _written: int = 0
var _kept: int = 0


func _initialize() -> void:
	_forced = OS.get_cmdline_user_args().has("--force")

	_forge(OUT_DIR + "/voyage_rules_default.tres", _default_rules())
	_forge(OUT_DIR + "/voyage_rules_balanced.tres", _balanced_rules())
	_forge(OUT_DIR + "/rank_table.tres", _rank_table())
	_forge(OUT_DIR + "/realm_table.tres", _realm_table())
	_forge(OUT_DIR + "/fleet_book.tres", _fleet_book())
	_forge(OUT_DIR + "/chest_rewards.tres", _chest_rewards())
	_forge(OUT_DIR + "/wheel_rewards.tres", _wheel_rewards())

	print("forge_data: %d written, %d kept." % [_written, _kept])
	quit()


func _forge(path: String, res: Resource) -> void:
	if ResourceLoader.exists(path) and not _forced:
		print("forge_data: keeping %s (pass --force to overwrite)." % path)
		_kept += 1
		return

	var err: Error = ResourceSaver.save(res, path)
	if err != OK:
		push_error("forge_data: failed to write %s (%d)." % [path, err])
		return
	print("forge_data: wrote %s" % path)
	_written += 1


func _default_rules() -> VoyageRules:
	var rules := VoyageRules.new()
	rules.rules_id = &"default"
	rules.display_name = "Default (as specified)"
	rules.multipliers = [1.2, 1.5, 2.0, 3.0, 5.0]
	return rules


func _balanced_rules() -> VoyageRules:
	var rules := VoyageRules.new()
	rules.rules_id = &"balanced"
	rules.display_name = "Balanced (flat 90% return)"
	rules.multipliers = [1.35, 2.0, 3.0, 4.5, 6.8]
	return rules


func _rank_table() -> RankTable:
	return RankTable.new()


func _realm_table() -> RealmTable:
	var table := RealmTable.new()
	table.unlock_ranks = [1, 3, 5]
	return table


func _fleet_book() -> FleetBook:
	var book := FleetBook.new()

	book.ships = [
		_ship(&"starter", "Starter Ship", "Weathered, willing, and yours from the first tide.", 0),
		_ship(&"azure_crest", "Azure Crest", "Crisp sails and a captain's eye for the wind.", 2, false),
		_ship(&"black_pearl", "Black Pearl", "Black sails, blacker reputation.", 5),
		_ship(&"golden_galleon", "Golden Galleon", "Gilded from figurehead to rudder.", 10),
		_ship(&"red_raider", "Red Raider", "Crimson sails, gold skulls, first to the horizon.", 14),
		_ship(&"ghost_ship", "Ghost Ship", "It sails whether the wind agrees or not.", 20),
	]

	var golden_cook := _captain(&"golden_cook", "Golden Cook", "Never once left treasure behind.", 0)
	golden_cook.unlock_multiplier = 5.0

	var ghost_captain := _captain(
		&"ghost_captain", "Ghost Captain", "Still counting a hoard nobody can find.", 15
	)
	ghost_captain.unlock_total_won = 100000

	book.captains = [
		_captain(&"default", "Default Captain", "Spyglass up, grin wider than the horizon.", 0),
		_captain(&"iron_cook", "Iron Cook", "Salt-scarred and entirely unbothered.", 3),
		golden_cook,
		ghost_captain,
	]

	return book


func _ship(
	id: StringName, title: String, blurb: String, rank: int, armed: bool = true
) -> FleetEntry:
	var entry := FleetEntry.new()
	entry.entry_id = id
	entry.display_name = title
	entry.berth = FleetEntry.Berth.SHIP
	entry.blurb = blurb
	entry.unlock_rank = rank
	entry.armed = armed
	entry.art_path = "res://art/ships/ship_%s.png" % id
	return entry


func _captain(id: StringName, title: String, blurb: String, rank: int) -> FleetEntry:
	var entry := FleetEntry.new()
	entry.entry_id = id
	entry.display_name = title
	entry.berth = FleetEntry.Berth.CAPTAIN
	entry.blurb = blurb
	entry.unlock_rank = rank
	entry.art_path = "res://art/chars/captain_%s.png" % id
	return entry


func _chest_rewards() -> RewardTable:
	var table := RewardTable.new()
	table.table_id = &"chest"
	table.rewards = [
		_coins(100, 30),
		_coins(250, 25),
		_coins(500, 20),
		_coins(1000, 10),
		_power(Reward.Kind.REVEAL, "1 Reveal", 8),
		_power(Reward.Kind.SHIELD, "1 Shield", 7),
	]
	return table


func _wheel_rewards() -> RewardTable:
	var table := RewardTable.new()
	table.table_id = &"wheel"

	var boost := Reward.new()
	boost.kind = Reward.Kind.XP_BOOST
	boost.amount = 10
	boost.weight = 1
	boost.label = "2x XP"
	boost.icon_path = "res://art/ui/pu_xp_boost.png"

	table.rewards = [
		_coins(100, 1),
		_coins(250, 1),
		_coins(500, 1),
		_coins(1000, 1),
		_power(Reward.Kind.REVEAL, "1 Reveal", 1),
		_power(Reward.Kind.SHIELD, "1 Shield", 1),
		_power(Reward.Kind.SKIP, "1 Skip", 1),
		boost,
	]
	return table


func _coins(amount: int, weight: int) -> Reward:
	var reward := Reward.new()
	reward.kind = Reward.Kind.COINS
	reward.amount = amount
	reward.weight = weight
	reward.label = "%s Coins" % Purse.pretty(amount)
	reward.icon_path = "res://art/ui/coin.png"
	return reward


func _power(kind: Reward.Kind, label: String, weight: int) -> Reward:
	var reward := Reward.new()
	reward.kind = kind
	reward.amount = 1
	reward.weight = weight
	reward.label = label
	match kind:
		Reward.Kind.REVEAL:
			reward.icon_path = "res://art/ui/pu_reveal.png"
		Reward.Kind.SHIELD:
			reward.icon_path = "res://art/ui/pu_shield.png"
		Reward.Kind.SKIP:
			reward.icon_path = "res://art/ui/pu_skip.png"
	return reward
