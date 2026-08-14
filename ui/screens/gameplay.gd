extends Deck

enum State { IDLE, AWAITING, SAILING, DONE }

const SAIL_SECONDS: float = 4.0
const REVEAL_PAUSE: float = 1.5
const SETTLE_PAUSE: float = 0.9
const BACKDROP_BREATH: float = 1.12
const CHROME_FADE: float = 0.3
const SAILING_HAIL_TOP: float = 48.0

static var _voyages_started: int = 0

var _voyage: Voyage = null
var _state: State = State.IDLE
var _xp_banked: int = 0
var _chrome_shown: bool = true

var _chrome_wrap: MarginContainer = null
var _dock_wrap: MarginContainer = null
var _bet_dial: BetDial = null
var _win_tile: StatTile = null
var _multiplier_tile: StatTile = null
var _stage_label: Label = null
var _sail_line: ProgressBar = null
var _sail_line_wrap: MarginContainer = null
var _tray: PowerUpTray = null
var _collect: Button = null
var _sail: Button = null
var _scape: VoyageScape = null


func backdrop_art() -> String:
	return "res://art/bg/bg_voyage_calm.png"


func scrim_alpha() -> float:
	return 0.0


func music_bed() -> StringName:
	return Shanty.VOYAGE_BED


func shell_separation() -> int:
	return 6


func flush_sides() -> bool:
	return true


func furnish() -> void:
	_voyage = (
		Ledger.open_voyage if Ledger.open_voyage != null else Voyage.new(Ledger.rules, Ledger.rng)
	)

	_chrome_wrap = gutter(10)
	shell.add_child(_chrome_wrap)
	var chrome: VBoxContainer = _chrome_wrap.get_node("Stack")

	var bar := TopBar.new()
	bar.home_requested.connect(_on_home)
	bar.settings_requested.connect(_on_settings)
	chrome.add_child(bar)

	var meters: HBoxContainer = row(12)
	chrome.add_child(meters)

	_bet_dial = BetDial.new()
	_bet_dial.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bet_dial.bet_changed.connect(_on_bet_changed)
	meters.add_child(_bet_dial)

	_win_tile = StatTile.new()
	_win_tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	meters.add_child(_win_tile)

	var gauges: HBoxContainer = row(12)
	chrome.add_child(gauges)

	_multiplier_tile = StatTile.new()
	_multiplier_tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gauges.add_child(_multiplier_tile)

	var stage_tile := StatTile.new()
	stage_tile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gauges.add_child(stage_tile)

	_scape = VoyageScape.new()
	_scape.set_anchors_preset(Control.PRESET_FULL_RECT)
	_scape.isle_chosen.connect(_on_isle_picked)
	add_child(_scape)
	move_child(_scape, frame.get_index())
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shell.add_child(spring())

	_sail_line_wrap = MarginContainer.new()
	_sail_line_wrap.add_theme_constant_override("margin_left", 24)
	_sail_line_wrap.add_theme_constant_override("margin_right", 24)
	_sail_line_wrap.add_theme_constant_override("margin_bottom", 24)
	_sail_line_wrap.visible = false
	shell.add_child(_sail_line_wrap)

	_sail_line = ProgressBar.new()
	_sail_line.custom_minimum_size = Vector2(0, 32)
	_sail_line.show_percentage = false
	_sail_line.value = 0.0
	_sail_line_wrap.add_child(_sail_line)

	_dock_wrap = gutter(16)
	_dock_wrap.add_theme_constant_override("margin_bottom", 20)
	shell.add_child(_dock_wrap)
	var dock: VBoxContainer = _dock_wrap.get_node("Stack")

	var actions: HBoxContainer = row(12)
	dock.add_child(actions)

	_collect = action("COLLECT", Palette.TIDE_VARIANT, _on_collect)
	_collect.custom_minimum_size.y = 92
	actions.add_child(_collect)

	_sail = action("START VOYAGE", Palette.GO_VARIANT, _on_start)
	_sail.custom_minimum_size.y = 92
	actions.add_child(_sail)

	_tray = PowerUpTray.new()
	_tray.power_up_used.connect(_on_power_up)
	dock.add_child(_tray)

	_multiplier_tile.setup("MULTIPLIER", "1.0x")
	_win_tile.setup("POTENTIAL WIN", "0")
	_win_tile.set_tint(Palette.GO_LIGHT)
	stage_tile.setup("VOYAGE", "0 OF %d" % Ledger.rules.stage_count)
	_stage_label = stage_tile.value_label()

	_bet_dial.setup(Ledger.rules, Ledger.last_bet)
	_scape.dress_ship(
		"res://art/ships/stern_%s.png" % Ledger.ship_id,
		"res://art/ships/stern_%s_turn_left.png" % Ledger.ship_id,
		"res://art/ships/stern_%s_turn_right.png" % Ledger.ship_id
	)
	var berthed: FleetEntry = Ledger.fleet.find(FleetEntry.Berth.SHIP, Ledger.ship_id)
	_scape.arm_ship(berthed != null and berthed.armed)
	Crier.rank_advanced.connect(_on_rank_advanced)
	Crier.fleet_unlocked.connect(_on_fleet_unlocked)
	resized.connect(_queue_reserve)
	if Ledger.open_voyage != null:
		_resume_voyage()
	else:
		_enter_idle()


