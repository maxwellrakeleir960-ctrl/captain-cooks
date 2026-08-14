class_name RewardTable
extends Resource

@export var table_id: StringName = &"chest"
@export var rewards: Array[Reward] = []


func draw(rng: RandomNumberGenerator) -> Reward:
	if rewards.is_empty():
		return null
	var total: int = total_weight()
	if total <= 0:
		return rewards[rng.randi_range(0, rewards.size() - 1)]

	var roll: int = rng.randi_range(1, total)
	var running: int = 0
	for reward: Reward in rewards:
		running += maxi(reward.weight, 0)
		if roll <= running:
			return reward
	return rewards[rewards.size() - 1]


func draw_distinct(rng: RandomNumberGenerator, count: int) -> Array[Reward]:
	var drawn: Array[Reward] = []
	var pool: Array[Reward] = rewards.duplicate()
	for i in count:
		if pool.is_empty():
			break
		var scratch := RewardTable.new()
		scratch.rewards = pool
		var picked: Reward = scratch.draw(rng)
		if picked == null:
			break
		drawn.append(picked)
		pool.erase(picked)
	return drawn


func total_weight() -> int:
	var total: int = 0
	for reward: Reward in rewards:
		total += maxi(reward.weight, 0)
	return total


func at(index: int) -> Reward:
	if index < 0 or index >= rewards.size():
		return null
	return rewards[index]
