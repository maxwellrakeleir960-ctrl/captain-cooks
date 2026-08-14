class_name RankBook
extends RefCounted

var table: RankTable = null
var rank: int = 1
var xp: int = 0


func _init(rank_table: RankTable, start_rank: int = 1, start_xp: int = 0) -> void:
	table = rank_table
	rank = maxi(start_rank, 1)
	xp = maxi(start_xp, 0)


func absorb(amount: int) -> Array[int]:
	var gained: Array[int] = []
	if amount <= 0:
		return gained

	xp += amount
	while not table.is_capped(rank):
		var needed: int = table.xp_to_advance(rank)
		if needed <= 0 or xp < needed:
			break
		xp -= needed
		rank += 1
		gained.append(rank)

	if table.is_capped(rank):
		xp = 0
	return gained


func xp_needed() -> int:
	return table.xp_to_advance(rank)


func xp_ratio() -> float:
	var needed: int = xp_needed()
	if needed <= 0:
		return 1.0
	return clampf(float(xp) / float(needed), 0.0, 1.0)


func title() -> String:
	return table.title_for(rank)
