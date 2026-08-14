class_name ShipRig
extends Control

const BOB_HEIGHT: float = 11.0
const BOB_SECONDS: float = 2.15
const ROLL_DEGREES: float = 1.4
const ROLL_SECONDS: float = 2.75
const STEER_DEGREES: float = 6.0
const STEER_SECONDS: float = 0.4
const DRIVE_RATE: float = 1.4
const DRIVE_SCALE: float = 0.05
const DRIVE_BOB_BOOST: float = 0.45
const SURGE_LIFT: float = 26.0
const TURN_SECONDS: float = 0.42
const WAKE_TINT: Color = Color(0.93, 0.98, 1.0, 1.0)
const BREATH_SECONDS: float = 4.6
const BREATH_WIDTH: float = 0.013
const BREATH_HEIGHT: float = 0.010
const EMBER_SAIL_SPEED: float = 1.7
const GUNPORT_X: float = 0.285
const GUNPORT_Y: float = 0.775

class FoamRing:
	extends Control

	const LANE_COUNT: int = 4
	const SEGMENTS: int = 16
	const ROLL_SECONDS: float = 2.3

	var drive: float = 0.0
	var _clock: float = 0.0

	func _ready() -> void:
		set_process(true)

	func _process(delta: float) -> void:
		_clock += delta
		queue_redraw()

	func _draw() -> void:
		var centre_x: float = size.x * 0.5
		var water_y: float = size.y * 0.925
		var half: float = size.x * 0.24

		for lane in LANE_COUNT:
			_draw_lane(lane, centre_x, water_y, half)

	func _draw_lane(lane: int, centre_x: float, water_y: float, half: float) -> void:
		var seed: float = float(lane) * 1.7
		var progress: float = fposmod(_clock / ROLL_SECONDS + seed * 0.23, 1.0)
		var lift: float = lerpf(0.0, 30.0, progress)
		var spread: float = half + lift * 1.8
		var presence: float = sin(progress * PI) * maxf(1.0 - drive * 1.35, 0.0)
		var width: float = lerpf(16.0, 5.0, progress)

		var crest := PackedVector2Array()
		for step in SEGMENTS + 1:
			var ratio: float = float(step) / float(SEGMENTS)
			var x: float = centre_x + (ratio - 0.5) * 2.0 * spread
			var arc: float = sin(ratio * PI) * (11.0 + lift)
			var chop: float = sin(ratio * 9.0 + _clock * 2.4 + seed) * (2.0 + 2.0 * drive)
			crest.append(Vector2(x, water_y + lift - arc * 0.22 + chop))

		var shadow := PackedVector2Array()
		var drop: float = lerpf(2.0, 5.0, progress)
		for point in crest:
			shadow.append(point + Vector2(0.0, drop))

		draw_polyline(shadow, Color(0.10, 0.28, 0.40, 0.22 * presence), width * 1.3, true)
		draw_polyline(crest, Color(0.70, 0.92, 1.0, 0.16 * presence), width * 2.2, true)
		draw_polyline(crest, Color(0.93, 0.98, 1.0, 0.34 * presence), width, true)
		_draw_glints(crest, seed, presence)

	func _draw_glints(crest: PackedVector2Array, seed: float, presence: float) -> void:
		for step in crest.size():
			if step % 3 != 1:
				continue
			var twinkle: float = 0.5 + 0.5 * sin(_clock * 5.0 + seed * 3.0 + float(step) * 1.7)
			var glint_alpha: float = presence * twinkle * 0.6
			if glint_alpha <= 0.03:
				continue
			draw_circle(crest[step], 2.4 + twinkle * 1.4, Color(1.0, 1.0, 1.0, glint_alpha))


