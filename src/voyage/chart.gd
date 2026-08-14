class_name Chart
extends RefCounted

var _rules: VoyageRules = null
var _rng: RandomNumberGenerator = null


func _init(rules: VoyageRules, rng: RandomNumberGenerator) -> void:
	_rules = rules
	_rng = rng


func deal_stage() -> Array[Isle]:
	var spread: Array[Isle] = []
	var safe_pool: Array[StringName] = Isle.SAFE_IDS.duplicate()

	for i in _rules.safe_isles_per_stage():
		if safe_pool.is_empty():
			break
		var pick: int = _rng.randi_range(0, safe_pool.size() - 1)
		spread.append(Isle.new(Isle.Kind.SAFE, safe_pool[pick]))
		safe_pool.remove_at(pick)

	for i in _rules.perils_per_stage:
		var peril_id: StringName = Isle.PERIL_IDS[_rng.randi_range(0, Isle.PERIL_IDS.size() - 1)]
		spread.append(Isle.new(Isle.Kind.PERIL, peril_id))

	_shuffle(spread)
	for isle: Isle in spread:
		isle.facade_id = Isle.FACADE_POOL[_rng.randi_range(0, Isle.FACADE_POOL.size() - 1)]
	return spread


func _shuffle(spread: Array[Isle]) -> void:
	for i in range(spread.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var held: Isle = spread[i]
		spread[i] = spread[j]
		spread[j] = held
