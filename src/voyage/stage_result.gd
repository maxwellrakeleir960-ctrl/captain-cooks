class_name StageResult
extends RefCounted

var accepted: bool = false
var was_safe: bool = false
var was_skipped: bool = false
var shield_spent: bool = false
var voyage_over: bool = false
var isle: Isle = null
var stage_reached: int = 0
var multiplier: float = 1.0
var potential_win: int = 0
var sunk_by: StringName = &""


func peril_title() -> String:
	return String(Isle.TITLES.get(sunk_by, "Uncharted Waters"))