class WakeTrail:
	extends Control

	const LANES: int = 4
	const STEPS: int = 24
	const LENGTH: float = 300.0
	const LEAN_SWEEP: float = 90.0

	var phase: float = 0.0
	var drive: float = 0.0
	var lean: float = 0.0

	func _draw() -> void:
		if drive < 0.02:
			return
		for lane in LANES:
			_draw_lane(lane)

	func _draw_lane(lane: int) -> void:
		var side: float = 1.0 if lane % 2 == 0 else -1.0
		var rank: float = float(lane / 2)
		var base_offset: float = 6.0 + rank * 12.0
		var seed: float = float(lane) * 11.3 + 4.0
		var width: float = 8.0 - rank * 2.6
		var strength: float = 0.4 - rank * 0.14

		var points := PackedVector2Array()
		var colors := PackedColorArray()
		for step in STEPS:
			var ratio: float = float(step) / float(STEPS - 1)
			var travel: float = ratio * LENGTH
			var spread: float = travel * (0.16 + rank * 0.05)
			var wobble: float = (
				sin(phase * 2.1 - ratio * 6.0 + seed) * (1.5 + 3.2 * ratio)
				+ sin(phase * 3.4 - ratio * 12.5 + seed * 1.6) * (1.0 + 1.8 * ratio)
			)
			var sweep: float = -lean * LEAN_SWEEP * ratio * ratio
			points.append(Vector2(side * (base_offset + spread) + wobble + sweep, travel))
			var head: float = smoothstep(0.0, 0.10, ratio)
			var tail: float = 1.0 - smoothstep(0.5, 1.0, ratio)
			var a: float = head * tail * strength * (0.4 + 0.6 * drive)
			colors.append(Color(0.94, 0.98, 1.0, a))

		draw_polyline_colors(points, colors, width, true)


class LanternGlow:
	extends Control

	const SPOTS: Array[Vector2] = [
		Vector2(0.500, 0.585),
		Vector2(0.375, 0.655),
		Vector2(0.625, 0.655),
	]
	const RADII: Array[float] = [30.0, 19.0, 19.0]
	const RINGS: int = 4
	const CORE_TINT: Color = Color(1.0, 0.88, 0.58)
	const HALO_TINT: Color = Color(1.0, 0.70, 0.28)

	var drive: float = 0.0
	var _clock: float = 0.0

	func _ready() -> void:
		set_process(true)

	func _process(delta: float) -> void:
		_clock += delta
		queue_redraw()

	func _draw() -> void:
		for lamp in SPOTS.size():
			_draw_lamp(lamp)

	func _draw_lamp(lamp: int) -> void:
		var anchor: Vector2 = SPOTS[lamp] * size
		var radius: float = RADII[lamp]
		var offset: float = float(lamp) * 2.3
		var flicker: float = (
			0.70
			+ 0.15 * sin(_clock * 3.1 + offset)
			+ 0.09 * sin(_clock * 7.9 + offset * 2.1)
			+ 0.06 * sin(_clock * 13.7 + offset * 3.4)
		)
		var lift: float = flicker * (1.0 + 0.30 * drive)
		for ring in RINGS:
			var spread: float = radius * (1.0 + float(ring) * 0.9)
			var wash: float = (0.085 - float(ring) * 0.019) * lift
			if wash <= 0.0:
				continue
			draw_circle(anchor, spread, Color(HALO_TINT, wash))
		draw_circle(anchor, radius * 0.42, Color(CORE_TINT, 0.30 * lift))


class BowWash:
	extends Control

	const BANDS: int = 3
	const STEPS: int = 20
	const CREST_TOP: float = 0.845
	const CREST_FOOT: float = 0.985
	const HULL_HUG: float = 0.215
	const FLARE: float = 0.165
	const LEAN_SHIFT: float = 0.095
	const LEAN_SPLIT: float = 0.34

	var drive: float = 0.0
	var lean: float = 0.0
	var _clock: float = 0.0

	func _ready() -> void:
		set_process(true)

	func _process(delta: float) -> void:
		_clock += delta
		if drive > 0.015:
			queue_redraw()

	func _draw() -> void:
		if drive < 0.02:
			return
		for band in BANDS:
			_draw_side(-1.0, band)
			_draw_side(1.0, band)

	func _draw_side(side: float, band: int) -> void:
		var rank: float = float(band)
		var centre: float = size.x * 0.5 + lean * LEAN_SHIFT * size.x
		var outer: float = 1.0 - side * lean * LEAN_SPLIT
		var width: float = (14.0 - rank * 3.6) * (0.45 + 0.55 * drive) * outer
		var glow: float = (0.34 - rank * 0.09) * drive * outer
		var lane: float = HULL_HUG + rank * 0.021

		var crest := PackedVector2Array()
		var colors := PackedColorArray()
		for step in STEPS:
			var ratio: float = float(step) / float(STEPS - 1)
			var reach: float = lane + FLARE * ratio * ratio
			var chop: float = (
				sin(ratio * 7.4 + _clock * 5.2 + rank * 2.1) * (1.8 + 3.4 * ratio)
				+ sin(ratio * 15.0 - _clock * 3.1 + rank) * 1.4
			) * drive
			crest.append(
				Vector2(
					centre + side * (reach * size.x + chop),
					size.y * lerpf(CREST_TOP, CREST_FOOT, ratio)
				)
			)
			var head: float = smoothstep(0.0, 0.24, ratio)
			var tail: float = 1.0 - smoothstep(0.70, 1.0, ratio)
			colors.append(Color(0.95, 0.99, 1.0, glow * head * tail))

		draw_polyline_colors(crest, colors, width, true)


