class_name Feel
extends RefCounted

static var _soft_dot_cache: Texture2D = null


static func soft_dot() -> Texture2D:
	if _soft_dot_cache == null:
		var ramp := Gradient.new()
		ramp.set_color(0, Color(1, 1, 1, 1))
		ramp.set_color(1, Color(1, 1, 1, 0))
		ramp.add_point(0.55, Color(1, 1, 1, 0.55))
		var puff := GradientTexture2D.new()
		puff.gradient = ramp
		puff.width = 64
		puff.height = 64
		puff.fill = GradientTexture2D.FILL_RADIAL
		puff.fill_from = Vector2(0.5, 0.5)
		puff.fill_to = Vector2(0.5, 0.0)
		_soft_dot_cache = puff
	return _soft_dot_cache

const STOP_LIGHT: float = 0.05
const STOP_HEAVY: float = 0.11
const STOP_SCALE: float = 0.06

const TRAUMA_LIGHT: float = 0.35
const TRAUMA_HEAVY: float = 0.75


static func hit_stop(host: Node, seconds: float = STOP_HEAVY, scale: float = STOP_SCALE) -> void:
	if host == null or not host.is_inside_tree():
		return
	Engine.time_scale = scale
	await host.get_tree().create_timer(seconds, true, false, true).timeout
	Engine.time_scale = 1.0


static func shake(host: Node, target: Control, trauma: float = TRAUMA_LIGHT, seconds: float = 0.55) -> void:
	if target == null or host == null or not host.is_inside_tree():
		return

	var noise := FastNoiseLite.new()
	noise.seed = int(trauma * 9973.0) + target.get_instance_id() % 1000
	noise.frequency = 0.9

	var home: Vector2 = target.position
	var reach := Vector2(34.0, 22.0)
	var roll: float = 0.018
	var elapsed: float = 0.0

	while elapsed < seconds:
		await host.get_tree().process_frame
		elapsed += host.get_process_delta_time()

		var left: float = clampf(1.0 - elapsed / seconds, 0.0, 1.0)
		var force: float = trauma * left * left
		var t: float = elapsed * 90.0

		target.position = home + Vector2(
			reach.x * force * noise.get_noise_1d(t),
			reach.y * force * noise.get_noise_1d(t + 137.0)
		)
		target.rotation = roll * force * noise.get_noise_1d(t + 311.0)

	target.position = home
	target.rotation = 0.0


static func pop_in(
	host: Node, target: Control, seconds: float = 0.32, end_scale: Vector2 = Vector2.ONE
) -> void:
	if target == null:
		return
	target.pivot_offset = target.size * 0.5
	target.scale = end_scale * 0.72
	target.modulate.a = 0.0

	var tween: Tween = host.create_tween()
	tween.set_parallel(true)
	tween.tween_property(target, "scale", end_scale, seconds).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "modulate:a", 1.0, seconds * 0.6)


static func squash(host: Node, target: Control, depth: float = 0.14, seconds: float = 0.26) -> void:
	if target == null:
		return
	target.pivot_offset = target.size * 0.5

	var tween: Tween = host.create_tween()
	tween.tween_property(target, "scale", Vector2(1.0 + depth, 1.0 - depth), seconds * 0.3).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(target, "scale", Vector2.ONE, seconds * 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


static func gold_burst(host: Node, at: Vector2, amount: int = 26) -> CPUParticles2D:
	var burst := CPUParticles2D.new()
	burst.amount = amount
	burst.lifetime = 0.9
	burst.one_shot = true
	burst.explosiveness = 0.92
	burst.position = at
	burst.direction = Vector2(0, -1)
	burst.spread = 180.0
	burst.gravity = Vector2(0, 620)
	burst.initial_velocity_min = 240.0
	burst.initial_velocity_max = 560.0
	burst.scale_amount_min = 5.0
	burst.scale_amount_max = 11.0
	burst.color = Palette.GOLD

	var ramp := Gradient.new()
	ramp.set_color(0, Palette.GOLD_LIGHT)
	ramp.set_color(1, Color(Palette.GOLD_MID, 0.0))
	burst.color_ramp = ramp

	host.add_child(burst)
	burst.emitting = true
	host.get_tree().create_timer(2.0).timeout.connect(burst.queue_free)
	return burst


static func flash_screen(host: Node, tint: Color, strength: float = 0.4, seconds: float = 0.5) -> void:
	var sheet := ColorRect.new()
	sheet.color = Color(tint, strength)
	sheet.set_anchors_preset(Control.PRESET_FULL_RECT)
	sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sheet.z_index = 90
	host.add_child(sheet)

	var tween: Tween = host.create_tween()
	tween.tween_property(sheet, "color:a", 0.0, seconds).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_callback(sheet.queue_free)
