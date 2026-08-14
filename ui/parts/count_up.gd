class_name CountUp
extends RefCounted

const DEFAULT_SECONDS: float = 0.65


static func coins(host: Node, label: Label, from: int, to: int, seconds: float = DEFAULT_SECONDS) -> Tween:
	var tween: Tween = host.create_tween()
	var write := func(value: float) -> void:
		label.text = Purse.pretty(int(round(value)))
	tween.tween_method(write, float(from), float(to), seconds)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	return tween


static func multiplier(host: Node, label: Label, from: float, to: float, seconds: float = 0.45) -> Tween:
	var tween: Tween = host.create_tween()
	var write := func(value: float) -> void:
		label.text = Purse.pretty_multiplier(value)
	tween.tween_method(write, from, to, seconds)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	return tween


static func pop(host: Node, target: Control, strength: float = 1.18, seconds: float = 0.22) -> void:
	if target == null:
		return
	target.pivot_offset = target.size * 0.5
	var tween: Tween = host.create_tween()
	tween.tween_property(target, "scale", Vector2.ONE * strength, seconds * 0.4)
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "scale", Vector2.ONE, seconds * 0.6)
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_IN_OUT)


static func shake(host: Node, target: Control, strength: float = 26.0, seconds: float = 0.42) -> void:
	if target == null:
		return
	var origin: Vector2 = target.position
	var tween: Tween = host.create_tween()
	var steps: int = 7
	for i in steps:
		var falloff: float = 1.0 - float(i) / float(steps)
		var offset := Vector2(randf_range(-strength, strength) * falloff, randf_range(-strength, strength) * falloff * 0.5)
		tween.tween_property(target, "position", origin + offset, seconds / float(steps))
	tween.tween_property(target, "position", origin, seconds / float(steps))
