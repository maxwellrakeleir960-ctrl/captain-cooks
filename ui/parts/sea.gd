class_name Sea
extends Control

const SWELL_COUNT: int = 5
const SEGMENTS: int = 44
const SWELL_TOP: float = 0.40
const SWELL_BOTTOM: float = 1.04
const ROLL_SECONDS: float = 7.5

const STREAK_COUNT: int = 18
const STREAK_TINT: Color = Color(0.90, 0.97, 1.0, 0.26)
const STREAK_SPREAD: float = 1.1

var swell: float = 1.0

var _clock: float = 0.0
var _pace: float = 1.0
var _energy: float = 0.15
var _under_way: bool = false
var _foam: CPUParticles2D = null
var _streaks: Array[Vector4] = []
var _swell_seed: Array[Vector3] = []
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rng.randomize()
	for i in SWELL_COUNT:
		_swell_seed.append(
			Vector3(
				float(i) / float(SWELL_COUNT) + _rng.randf_range(-0.04, 0.04),
				_rng.randf_range(1.7, 3.1),
				_rng.randf_range(0.0, TAU)
			)
		)
	_foam = _build_foam()
	add_child(_foam)
	set_process(true)


func _process(delta: float) -> void:
	_clock += delta * _pace
	_energy = move_toward(_energy, 1.0 if _under_way else 0.15, delta * 1.4)
	if _under_way:
		_advance_streaks(delta)
	queue_redraw()


func set_swell(amount: float) -> void:
	swell = clampf(amount, 0.4, 2.4)
	_refresh_foam()


func set_under_way(active: bool) -> void:
	_under_way = active
	_pace = 2.2 if active else 1.0
	_refresh_foam()


func _refresh_foam() -> void:
	if _foam != null:
		_foam.speed_scale = swell * (1.7 if _under_way else 1.0)


func _draw() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return

	var bleed: float = 60.0
	var span: float = size.x + bleed * 2.0

	for i in SWELL_COUNT:
		var seed: Vector3 = _swell_seed[i]
		var progress: float = fposmod(_clock / ROLL_SECONDS + seed.x, 1.0)
		var eased: float = progress * progress * 0.45 + progress * 0.55
		var base_y: float = size.y * lerpf(SWELL_TOP, SWELL_BOTTOM, eased)
		var amplitude: float = lerpf(6.0, 30.0, progress) * swell * (0.55 + 0.45 * _energy)
		var presence: float = sin(progress * PI) * maxf(1.0 - _energy * 1.15, 0.0)
		var chop_phase: float = _clock * 0.9 + seed.z

		var crest := PackedVector2Array()
		for step in SEGMENTS + 1:
			var ratio: float = float(step) / float(SEGMENTS)
			var x: float = -bleed + ratio * span
			var swing: float = sin(ratio * seed.y * TAU + chop_phase)
			var ripple: float = sin(ratio * seed.y * 2.3 * TAU - chop_phase * 0.7) * 0.3
			crest.append(Vector2(x, base_y + (swing + ripple) * amplitude * 0.35))

		var shadow_drop: float = lerpf(4.0, 12.0, progress)
		var shadow := PackedVector2Array()
		for point in crest:
			shadow.append(point + Vector2(0.0, shadow_drop))

		draw_polyline(
			shadow,
			Color(Palette.OCEAN, (0.14 + 0.20 * progress) * presence),
			lerpf(3.5, 9.5, progress),
			true
		)
		draw_polyline(
			crest,
			Color(0.85, 0.95, 1.0, (0.10 + 0.16 * progress) * presence),
			lerpf(2.5, 7.0, progress),
			true
		)

	if not _under_way:
		return

	for streak in _streaks:
		var slope: float = _slope_at(streak.x)
		var head := Vector2(streak.x, streak.y)
		var tail := Vector2(streak.x + slope * streak.w, streak.y + streak.w)
		draw_line(head, tail, STREAK_TINT, 2.5, true)


func _slope_at(x: float) -> float:
	return (x - size.x * 0.5) / maxf(size.y, 1.0) * STREAK_SPREAD


func _advance_streaks(delta: float) -> void:
	if _streaks.is_empty():
		if size.y <= 0.0:
			return
		for i in STREAK_COUNT:
			var seeded: Vector4 = _fresh_streak()
			seeded.y = size.y * _rng.randf_range(0.34, 0.95)
			_streaks.append(seeded)

	for i in _streaks.size():
		var streak: Vector4 = _streaks[i]
		var slope: float = _slope_at(streak.x)
		streak.y += streak.z * delta
		streak.x += slope * streak.z * delta
		if streak.y > size.y or streak.x < -80.0 or streak.x > size.x + 80.0:
			streak = _fresh_streak()
		_streaks[i] = streak


func _fresh_streak() -> Vector4:
	return Vector4(
		size.x * 0.5 + (_rng.randf() - 0.5) * size.x * 0.7,
		size.y * _rng.randf_range(0.32, 0.48),
		_rng.randf_range(380.0, 680.0),
		_rng.randf_range(24.0, 58.0)
	)


func _build_foam() -> CPUParticles2D:
	var motes := CPUParticles2D.new()
	motes.amount = 26
	motes.lifetime = 5.5
	motes.preprocess = 3.0
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.direction = Vector2(0, 1)
	motes.spread = 20.0
	motes.gravity = Vector2.ZERO
	motes.initial_velocity_min = 12.0
	motes.initial_velocity_max = 38.0
	motes.texture = Feel.soft_dot()
	motes.scale_amount_min = 0.05
	motes.scale_amount_max = 0.11
	motes.color = Color(0.88, 0.96, 1.0, 0.5)

	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.88, 0.96, 1.0, 0.0))
	ramp.set_color(1, Color(0.88, 0.96, 1.0, 0.0))
	ramp.add_point(0.4, Color(0.92, 0.98, 1.0, 0.55))
	motes.color_ramp = ramp

	return motes


func _notification(what: int) -> void:
	if what != NOTIFICATION_RESIZED or _foam == null:
		return
	_foam.position = Vector2(0.0, size.y * 0.60)
	_foam.emission_rect_extents = Vector2(maxf(size.x * 0.5, 1.0), maxf(size.y * 0.22, 1.0))