var _art: ArtFrame = null
var _wake: CPUParticles2D = null
var _churn: CPUParticles2D = null
var _foam_ring: FoamRing = null
var _wake_trail: WakeTrail = null
var _lanterns: LanternGlow = null
var _bow_wash: BowWash = null
var _embers: CPUParticles2D = null
var _port_smoke: CPUParticles2D = null
var _starboard_smoke: CPUParticles2D = null
var _anchor: Vector2 = Vector2.ZERO
var _base_scale: float = 1.0
var _bob_phase: float = 0.0
var _roll_phase: float = 0.0
var _breath_phase: float = 0.0
var _steer: float = 0.0
var _drive: float = 0.0
var _under_way: bool = false
var _heading: float = 0.0
var _straight_art: String = ""
var _turn_left_art: String = ""
var _turn_right_art: String = ""


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false

	_wake_trail = WakeTrail.new()
	_wake_trail.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_wake_trail)

	_wake = _build_wake()
	add_child(_wake)

	_churn = _build_churn()
	add_child(_churn)

	_art = ArtFrame.new()
	_art.set_anchors_preset(Control.PRESET_FULL_RECT)
	_art.caption = "ship"
	add_child(_art)

	_bow_wash = BowWash.new()
	_bow_wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_bow_wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_bow_wash)

	_lanterns = LanternGlow.new()
	_lanterns.set_anchors_preset(Control.PRESET_FULL_RECT)
	_lanterns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lanterns.material = _additive()
	add_child(_lanterns)

	_embers = _build_embers()
	add_child(_embers)

	_port_smoke = _build_gunsmoke(-1.0)
	add_child(_port_smoke)

	_starboard_smoke = _build_gunsmoke(1.0)
	add_child(_starboard_smoke)

	_foam_ring = FoamRing.new()
	_foam_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	_foam_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_foam_ring)

	if not _straight_art.is_empty():
		_art.swap_to(_straight_art)

	set_process(true)


func dress(straight_path: String, turn_left_path: String, turn_right_path: String) -> void:
	_straight_art = straight_path
	_turn_left_art = turn_left_path
	_turn_right_art = turn_right_path
	if _art != null:
		_art.swap_to(straight_path)
		_art.flip_h = false


func settle_at(spot: Vector2) -> void:
	_anchor = spot
	_base_scale = 1.0
	position = spot
	pivot_offset = Vector2(size.x * 0.5, size.y * 0.62)
	_wake.position = Vector2(size.x * 0.5, size.y * 0.95)
	_wake.emission_rect_extents = Vector2(size.x * 0.17, 10.0)
	_churn.position = Vector2(size.x * 0.5, size.y * 0.925)
	_churn.emission_rect_extents = Vector2(size.x * 0.19, 7.0)
	_wake_trail.position = Vector2(size.x * 0.5, size.y * 0.90)
	_embers.position = Vector2(size.x * 0.5, size.y * 0.60)
	_embers.emission_rect_extents = Vector2(size.x * 0.13, 8.0)
	_port_smoke.position = Vector2(size.x * GUNPORT_X, size.y * GUNPORT_Y)
	_starboard_smoke.position = Vector2(size.x * (1.0 - GUNPORT_X), size.y * GUNPORT_Y)


func travel_to(target_centre: Vector2, end_scale: float, seconds: float) -> void:
	var voyage: Tween = create_tween()
	voyage.set_parallel(true)
	voyage.tween_method(_glide_anchor, _anchor, target_centre - size * 0.5, seconds).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_IN_OUT)
	voyage.tween_method(_shrink_to, _base_scale, end_scale, seconds).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_IN_OUT)
	await voyage.finished


