class_name VoyageRules
extends Resource

@export var rules_id: StringName = &"default"
@export var display_name: String = "Default"

@export_group("Voyage shape")
@export var stage_count: int = 5
@export var isles_per_stage: int = 3
@export var perils_per_stage: int = 1
@export var multipliers: Array[float] = [1.2, 1.5, 2.0, 3.0, 5.0]

@export_group("Purse")
@export var starting_purse: int = 10000
@export var default_bet: int = 500
@export var min_bet: int = 100
@export var max_bet: int = 10000
@export var bet_step: int = 100

@export_group("Power-ups")
@export_range(0.1, 1.0, 0.05) var skip_payout_factor: float = 0.6
@export_range(0.1, 1.0, 0.05) var reveal_payout_factor: float = 0.8

@export_group("Experience")
@export var xp_for_sailing: int = 10
@export var xp_for_collecting: int = 35
@export var xp_for_final_stage: int = 50


func multiplier_at(stage: int) -> float:
	if stage <= 0:
		return 1.0
	var index: int = mini(stage, multipliers.size()) - 1
	return multipliers[index]


func clamp_bet(amount: int, purse: int) -> int:
	var ceiling: int = mini(max_bet, maxi(purse, min_bet))
	return clampi(amount, min_bet, ceiling)


func safe_isles_per_stage() -> int:
	return isles_per_stage - perils_per_stage


func is_final_stage(stage: int) -> bool:
	return stage >= stage_count