func _resume_voyage() -> void:
	_voyages_started += 1
	_scape.set_realm(Ledger.open_voyage_realm)
	_xp_banked = Ledger.rules.xp_for_sailing
	_bet_dial.set_locked(true)
	_bet_dial.visible = false
	_collect.visible = true
	_deal_stage()
	for slot in _voyage.spread.size():
		if _voyage.spread[slot].is_exposed:
			_scape.flag_danger(slot)
	_enter_awaiting()


func _enter_idle() -> void:
	_state = State.IDLE
	_show_chrome(true)
	_show_dock(true)
	_bet_dial.visible = true
	_bet_dial.set_locked(false)
	_sail.visible = true
	_tray.set_locked(true)
	_collect.visible = false
	_sail.text = "START VOYAGE"
	_show_sail_line(false)
	_scape.clear()

	_queue_reserve()
	var relief: int = Ledger.castaway_relief()
	var becalmed: bool = Ledger.coins < Ledger.rules.min_bet
	_sail.disabled = becalmed
	var words: String = "Set your bet, then start the voyage."
	if relief > 0:
		words = "The tide washes %s Gold Coins ashore. Sail on." % Purse.pretty(relief)
	elif becalmed:
		words = "Not enough Gold Coins. Open the Daily Chest for more."
	_scape.hail(words)
	_preview_win(_bet_dial.amount)


func _on_start() -> void:
	var stake: int = Ledger.rules.clamp_bet(_bet_dial.amount, Ledger.coins)
	if stake > Ledger.coins:
		return
	if not Ledger.spend(stake):
		return

	Shanty.play(Shanty.TAP)
	Ledger.remember_bet(stake)
	_xp_banked = Ledger.rules.xp_for_sailing
	_award_xp(Ledger.rules.xp_for_sailing)

	_voyage.begin(stake, Ledger.count_of(PowerUpTray.SHIELD))
	Crier.voyage_begun.emit(stake)

	_voyages_started += 1
	_scape.set_realm(_pick_realm())

	_bet_dial.set_locked(true)
	_bet_dial.visible = false
	_collect.visible = true
	_deal_stage()
	_enter_awaiting()


func _unlocked_realms() -> int:
	return mini(Ledger.realms.unlocked_count(Ledger.ranking.rank), _scape.realm_count())


func _pick_realm() -> int:
	return (_voyages_started - 1) % _unlocked_realms()


func _award_xp(amount: int) -> void:
	var before: int = _unlocked_realms()
	Ledger.award_xp(amount)
	var after: int = _unlocked_realms()
	if after > before:
		Helm.announce("NEW WATERS UNLOCKED!", _scape.realm_title_at(after - 1))


func _on_rank_advanced(rank: int, title: String) -> void:
	Shanty.play(Shanty.RANK_UP)
	Helm.announce("RANK UP!", "%d · %s" % [rank, title])


func _on_fleet_unlocked(berth: int, entry_id: StringName) -> void:
	var entry: FleetEntry = Ledger.fleet.find(berth as FleetEntry.Berth, entry_id)
	if entry == null:
		return
	var headline: String = (
		"NEW CAPTAIN UNLOCKED!" if berth == FleetEntry.Berth.CAPTAIN else "NEW SHIP UNLOCKED!"
	)
	Helm.announce(headline, entry.display_name)


