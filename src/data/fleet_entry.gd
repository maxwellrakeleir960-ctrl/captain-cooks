class_name FleetEntry
extends Resource

enum Berth { SHIP, CAPTAIN }

@export var entry_id: StringName = &""
@export var display_name: String = ""
@export var berth: Berth = Berth.SHIP
@export var blurb: String = ""
@export var art_path: String = ""
@export var armed: bool = false

@export_group("Unlock")
@export var unlock_rank: int = 0
@export var unlock_multiplier: float = 0.0
@export var unlock_total_won: int = 0


func is_free() -> bool:
	return unlock_rank <= 0 and unlock_multiplier <= 0.0 and unlock_total_won <= 0


func is_earned_by(rank: int, best_multiplier: float, total_won: int) -> bool:
	if rank < unlock_rank:
		return false
	if best_multiplier < unlock_multiplier:
		return false
	if total_won < unlock_total_won:
		return false
	return true


func progress_text(rank: int, best_multiplier: float, total_won: int) -> String:
	if is_free():
		return "Unlocked"

	var parts: PackedStringArray = []
	if unlock_rank > 0:
		parts.append("Rank %d/%d" % [mini(rank, unlock_rank), unlock_rank])
	if unlock_multiplier > 0.0:
		parts.append(
			"Best %s/%s" % [
				Purse.pretty_multiplier(minf(best_multiplier, unlock_multiplier)),
				Purse.pretty_multiplier(unlock_multiplier),
			]
		)
	if unlock_total_won > 0:
		parts.append(
			"%s/%s Gold Coins won" % [
				Purse.pretty(mini(total_won, unlock_total_won)), Purse.pretty(unlock_total_won)
			]
		)
	return " + ".join(parts)