func return_to(home_spot: Vector2, seconds: float) -> void:
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_method(_glide_anchor, _anchor, home_spot, seconds).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_IN_OUT)
	tween.tween_method(_shrink_to, _base_scale, 1.0, seconds).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_IN_OUT)
	await tween.finished


func arm(has_guns: bool) -> void:
	_port_smoke.emitting = has_guns
	_starboard_smoke.emitting = has_guns


func set_under_way(active: bool) -> void:
	_under_way = active
	_wake.emitting = active
	var haste: float = EMBER_SAIL_SPEED if active else 1.0
	_embers.speed_scale = haste
	_port_smoke.speed_scale = haste
	_starboard_smoke.speed_scale = haste


func steer(direction: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_method(_set_steer, _steer, clampf(direction, -1.0, 1.0), STEER_SECONDS)
	tween.set_trans(Tween.TRANS_SINE)


func set_heading(direction: float) -> void:
	steer(direction)
	var settled: float = clampf(direction, -1.0, 1.0)
	if is_equal_approx(settled, _heading):
		return
	_heading = settled

	var target_art: String = _straight_art
	var target_flip: bool = false
	if settled < -0.05:
		if ResourceLoader.exists(_turn_left_art):
			target_art = _turn_left_art
		elif ResourceLoader.exists(_turn_right_art):
			target_art = _turn_right_art
			target_flip = true
	elif settled > 0.05:
		if ResourceLoader.exists(_turn_right_art):
			target_art = _turn_right_art
		elif ResourceLoader.exists(_turn_left_art):
			target_art = _turn_left_art
			target_flip = true

	_art.pivot_offset = _art.size * 0.5
	var turn: Tween = create_tween()
	turn.tween_property(_art, "scale:x", 0.55, TURN_SECONDS * 0.45).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_IN)
	turn.tween_callback(_swap_heading_art.bind(target_art, target_flip))
	turn.tween_property(_art, "scale:x", 1.0, TURN_SECONDS * 0.55).set_trans(
		Tween.TRANS_BACK
	).set_ease(Tween.EASE_OUT)


func is_under_way() -> bool:
	return _under_way


func moor() -> void:
	set_under_way(false)
	set_heading(0.0)


func _swap_heading_art(path: String, flip: bool) -> void:
	_art.swap_to(path)
	_art.flip_h = flip


func _glide_anchor(value: Vector2) -> void:
	_anchor = value


func _shrink_to(value: float) -> void:
	_base_scale = value


func _set_steer(value: float) -> void:
	_steer = value


func _process(delta: float) -> void:
	_drive = move_toward(_drive, 1.0 if _under_way else 0.0, delta * DRIVE_RATE)

	var quicken: float = 1.0 + _drive * 0.5
	_bob_phase += delta / BOB_SECONDS * TAU * quicken
	_roll_phase += delta / ROLL_SECONDS * TAU
	_breath_phase += delta / BREATH_SECONDS * TAU

	var bob: float = sin(_bob_phase) * BOB_HEIGHT * _base_scale * (1.0 + _drive * DRIVE_BOB_BOOST)
	var sway: float = cos(_bob_phase * 0.5) * (3.0 + 3.0 * _drive) * _base_scale
	var roll: float = sin(_roll_phase + 0.9) * ROLL_DEGREES

	var breath: float = sin(_breath_phase) * (1.0 + _drive * 0.6)
	var surge: float = _base_scale * (1.0 + _drive * DRIVE_SCALE)

	position = _anchor + Vector2(sway, bob - SURGE_LIFT * _drive * _base_scale)
	rotation = deg_to_rad(roll + _steer * STEER_DEGREES)
	scale = Vector2(
		1.0 + breath * BREATH_WIDTH, 1.0 - breath * BREATH_HEIGHT
	) * surge

	_lanterns.drive = _drive
	_bow_wash.drive = _drive
	_bow_wash.lean = _steer
	_foam_ring.drive = _drive
	_wake_trail.phase = _bob_phase
	_wake_trail.drive = _drive
	_wake_trail.lean = _steer
	_wake_trail.queue_redraw()


func _additive() -> CanvasItemMaterial:
	var glow := CanvasItemMaterial.new()
	glow.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	return glow