func _enter_awaiting() -> void:
	_state = State.AWAITING
	_show_chrome(true)
	_show_dock(true)
	_tray.set_locked(false)
	_sail.visible = false
	_collect.disabled = not _voyage.can_bank()
	_collect.text = "COLLECT\n%s" % Purse.pretty(_voyage.potential_win())
	_show_sail_line(false)
	_queue_reserve()
	_scape.hail("Choose an island.")
	_refresh_meters()
	Ledger.stash_voyage(_voyage, _scape.realm_index())


func _deal_stage() -> void:
	_scape.deal(Purse.pretty_multiplier(_voyage.next_multiplier()))


func _preview_win(amount: int) -> void:
	_win_tile.set_value(Purse.pretty(floori(float(amount) * Ledger.rules.multiplier_at(1))))


func _refresh_meters() -> void:
	_multiplier_tile.set_value(Purse.pretty_multiplier(_voyage.multiplier))
	_win_tile.set_value(Purse.pretty(_voyage.potential_win()))
	_stage_label.text = "%d OF %d" % [_voyage.stage, Ledger.rules.stage_count]


func _on_bet_changed(amount: int) -> void:
	Ledger.remember_bet(amount)
	_preview_win(amount)


func _show_chrome(shown: bool) -> void:
	if shown == _chrome_shown:
		return
	_chrome_shown = shown
	_chrome_wrap.visible = shown
	if shown:
		_chrome_wrap.modulate.a = 0.0
		var tween: Tween = create_tween()
		tween.tween_property(_chrome_wrap, "modulate:a", 1.0, CHROME_FADE)


func _queue_reserve() -> void:
	call_deferred("_reserve_scape")


func _reserve_scape() -> void:
	if _state == State.SAILING or not _chrome_shown:
		return
	_scape.set_reserved_top(_chrome_wrap.global_position.y + _chrome_wrap.size.y)
	_scape.set_reserved_bottom(size.y - _dock_wrap.global_position.y + 12.0)


func _show_sail_line(shown: bool) -> void:
	_sail_line_wrap.visible = shown
	if not shown:
		_sail_line.value = 0.0


func _show_dock(shown: bool) -> void:
	_dock_wrap.visible = shown
	if shown:
		_dock_wrap.modulate.a = 0.0
		var tween: Tween = create_tween()
		tween.tween_property(_dock_wrap, "modulate:a", 1.0, CHROME_FADE)


func _on_isle_picked(slot: int) -> void:
	if _state != State.AWAITING:
		return

	_state = State.SAILING
	_tray.set_locked(true)
	_collect.disabled = true
	_scape.hail("Sailing to the island…")

	_show_chrome(false)
	_show_dock(false)
	_show_sail_line(true)
	_scape.set_reserved_top(SAILING_HAIL_TOP)
	await get_tree().process_frame
	await get_tree().process_frame

	Shanty.play(Shanty.SAIL)
	Shanty.duck(3.8)

	_scape.mark(slot)
	_breathe_backdrop(BACKDROP_BREATH, SAIL_SECONDS + 0.5)

	var bar: Tween = create_tween()
	bar.tween_property(_sail_line, "value", 100.0, SAIL_SECONDS).set_trans(Tween.TRANS_SINE)

	await _scape.approach(slot, SAIL_SECONDS)
	await _hold(REVEAL_PAUSE)
	_scape.hide_ship()
	await Feel.hit_stop(self, Feel.STOP_LIGHT)

	var result: StageResult = _voyage.choose(slot)
	if not result.accepted:
		_enter_awaiting()
		return

	_scape.reveal(slot, result.isle)
	Crier.isle_revealed.emit(result)

	if result.was_safe:
		await _after_safe(result, slot)
	else:
		await _after_peril(result)


func _after_safe(result: StageResult, slot: int) -> void:
	Shanty.play(Shanty.SAFE_REVEAL)
	Ledger.note_safe_isle()

	Feel.gold_burst(_scape, _scape.isle_spot(slot))

	if result.shield_spent:
		Ledger.consume_power_up(PowerUpTray.SHIELD)
		Feel.flash_screen(self, Palette.SEA_TEAL, 0.34, 0.45)
		_scape.hail("Shield held! The danger glanced off.")
	else:
		_scape.hail("Safe waters — sail on.")

	await _hold(SETTLE_PAUSE)

	_show_sail_line(false)
	_show_chrome(true)
	_show_dock(true)
	await get_tree().process_frame
	await get_tree().process_frame

	_scape.set_swell(1.0 + float(_voyage.stage) * 0.22)
	_refresh_meters()
	_multiplier_tile.flash()
	_win_tile.flash()

	_breathe_backdrop(1.0, 0.7)
	await _scape.pass_stage()

	if result.voyage_over:
		_finish_banked(true)
		return

	_deal_stage()
	_enter_awaiting()


