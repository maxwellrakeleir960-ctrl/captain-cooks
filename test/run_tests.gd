extends SceneTree

var _passed: int = 0
var _failed: int = 0
var _current: String = ""


func _initialize() -> void:
	_test_purse_formatting()
	_test_rules_clamping()
	_test_chart_composition()
	_test_chart_determinism()
	_test_safe_advance()
	_test_peril_sinks()
	_test_shield_saves()
	_test_final_stage_auto_banks()
	_test_bank_requires_a_safe_reveal()
	_test_skip_costs_forty_percent()
	_test_skip_alone_cannot_collect()
	_test_reveal_taxes_the_treasure()
	_test_only_one_shield_arms()
	_test_voyage_resumes_where_it_left()
	_test_expose_finds_the_peril()
	_test_rank_progression()
	_test_records_best_and_sum()

	print("")
	print("=== %d passed, %d failed ===" % [_passed, _failed])
	quit(1 if _failed > 0 else 0)


func _check(label: String, condition: bool) -> void:
	if condition:
		_passed += 1
	else:
		_failed += 1
		print("  FAIL  %s :: %s" % [_current, label])


func _rules() -> VoyageRules:
	return load("res://data/voyage_rules_default.tres") as VoyageRules


func _seeded(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng


func _peril_slot(voyage: Voyage) -> int:
	for i in voyage.spread.size():
		if voyage.spread[i].is_peril():
			return i
	return -1


func _safe_slot(voyage: Voyage) -> int:
	for i in voyage.spread.size():
		if not voyage.spread[i].is_peril():
			return i
	return -1


func _test_purse_formatting() -> void:
	_current = "purse formatting"
	_check("0", Purse.pretty(0) == "0")
	_check("500", Purse.pretty(500) == "500")
	_check("1000", Purse.pretty(1000) == "1,000")
	_check("12500", Purse.pretty(12500) == "12,500")
	_check("1000000", Purse.pretty(1000000) == "1,000,000")
	_check("negative", Purse.pretty(-2500) == "-2,500")
	_check("multiplier", Purse.pretty_multiplier(2.0) == "2.0x")


func _test_rules_clamping() -> void:
	_current = "bet clamping"
	var rules: VoyageRules = _rules()
	_check("below minimum", rules.clamp_bet(50, 10000) == 100)
	_check("above maximum", rules.clamp_bet(99999, 50000) == 10000)
	_check("capped by purse", rules.clamp_bet(5000, 800) == 800)
	_check("purse under minimum still allows minimum", rules.clamp_bet(500, 10) == 100)
	_check("default passes through", rules.clamp_bet(500, 10000) == 500)
	_check("multiplier stage 1", is_equal_approx(rules.multiplier_at(1), 1.2))
	_check("multiplier stage 5", is_equal_approx(rules.multiplier_at(5), 5.0))
	_check("multiplier stage 0", is_equal_approx(rules.multiplier_at(0), 1.0))


func _test_chart_composition() -> void:
	_current = "chart composition"
	var rules: VoyageRules = _rules()
	var chart := Chart.new(rules, _seeded(7))

	for round_index in 40:
		var spread: Array[Isle] = chart.deal_stage()
		var perils: int = 0
		var ids: Array[StringName] = []
		for isle: Isle in spread:
			if isle.is_peril():
				perils += 1
			else:
				ids.append(isle.id)
		if spread.size() != 3:
			_check("always three isles", false)
			return
		if perils != 1:
			_check("always exactly one peril", false)
			return
		if ids.size() != 2 or ids[0] == ids[1]:
			_check("safe isles are distinct", false)
			return

	_check("always three isles", true)
	_check("always exactly one peril", true)
	_check("safe isles are distinct", true)


func _test_chart_determinism() -> void:
	_current = "chart determinism"
	var rules: VoyageRules = _rules()
	var first: Array[Isle] = Chart.new(rules, _seeded(1234)).deal_stage()
	var second: Array[Isle] = Chart.new(rules, _seeded(1234)).deal_stage()

	var same: bool = true
	for i in first.size():
		if first[i].id != second[i].id or first[i].kind != second[i].kind:
			same = false
	_check("same seed deals the same spread", same)

	var other: Array[Isle] = Chart.new(rules, _seeded(9999)).deal_stage()
	var differs: bool = false
	for i in first.size():
		if first[i].id != other[i].id:
			differs = true
	_check("different seed eventually differs", differs)


func _test_safe_advance() -> void:
	_current = "safe advance"
	var voyage := Voyage.new(_rules(), _seeded(42))
	voyage.begin(500, 0)

	_check("starts at stage 0", voyage.stage == 0)
	_check("starts at 1.0x", is_equal_approx(voyage.multiplier, 1.0))
	_check("awaits a pick", voyage.phase == Voyage.Phase.AWAITING_PICK)

	var result: StageResult = voyage.choose(_safe_slot(voyage))
	_check("accepted", result.accepted)
	_check("was safe", result.was_safe)
	_check("advanced to stage 1", voyage.stage == 1)
	_check("multiplier is 1.2", is_equal_approx(voyage.multiplier, 1.2))
	_check("potential win is 600", voyage.potential_win() == 600)
	_check("next multiplier is 1.5", is_equal_approx(voyage.next_multiplier(), 1.5))
	_check("fresh spread dealt", voyage.spread.size() == 3)
	_check("not over", not voyage.is_over())


func _test_peril_sinks() -> void:
	_current = "peril sinks"
	var voyage := Voyage.new(_rules(), _seeded(11))
	voyage.begin(500, 0)

	var slot: int = _peril_slot(voyage)
	var result: StageResult = voyage.choose(slot)

	_check("not safe", not result.was_safe)
	_check("voyage over", result.voyage_over)
	_check("ending is sunk", voyage.ending == Voyage.Ending.SUNK)
	_check("payout is zero", voyage.payout == 0)
	_check("records the peril", voyage.sunk_by != &"")
	_check("peril has a title", not result.peril_title().is_empty())
	_check("further picks rejected", not voyage.choose(0).accepted)


func _test_shield_saves() -> void:
	_current = "shield saves"
	var voyage := Voyage.new(_rules(), _seeded(11))
	voyage.begin(500, 1)

	var result: StageResult = voyage.choose(_peril_slot(voyage))
	_check("shield spent", result.shield_spent)
	_check("treated as safe", result.was_safe)
	_check("shield consumed", voyage.shields_held == 0)
	_check("advanced anyway", voyage.stage == 1)
	_check("still sailing", not voyage.is_over())


func _test_final_stage_auto_banks() -> void:
	_current = "final stage auto-banks"
	var voyage := Voyage.new(_rules(), _seeded(3))
	voyage.begin(500, 0)

	for i in 5:
		if voyage.is_over():
			break
		voyage.choose(_safe_slot(voyage))

	_check("reached stage 5", voyage.stage == 5)
	_check("flagged final", voyage.reached_final_stage)
	_check("banked", voyage.ending == Voyage.Ending.BANKED)
	_check("over", voyage.is_over())
	_check("payout is 2500", voyage.payout == 2500)


func _test_bank_requires_a_safe_reveal() -> void:
	_current = "bank requires a safe reveal"
	var voyage := Voyage.new(_rules(), _seeded(5))
	voyage.begin(500, 0)

	_check("cannot bank at stage 0", not voyage.can_bank())
	_check("bank returns nothing", voyage.bank() == 0)

	voyage.choose(_safe_slot(voyage))
	_check("can bank after one safe isle", voyage.can_bank())
	_check("bank pays 600", voyage.bank() == 600)
	_check("ending is banked", voyage.ending == Voyage.Ending.BANKED)
	_check("cannot bank twice", voyage.bank() == 0)


func _test_skip_costs_forty_percent() -> void:
	_current = "skip costs 40 percent"
	var voyage := Voyage.new(_rules(), _seeded(77))
	voyage.begin(1000, 0)

	var result: StageResult = voyage.skip_stage()
	_check("accepted", result.accepted)
	_check("counted as skipped", result.was_skipped)
	_check("advanced a stage", voyage.stage == 1)
	_check("factor is 0.6", is_equal_approx(voyage.payout_factor(), 0.6))
	_check("1000 x 1.2 x 0.6 = 720", voyage.potential_win() == 720)
	_check("skip never beats the 2/3 sail", _rules().skip_payout_factor < 2.0 / 3.0)

	voyage.skip_stage()
	_check("factor compounds to 0.36", is_equal_approx(voyage.payout_factor(), 0.36))
	_check("1000 x 1.5 x 0.36 = 540", voyage.potential_win() == 540)


func _test_skip_alone_cannot_collect() -> void:
	_current = "skip alone cannot collect"
	var voyage := Voyage.new(_rules(), _seeded(78))
	voyage.begin(1000, 0)

	voyage.skip_stage()
	_check("stage advanced", voyage.stage == 1)
	_check("no safe pick earned", voyage.safe_count == 0)
	_check("collect stays locked", not voyage.can_bank())
	_check("bank refuses", voyage.bank() == 0)

	voyage.choose(_safe_slot(voyage))
	_check("a real pick unlocks collect", voyage.can_bank())


func _test_reveal_taxes_the_treasure() -> void:
	_current = "reveal taxes the treasure"
	var voyage := Voyage.new(_rules(), _seeded(79))
	voyage.begin(1000, 0)

	var exposed: int = voyage.expose_peril()
	_check("found the peril", exposed >= 0)
	_check("factor is 0.8", is_equal_approx(voyage.payout_factor(), 0.8))

	voyage.choose(_safe_slot(voyage))
	_check("guaranteed line stays under 1x", voyage.potential_win() < 1000)
	_check("1000 x 1.2 x 0.8 = 960", voyage.potential_win() == 960)


func _test_only_one_shield_arms() -> void:
	_current = "only one shield arms"
	var voyage := Voyage.new(_rules(), _seeded(11))
	voyage.begin(500, 4)
	_check("held shields clamp to one", voyage.shields_held == 1)

	voyage.choose(_peril_slot(voyage))
	_check("the one shield spends", voyage.shields_held == 0)

	voyage.choose(_peril_slot(voyage))
	_check("second peril sinks the voyage", voyage.ending == Voyage.Ending.SUNK)


func _test_expose_finds_the_peril() -> void:
	_current = "reveal exposes a peril"
	var voyage := Voyage.new(_rules(), _seeded(19))
	voyage.begin(500, 0)

	var exposed: int = voyage.expose_peril()
	_check("returned a slot", exposed >= 0)
	_check("that slot is the peril", voyage.spread[exposed].is_peril())
	_check("marked as exposed", voyage.spread[exposed].is_exposed)
	_check("second call finds nothing new", voyage.expose_peril() == -1)


func _test_voyage_resumes_where_it_left() -> void:
	_current = "voyage resumes where it left"
	var voyage := Voyage.new(_rules(), _seeded(21))
	voyage.begin(800, 0)
	voyage.choose(_safe_slot(voyage))
	voyage.expose_peril()

	var packed: PackedStringArray = []
	for isle: Isle in voyage.spread:
		packed.append(isle.pack())

	var dealt: Array[Isle] = []
	for piece: String in packed:
		dealt.append(Isle.unpack(piece))

	var revived := Voyage.new(_rules(), _seeded(99))
	revived.resume(
		voyage.bet, voyage.stage, voyage.safe_count,
		voyage.payout_factor(), voyage.shields_held, dealt
	)

	_check("bet survives", revived.bet == 800)
	_check("stage survives", revived.stage == 1)
	_check("multiplier rebuilt", is_equal_approx(revived.multiplier, 1.2))
	_check("factor survives", is_equal_approx(revived.payout_factor(), 0.8))
	_check("can still bank", revived.can_bank())
	_check("potential matches", revived.potential_win() == voyage.potential_win())

	var exposed_kept: bool = false
	for isle: Isle in revived.spread:
		if isle.is_exposed and isle.is_peril():
			exposed_kept = true
	_check("exposed peril survives the log", exposed_kept)


func _test_rank_progression() -> void:
	_current = "rank progression"
	var table: RankTable = load("res://data/rank_table.tres") as RankTable
	var book := RankBook.new(table, 1, 0)

	_check("rank 1 needs 100", book.xp_needed() == 100)
	_check("starts as Deckhand", book.title() == "Deckhand")

	var gained: Array[int] = book.absorb(100)
	_check("reached rank 2", book.rank == 2)
	_check("reported one rank", gained.size() == 1 and gained[0] == 2)
	_check("is Sailor", book.title() == "Sailor")
	_check("xp reset to 0", book.xp == 0)

	gained = book.absorb(1000)
	_check("multi-rank jump reported", gained.size() >= 2)
	_check("ratio within bounds", book.xp_ratio() >= 0.0 and book.xp_ratio() <= 1.0)

	var capped := RankBook.new(table, 20, 0)
	capped.absorb(99999)
	_check("cannot exceed max rank", capped.rank == 20)
	_check("rank 5 is Captain", table.title_for(5) == "Captain")
	_check("rank 10 is Pirate Legend", table.title_for(10) == "Pirate Legend")
	_check("rank 12 is Dread Captain", table.title_for(12) == "Dread Captain")


func _test_records_best_and_sum() -> void:
	_current = "records"
	var records := Records.new()

	_check("new record accepted", records.submit(Records.HIGHEST_WIN, 500.0))
	_check("lower value rejected", not records.submit(Records.HIGHEST_WIN, 200.0))
	_check("higher value accepted", records.submit(Records.HIGHEST_WIN, 900.0))
	_check("stored the best", is_equal_approx(records.value_of(Records.HIGHEST_WIN), 900.0))

	records.submit(Records.TOTAL_WON, 500.0)
	records.submit(Records.TOTAL_WON, 250.0)
	_check("total accumulates", is_equal_approx(records.value_of(Records.TOTAL_WON), 750.0))

	records.submit(Records.HIGHEST_MULTIPLIER, 5.0)
	_check("multiplier formats", records.format(Records.HIGHEST_MULTIPLIER) == "5.0x")
	_check("win formats with separator", records.format(Records.HIGHEST_WIN) == "900")
	_check("board has a title", Records.title_of(Records.LONGEST_STREAK) == "Longest Safe Streak")
