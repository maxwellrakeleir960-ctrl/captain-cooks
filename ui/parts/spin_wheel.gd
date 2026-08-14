class_name SpinWheel
extends Control

signal landed(index: int)

const TURNS: int = 5
const SPIN_SECONDS: float = 3.4
const ARC_STEPS: int = 14

const RING_ART: String = "res://art/ui/wheel_ring.png"
const HUB_ART: String = "res://art/ui/wheel_hub.png"
const RING_INNER_RATIO: float = 0.524
const RING_HOLE_CENTER: Vector2 = Vector2(0.50007, 0.48968)
const LABEL_RADIUS_RATIO: float = 0.60
const LABEL_BOX: Vector2 = Vector2(120, 40)

var segments: Array[Reward] = []
var is_spinning: bool = false

var _labels: Array[Label] = []
var _ring_art: Texture2D = null
var _hub_art: Texture2D = null


func _init() -> void:
	if ResourceLoader.exists(RING_ART):
		_ring_art = load(RING_ART) as Texture2D
	if ResourceLoader.exists(HUB_ART):
		_hub_art = load(HUB_ART) as Texture2D


func load_segments(rewards: Array[Reward]) -> void:
	segments = rewards
	for label in _labels:
		label.queue_free()
	_labels.clear()

	for index in segments.size():
		var label := Label.new()
		var reward: Reward = segments[index]
		label.text = _wedge_text(reward)
		label.theme_type_variation = Palette.HEADING_VARIANT
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.clip_text = true
		label.autowrap_mode = TextServer.AUTOWRAP_OFF
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_color_override("font_color", Color.WHITE)
		label.add_theme_color_override("font_outline_color", Palette.ABYSS)
		label.add_theme_constant_override("outline_size", 6)
		label.add_theme_font_size_override("font_size", 26)
		label.custom_minimum_size = LABEL_BOX
		add_child(label)
		_labels.append(label)

	_place_labels()
	queue_redraw()


func spin_to(index: int) -> void:
	if is_spinning or segments.is_empty():
		return
	is_spinning = true

	var slice: float = TAU / float(segments.size())
	var resting: float = -PI * 0.5 - slice * (float(index) + 0.5)
	var target: float = resting - TAU * float(TURNS)

	var tween: Tween = create_tween()
	tween.tween_property(self, "rotation", target, SPIN_SECONDS)
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	await tween.finished

	rotation = fposmod(resting, TAU)
	is_spinning = false
	landed.emit(index)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		pivot_offset = size * 0.5
		_place_labels()
		queue_redraw()


func _place_labels() -> void:
	if segments.is_empty():
		return
	var centre: Vector2 = size * 0.5
	var radius: float = _wedge_radius()
	var slice: float = TAU / float(segments.size())

	for index in _labels.size():
		var angle: float = slice * (float(index) + 0.5)
		var spot: Vector2 = centre + Vector2(cos(angle), sin(angle)) * radius * LABEL_RADIUS_RATIO
		var label: Label = _labels[index]
		label.pivot_offset = label.custom_minimum_size * 0.5
		label.size = label.custom_minimum_size
		label.position = spot - label.custom_minimum_size * 0.5
		label.rotation = angle + PI if cos(angle) < 0.0 else angle


func _draw() -> void:
	if segments.is_empty():
		return

	var centre: Vector2 = size * 0.5
	var radius: float = _wedge_radius()
	var slice: float = TAU / float(segments.size())

	for index in segments.size():
		var start: float = slice * float(index)
		var wedge: PackedVector2Array = PackedVector2Array([centre])
		for step in ARC_STEPS + 1:
			var angle: float = start + slice * (float(step) / float(ARC_STEPS))
			wedge.append(centre + Vector2(cos(angle), sin(angle)) * radius)
		draw_colored_polygon(wedge, _tint(index))

	if _hub_art != null:
		var hub_side: float = radius * 0.66
		draw_texture_rect(
			_hub_art,
			Rect2(centre - Vector2.ONE * hub_side * 0.5, Vector2.ONE * hub_side),
			false
		)
	else:
		draw_circle(centre, radius * 0.19, Palette.GOLD_SHADOW)
		draw_circle(centre, radius * 0.16, Palette.GOLD_MID)
		draw_circle(centre, radius * 0.10, Palette.GOLD)

	if _ring_art != null:
		var side: float = minf(size.x, size.y)
		var top_left: Vector2 = centre - RING_HOLE_CENTER * side
		draw_texture_rect(_ring_art, Rect2(top_left, Vector2.ONE * side), false)
	else:
		draw_arc(centre, radius - 4.0, 0.0, TAU, 96, Palette.GOLD_SHADOW, 14.0)
		draw_arc(centre, radius, 0.0, TAU, 96, Palette.GOLD, 10.0)
		var rivets: int = segments.size() * 2
		for rivet in rivets:
			var angle: float = TAU * float(rivet) / float(rivets)
			var spot: Vector2 = centre + Vector2(cos(angle), sin(angle)) * (radius - 6.0)
			draw_circle(spot, 6.0, Palette.GOLD_LIGHT)


func _wedge_text(reward: Reward) -> String:
	match reward.kind:
		Reward.Kind.COINS:
			return Purse.pretty(reward.amount)
		Reward.Kind.REVEAL:
			return "REVEAL"
		Reward.Kind.SHIELD:
			return "SHIELD"
		Reward.Kind.SKIP:
			return "SKIP"
		Reward.Kind.XP_BOOST:
			return "2X XP"
		_:
			return reward.label


func _wedge_radius() -> float:
	var half: float = minf(size.x, size.y) * 0.5
	if _ring_art != null:
		return half * (RING_INNER_RATIO + 0.03)
	return half


func _tint(index: int) -> Color:
	var reward: Reward = segments[index]
	var base: Color = Palette.tint_for_kind(reward.kind)
	if index % 2 == 1:
		var shifted: Color = Color.from_hsv(
			fposmod(base.h - 0.045, 1.0), minf(base.s * 1.15, 1.0), base.v * 0.72
		)
		return shifted
	return base.darkened(0.08)
