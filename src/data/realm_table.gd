class_name RealmTable
extends Resource

@export var unlock_ranks: Array[int] = [1, 3, 5]


func unlocked_count(rank: int) -> int:
	var unlocked: int = 0
	for threshold: int in unlock_ranks:
		if rank >= threshold:
			unlocked += 1
	return maxi(unlocked, 1)
