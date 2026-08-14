class_name Voyage
extends RefCounted

enum Phase { UNSTARTED, AWAITING_PICK, FINISHED }
enum Ending { NONE, BANKED, SUNK }

var rules: VoyageRules = null
var bet: int = 0
var stage: int = 0
var multiplier: float = 1.0
var phase: Phase = Phase.UNSTARTED
var ending: Ending = Ending.NONE
var spread: Array[Isle] = []
var payout: int = 0
var sunk_by: StringName = &""
var safe_count: int = 0
var shields_held: int = 0
var reached_final_stage: bool = false

var _payout_factor: float = 1.0
var _chart: Chart = null


func _init(voyage_rules: VoyageRules, rng: RandomNumberGenerator) -> void:
	rules = voyage_rules
	_chart = Chart.new(voyage_rules, rng)


func begin(stake: int, shields: int) -> void:
	bet = stake
	shields_held = mini(shields, 1)
	stage = 0
	multiplier = 1.0
	payout = 0
	safe_count = 0
	sunk_by = &""
	ending = Ending.NONE
	reached_final_stage = false
	_payout_factor = 1.0
	spread = _chart.deal_stage()
	phase = Phase.AWAITING_PICK


func resume(
	stake: int, at_stage: int, picks: int, factor: float, shields: int, dealt: Array[Isle]
) -> void:
	bet = stake
	stage = at_stage
	safe_count = picks
	_payout_factor = factor
	shields_held = mini(shields, 1)
	multiplier = rules.multiplier_at(at_stage)
	payout = 0
	sunk_by = &""
	ending = Ending.NONE
	reached_final_stage = false
	spread = dealt
	phase = Phase.AWAITING_PICK


func choose(slot: int) -> StageResult:
	var result := StageResult.new()
	if not can_choose(slot):
		return result

	result.accepted = true
	var chosen: Isle = spread[slot]
	chosen.is_revealed = true
	result.isle = chosen

	var survived: bool = not chosen.is_peril()
	if not survived and shields_held > 0:
		shields_held -= 1
		result.shield_spent = true
		survived = true

	if survived:
		_advance_stage(true)
	else:
		_sink(chosen.id)

	result.was_safe = survived
	_stamp(result)
	return result


func skip_stage() -> StageResult:
	var result := StageResult.new()
	if phase != Phase.AWAITING_PICK:
		return result

	result.accepted = true
	result.was_safe = true
	result.was_skipped = true
	_payout_factor *= rules.skip_payout_factor
	_advance_stage(false)
	_stamp(result)
	return result


func expose_peril() -> int:
	if phase != Phase.AWAITING_PICK:
		return -1
	for i in spread.size():
		if spread[i].is_peril() and not spread[i].is_exposed:
			spread[i].is_exposed = true
			_payout_factor *= rules.reveal_payout_factor
			return i
	return -1


func bank() -> int:
	if not can_bank():
		return 0
	_bank()
	return payout


func can_choose(slot: int) -> bool:
	return phase == Phase.AWAITING_PICK and slot >= 0 and slot < spread.size()


func can_bank() -> bool:
	return phase == Phase.AWAITING_PICK and safe_count > 0


func is_over() -> bool:
	return phase == Phase.FINISHED


func potential_win() -> int:
	return floori(float(bet) * multiplier * _payout_factor)


func next_multiplier() -> float:
	if rules.is_final_stage(stage):
		return multiplier
	return rules.multiplier_at(stage + 1)


func next_potential_win() -> int:
	return floori(float(bet) * next_multiplier() * _payout_factor)


func payout_factor() -> float:
	return _payout_factor


func _advance_stage(earned_pick: bool) -> void:
	stage += 1
	if earned_pick:
		safe_count += 1
	multiplier = rules.multiplier_at(stage)
	if rules.is_final_stage(stage):
		reached_final_stage = true
		_bank()
	else:
		spread = _chart.deal_stage()


func _sink(peril_id: StringName) -> void:
	sunk_by = peril_id
	ending = Ending.SUNK
	phase = Phase.FINISHED
	payout = 0


func _bank() -> void:
	payout = potential_win()
	ending = Ending.BANKED
	phase = Phase.FINISHED


func _stamp(result: StageResult) -> void:
	result.stage_reached = stage
	result.multiplier = multiplier
	result.potential_win = potential_win()
	result.voyage_over = phase == Phase.FINISHED
	result.sunk_by = sunk_by