func _after_peril(result: StageResult) -> void:
	Shanty.play(Shanty.PERIL_REVEAL)
	await Feel.hit_stop(self, Feel.STOP_HEAVY)

	_scape.storm()
	Feel.flash_screen(self, Palette.PERIL_GLOW, 0.42, 0.55)
	Feel.shake(self, self, Feel.TRAUMA_HEAVY, 0.6)

	_scape.hail("%s!" % result.peril_title())
	_breathe_backdrop(1.0, 0.5)

	Ledger.clear_voyage()
	Ledger.note_sinking()
	Crier.voyage_sunk.emit(result.sunk_by, _voyage.bet)

	await _hold(SETTLE_PAUSE)
	_state = State.DONE

	Helm.sail_to(
		Helm.LOSE,
		{
			&"bet": _voyage.bet,
			&"peril": result.sunk_by,
			&"peril_title": result.peril_title(),
			&"xp": _xp_banked,
		}
	)


func _on_collect() -> void:
	if _state != State.AWAITING or not _voyage.can_bank():
		return
	_state = State.DONE
	_voyage.bank()
	_finish_banked(false)


func _finish_banked(auto_collected: bool) -> void:
	_state = State.DONE
	Ledger.clear_voyage()
	var payout: int = _voyage.payout
	var multiplier: float = _voyage.multiplier * _voyage.payout_factor()

	var gained: int = Ledger.rules.xp_for_collecting
	if _voyage.reached_final_stage:
		gained += Ledger.rules.xp_for_final_stage
	_xp_banked += gained

	Ledger.note_collect(payout, multiplier)
	_award_xp(gained)

	Shanty.play(Shanty.COLLECT)
	Crier.treasure_banked.emit(payout, multiplier)

	Helm.sail_to(
		Helm.WIN,
		{
			&"payout": payout,
			&"multiplier": multiplier,
			&"xp": _xp_banked,
			&"auto": auto_collected,
			&"stage": _voyage.stage,
		}
	)


func _on_power_up(key: StringName) -> void:
	if _state != State.AWAITING:
		return

	if key == PowerUpTray.REVEAL:
		var slot: int = _voyage.expose_peril()
		if slot < 0:
			return
		if not Ledger.consume_power_up(PowerUpTray.REVEAL):
			return
		_scape.flag_danger(slot)
		_refresh_meters()
		_collect.text = "COLLECT\n%s" % Purse.pretty(_voyage.potential_win())
		Ledger.stash_voyage(_voyage, _scape.realm_index())
		_scape.hail(
			"The spyglass marks the danger. Treasure reduced by %d%%."
			% roundi((1.0 - Ledger.rules.reveal_payout_factor) * 100.0)
		)
		return

	if key == PowerUpTray.SKIP:
		if not Ledger.consume_power_up(PowerUpTray.SKIP):
			return
		var result: StageResult = _voyage.skip_stage()
		if not result.accepted:
			return
		_state = State.SAILING
		_tray.set_locked(true)
		_scape.hail(
			"Skipped ahead. Final treasure reduced by %d%%."
			% roundi((1.0 - Ledger.rules.skip_payout_factor) * 100.0)
		)
		_refresh_meters()
		await _scape.pass_stage()
		if result.voyage_over:
			_finish_banked(true)
			return
		_deal_stage()
		_enter_awaiting()
		return

	if key == PowerUpTray.SHIELD:
		_scape.hail("The shield guards you automatically.")


func _breathe_backdrop(target: float, seconds: float) -> void:
	backdrop.pivot_offset = backdrop.size * 0.5
	var tween: Tween = create_tween()
	tween.tween_property(backdrop, "scale", Vector2.ONE * target, seconds).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_OUT)


func _hold(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _on_home() -> void:
	go(Helm.MENU)


func _on_settings() -> void:
	go(Helm.SETTINGS)