func _swell_curve() -> Curve:
	var curve := Curve.new()
	curve.add_point(Vector2(0.0, 0.3))
	curve.add_point(Vector2(1.0, 2.2))
	return curve


func _build_embers() -> CPUParticles2D:
	var motes := CPUParticles2D.new()
	motes.amount = 14
	motes.lifetime = 2.7
	motes.preprocess = 2.0
	motes.emitting = true
	motes.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	motes.emission_rect_extents = Vector2(60.0, 8.0)
	motes.direction = Vector2(0, -1)
	motes.spread = 26.0
	motes.gravity = Vector2(0, -16.0)
	motes.initial_velocity_min = 6.0
	motes.initial_velocity_max = 21.0
	motes.texture = Feel.soft_dot()
	motes.scale_amount_min = 0.03
	motes.scale_amount_max = 0.08
	motes.damping_min = 2.0
	motes.damping_max = 7.0
	motes.color = Color(1.0, 0.84, 0.48, 0.7)

	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.92, 0.64, 0.0))
	ramp.set_color(1, Color(1.0, 0.58, 0.22, 0.0))
	ramp.add_point(0.34, Color(1.0, 0.86, 0.52, 0.55))
	motes.color_ramp = ramp

	return motes


func _build_gunsmoke(side: float) -> CPUParticles2D:
	var smoke := CPUParticles2D.new()
	smoke.amount = 16
	smoke.lifetime = 3.8
	smoke.preprocess = 3.4
	smoke.emitting = true
	smoke.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	smoke.emission_sphere_radius = 7.0
	smoke.direction = Vector2(side * 0.75, -1.0)
	smoke.spread = 20.0
	smoke.gravity = Vector2(side * 10.0, -16.0)
	smoke.initial_velocity_min = 14.0
	smoke.initial_velocity_max = 30.0
	smoke.angular_velocity_min = -22.0
	smoke.angular_velocity_max = 22.0
	smoke.texture = Feel.soft_dot()
	smoke.scale_amount_min = 0.42
	smoke.scale_amount_max = 0.70
	smoke.scale_amount_curve = _swell_curve()
	smoke.color = Color(0.56, 0.51, 0.52, 0.55)

	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.66, 0.56, 0.51, 0.7))
	ramp.set_color(1, Color(0.62, 0.62, 0.66, 0.0))
	ramp.add_point(0.45, Color(0.62, 0.58, 0.6, 0.45))
	smoke.color_ramp = ramp

	return smoke


func _build_churn() -> CPUParticles2D:
	var bubbles := CPUParticles2D.new()
	bubbles.amount = 32
	bubbles.lifetime = 0.9
	bubbles.preprocess = 1.0
	bubbles.emitting = true
	bubbles.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	bubbles.emission_rect_extents = Vector2(90.0, 7.0)
	bubbles.direction = Vector2(0, -1)
	bubbles.spread = 70.0
	bubbles.gravity = Vector2(0, 90)
	bubbles.initial_velocity_min = 16.0
	bubbles.initial_velocity_max = 56.0
	bubbles.texture = Feel.soft_dot()
	bubbles.scale_amount_min = 0.07
	bubbles.scale_amount_max = 0.16
	bubbles.color = Color(0.93, 0.98, 1.0, 0.65)

	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.7))
	ramp.set_color(1, Color(0.8, 0.92, 1.0, 0.0))
	bubbles.color_ramp = ramp

	return bubbles


func _build_wake() -> CPUParticles2D:
	var spray := CPUParticles2D.new()
	spray.amount = 92
	spray.lifetime = 1.9
	spray.emitting = false
	spray.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	spray.emission_rect_extents = Vector2(84.0, 12.0)
	spray.direction = Vector2(0, 1)
	spray.spread = 52.0
	spray.gravity = Vector2(0, 150)
	spray.initial_velocity_min = 80.0
	spray.initial_velocity_max = 230.0
	spray.texture = Feel.soft_dot()
	spray.scale_amount_min = 0.12
	spray.scale_amount_max = 0.30
	spray.damping_min = 10.0
	spray.damping_max = 36.0
	spray.color = Color(0.92, 0.98, 1.0, 0.7)

	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.9))
	ramp.set_color(1, Color(0.75, 0.9, 1.0, 0.0))
	spray.color_ramp = ramp

	return spray
