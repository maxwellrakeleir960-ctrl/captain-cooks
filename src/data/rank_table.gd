class_name RankTable
extends Resource

@export var max_rank: int = 20
@export var base_step: int = 100
@export var step_growth: int = 50
@export var coins_per_rank: int = 100

@export var titles: Dictionary = {
	1: "Deckhand",
	2: "Sailor",
	3: "Treasure Hunter",
	4: "Sea Wolf",
	5: "Captain",
	6: "Reef Runner",
	7: "Storm Rider",
	8: "Corsair",
	9: "Buccaneer",
	10: "Pirate Legend",
	11: "Dread Captain",
	13: "Fleet Commander",
	15: "Sea Emperor",
	17: "Ocean Sovereign",
	20: "Ghost Admiral",
}


func xp_to_advance(rank: int) -> int:
	if rank >= max_rank:
		return 0
	return base_step + step_growth * (maxi(rank, 1) - 1)


func title_for(rank: int) -> String:
	var found: String = "Deckhand"
	for threshold: int in titles.keys():
		if rank >= threshold:
			found = String(titles[threshold])
	return found


func coins_for_reaching(rank: int) -> int:
	return coins_per_rank * rank


func is_capped(rank: int) -> bool:
	return rank >= max_rank
