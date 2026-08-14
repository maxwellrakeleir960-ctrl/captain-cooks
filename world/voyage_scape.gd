class_name VoyageScape
extends Control

signal isle_chosen(slot: int)

const REALM_STEMS: Array[String] = [
	"res://art/bg/bg_voyage",
	"res://art/bg/bg_voyage_r2",
	"res://art/bg/bg_voyage_r3",
]
const REALM_TITLES: Array[String] = ["Sunset Shallows", "Emerald Reaches", "Gilded Graveyard"]
const SCENE_SIZE: Vector2 = Vector2(1080, 1920)

const ZONES: Array[Vector2] = [
	Vector2(0.170, 0.378),
	Vector2(0.512, 0.394),
	Vector2(0.824, 0.374),
]
const AMBIENCE: Array[Dictionary] = [{}, {}, {}]

const ZONE_ROW_RATIO: float = 0.36
const CENTER_SLOT: int = 1
const DOLLY_SCALE_CENTER: float = 2.2
const DOLLY_SCALE_SIDE: float = 2.9
const ISLE_REVEAL_ZOOM: float = 2.4
const PASS_SECONDS: float = 1.0
const STRAIGHTEN_AT: float = 0.62
const STORM_SECONDS: float = 0.45
const SHIP_SIZE: Vector2 = Vector2(560, 665)
const ARRIVE_GAP: float = 90.0
const ARRIVE_SCALE: float = 0.8

const FLOW_RISE_SECONDS: float = 0.8
const WAVE_CYCLE_RATE: float = 1.5

const HAIL_DROP: float = 2.0
const HAIL_BAND_RATIO: float = 0.42
const HAIL_TOP_MODE_LIMIT: float = 60.0
const HAIL_INSET: float = 90.0
const HAIL_FADE: float = 0.25


class SceneCanvas:
	extends Control

	const DEEP_BAND_TOP: float = 1840.0

	var frames: Array[Texture2D] = []
	var frame_a: int = 0
	var frame_b: int = 0
	var blend: float = 0.0
	var storm: Texture2D = null
	var storm_mix: float = 0.0
	var crop_y: float = 0.0
	var crop_h: float = SCENE_SIZE.y
	var disp_scale: float = 1.0

	func _frame(index: int) -> Texture2D:
		if index < 0 or index >= frames.size():
			return null
		return frames[index]

	func _draw() -> void:
		if size.x <= 0.0 or size.y <= 0.0:
			return
		var main_screen_h: float = (DEEP_BAND_TOP - crop_y) * disp_scale
		var band_screen_h: float = maxf(size.y - main_screen_h, 0.0)
		var main_region := Rect2(0.0, crop_y, SCENE_SIZE.x, DEEP_BAND_TOP - crop_y)
		var main_target := Rect2(Vector2.ZERO, Vector2(size.x, main_screen_h))
		var band_region := Rect2(
			0.0, DEEP_BAND_TOP, SCENE_SIZE.x, SCENE_SIZE.y - DEEP_BAND_TOP
		)
		var band_target := Rect2(
			Vector2(0.0, main_screen_h), Vector2(size.x, band_screen_h)
		)

		var base: Texture2D = _frame(frame_a)
		if base == null:
			draw_rect(Rect2(Vector2.ZERO, size), Palette.OCEAN, true)
		else:
			draw_texture_rect_region(base, main_target, main_region)
			if band_screen_h > 0.0:
				draw_texture_rect_region(base, band_target, band_region)

		var over: Texture2D = _frame(frame_b)
		if over != null and blend > 0.003 and frame_b != frame_a:
			var tint := Color(1, 1, 1, blend)
			draw_texture_rect_region(over, main_target, main_region, tint)
			if band_screen_h > 0.0:
				draw_texture_rect_region(over, band_target, band_region, tint)

		if storm != null and storm_mix > 0.0:
			var veil := Color(1, 1, 1, storm_mix)
			draw_texture_rect_region(storm, main_target, main_region, veil)
			if band_screen_h > 0.0:
				draw_texture_rect_region(storm, band_target, band_region, veil)


var _canvas: SceneCanvas = null
var _sea: Sea = null
var _ship: ShipRig = null
var _berths: Array[IsleBerth] = []
var _smoke: CPUParticles2D = null
var _snow: CPUParticles2D = null
var _sparkle: CPUParticles2D = null
var _flow: float = 0.0
var _water_clock: float = 0.0
var _realm: int = 0
var _hail: MarginContainer = null
var _hail_call: Label = null
var reserved_top: float = 0.0
var reserved_bottom: float = 0.0


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_canvas = SceneCanvas.new()
	add_child(_canvas)
	_load_realm_frames()

	_smoke = _build_smoke()
	_canvas.add_child(_smoke)

	_snow = _build_snow()
	_canvas.add_child(_snow)

	_sparkle = _build_sparkle()
	_canvas.add_child(_sparkle)

	for slot in ZONES.size():
		var berth := IsleBerth.new()
		berth.visible = false
		berth.picked.connect(_on_berth_picked)
		_canvas.add_child(berth)
		_berths.append(berth)

	_sea = Sea.new()
	_sea.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_sea)

	_ship = ShipRig.new()
	_ship.size = SHIP_SIZE
	add_child(_ship)

	_hail = _build_hail()
	_hail.z_index = 10
	add_child(_hail)

	resized.connect(_layout)
	call_deferred("_layout")
	set_process(true)


func _process(delta: float) -> void:
	_water_clock += delta * lerpf(0.35, WAVE_CYCLE_RATE, _flow)

	if _flow < 0.5:
		_canvas.frame_a = 0
		_canvas.frame_b = mini(1, _canvas.frames.size() - 1)
		_canvas.blend = _flow
	else:
		var cycle: float = fposmod(_water_clock, 3.0)
		var step: int = int(cycle)
		_canvas.frame_a = 1 + step
		_canvas.frame_b = 1 + ((step + 1) % 3)
		_canvas.blend = smoothstep(0.0, 1.0, cycle - float(step))

	_canvas.queue_redraw()


func realm_count() -> int:
	var available: int = 0
	for stem in REALM_STEMS:
		if ResourceLoader.exists(stem + ".png"):
			available += 1
	return maxi(available, 1)


func set_realm(index: int) -> void:
	var settled: int = clampi(index, 0, REALM_STEMS.size() - 1)
	if not ResourceLoader.exists(REALM_STEMS[settled] + ".png"):
		settled = 0
	if settled == _realm:
		return
	_realm = settled
	_load_realm_frames()
	_seat_ambience()
	_canvas.queue_redraw()


func realm_index() -> int:
	return _realm


func realm_title() -> String:
	return REALM_TITLES[_realm]


func realm_title_at(index: int) -> String:
	return REALM_TITLES[clampi(index, 0, REALM_TITLES.size() - 1)]


func _load_realm_frames() -> void:
	var stem: String = REALM_STEMS[_realm]
	_canvas.frames = [
		_fetch_scene(stem + "_calm.png"),
		_fetch_scene(stem + ".png"),
		_fetch_scene(stem + "_wave_b.png"),
		_fetch_scene(stem + "_wave_c.png"),
	]
	_canvas.storm = _fetch_scene(stem + "_storm.png")


func _seat_ambience() -> void:
	var seats: Dictionary = AMBIENCE[mini(_realm, AMBIENCE.size() - 1)]
	for pair: Array in [[_smoke, &"smoke"], [_snow, &"snow"], [_sparkle, &"sparkle"]]:
		var emitter: CPUParticles2D = pair[0]
		var key: StringName = pair[1]
		if emitter == null:
			continue
		var seated: bool = seats.has(key)
		emitter.emitting = seated
		emitter.visible = seated
		if seated:
			emitter.position = _tex_disp(seats[key])


func dress_ship(straight_path: String, turn_left_path: String, turn_right_path: String) -> void:
	_ship.dress(straight_path, turn_left_path, turn_right_path)


func arm_ship(has_guns: bool) -> void:
	_ship.arm(has_guns)


func hail(words: String) -> void:
	if _hail_call.text == words:
		return
	_hail_call.text = words
	if words.is_empty():
		_hail.visible = false
		return
	_hail.visible = true
	_hail.modulate.a = 0.0
	var tween: Tween = create_tween()
	tween.tween_property(_hail, "modulate:a", 1.0, HAIL_FADE)


func clear() -> void:
	for berth in _berths:
		berth.visible = false
	_canvas.scale = Vector2.ONE
	_canvas.position = Vector2.ZERO
	_set_storm_mix(0.0)
	_flow = 0.0


func set_swell(amount: float) -> void:
	_sea.set_swell(amount)


func deal(tag: String) -> void:
	_canvas.scale = Vector2.ONE
	_canvas.position = Vector2.ZERO
	_set_storm_mix(0.0)
	for slot in _berths.size():
		var opener: Tween = create_tween()
		opener.tween_interval(0.02 + 0.11 * slot)
		opener.tween_callback(_present.bind(slot, tag))


func mark(slot: int) -> void:
	for other in _berths.size():
		var berth := _berths[other]
		if other == slot:
			berth.mark()
			berth.z_index = 2
			continue
		berth.disabled = true
		var soften: Tween = create_tween()
		soften.tween_property(berth, "modulate", Color(0.8, 0.83, 0.9, 0.75), 0.3)


func approach(slot: int, seconds: float) -> void:
	for berth in _berths:
		berth.depart()
	_sea.set_under_way(true)
	_ship.set_under_way(true)
	var bearing: float = ZONES[slot].x - 0.5
	_ship.set_heading(signf(bearing) if absf(bearing) > 0.04 else 0.0)

	var rise: Tween = create_tween()
	rise.tween_method(_set_flow, _flow, 1.0, FLOW_RISE_SECONDS)

	var straighten: Tween = create_tween()
	straighten.tween_interval(seconds * STRAIGHTEN_AT)
	straighten.tween_callback(_ship.set_heading.bind(0.0))

	for other in _berths.size():
		if other == slot:
			continue
		var berth := _berths[other]
		if not berth.visible:
			continue
		var fade: Tween = create_tween()
		fade.tween_interval(seconds * 0.45)
		fade.tween_property(berth, "modulate:a", 0.0, seconds * 0.4)

	var dolly_scale: float = DOLLY_SCALE_CENTER if slot == CENTER_SLOT else DOLLY_SCALE_SIDE
	var zone: Vector2 = _zone_disp(slot)
	_canvas.pivot_offset = zone
	var arrive_y: float = reserved_top + (size.y - reserved_top - reserved_bottom) * 0.30
	var shift: Vector2 = _covered_shift(
		Vector2(size.x * 0.5, arrive_y) - zone, zone, dolly_scale
	)
	var chosen := _berths[slot]
	chosen.pivot_offset = Vector2(chosen.size.x * 0.5, IsleBerth.ART_SIDE * 0.5)
	var isle_zoom: Tween = create_tween()
	isle_zoom.tween_property(
		chosen, "scale", Vector2.ONE * (ISLE_REVEAL_ZOOM / dolly_scale), seconds
	).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

	var dolly: Tween = create_tween()
	dolly.set_parallel(true)
	dolly.tween_property(_canvas, "scale", Vector2.ONE * dolly_scale, seconds).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_IN_OUT)
	dolly.tween_property(_canvas, "position", shift, seconds).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_IN_OUT)

	var island_centre: Vector2 = shift + zone
	await _ship.travel_to(
		island_centre + Vector2(0.0, ARRIVE_GAP), ARRIVE_SCALE, seconds
	)

	_ship.moor()
	_sea.set_under_way(false)


func reveal(slot: int, isle: Isle) -> void:
	_berths[slot].reveal(isle)


func hide_ship() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_ship, "modulate:a", 0.0, 0.25)


func flag_danger(slot: int) -> void:
	_berths[slot].flag_as_peril()


func isle_spot(slot: int) -> Vector2:
	var zone: Vector2 = _zone_disp(slot)
	return (
		_canvas.position
		+ _canvas.pivot_offset
		+ (zone - _canvas.pivot_offset) * _canvas.scale.x
	)


func storm() -> void:
	_ship.moor()
	_sea.set_under_way(false)
	_sea.set_swell(2.2)
	var calm_down: Tween = create_tween()
	calm_down.tween_method(_set_flow, _flow, 0.0, STORM_SECONDS)
	var darken: Tween = create_tween()
	darken.tween_method(_set_storm_mix, _canvas.storm_mix, 1.0, STORM_SECONDS)


func pass_stage() -> void:
	var reappear: Tween = create_tween()
	reappear.tween_property(_ship, "modulate:a", 1.0, PASS_SECONDS * 0.5)

	var ease_off: Tween = create_tween()
	ease_off.tween_method(_set_flow, _flow, 0.0, PASS_SECONDS)

	for berth in _berths:
		if not berth.visible:
			continue
		var fade: Tween = create_tween()
		fade.tween_property(berth, "modulate:a", 0.0, PASS_SECONDS * 0.55)

	var settle: Tween = create_tween()
	settle.set_parallel(true)
	settle.tween_property(_canvas, "scale", Vector2.ONE, PASS_SECONDS).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_IN_OUT)
	settle.tween_property(_canvas, "position", Vector2.ZERO, PASS_SECONDS).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_IN_OUT)

	await _ship.return_to(_ship_home(), PASS_SECONDS)

	for berth in _berths:
		berth.visible = false
		berth.modulate = Color.WHITE
		berth.z_index = 1
	_ship.set_under_way(false)
	_sea.set_under_way(false)
	_ship.settle_at(_ship_home())


func _present(slot: int, tag: String) -> void:
	var berth := _berths[slot]
	berth.visible = true
	berth.z_index = 1
	berth.modulate = Color.WHITE
	berth.scale = Vector2.ONE
	berth.position = _zone_disp(slot) - Vector2(berth.size.x * 0.5, IsleBerth.ART_SIDE * 0.5)
	berth.deal(slot, tag)
	Feel.pop_in(self, berth, 0.3)


func _build_hail() -> MarginContainer:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(Palette.ABYSS, 0.86)
	plate.set_corner_radius_all(20)
	plate.content_margin_left = 26.0
	plate.content_margin_right = 26.0
	plate.content_margin_top = 10.0
	plate.content_margin_bottom = 12.0

	var wrap := MarginContainer.new()
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.visible = false
	wrap.add_theme_constant_override("margin_left", int(HAIL_INSET))
	wrap.add_theme_constant_override("margin_right", int(HAIL_INSET))
	wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	wrap.offset_left = 0.0
	wrap.offset_right = 0.0
	wrap.offset_top = HAIL_DROP
	wrap.offset_bottom = 0.0

	var plaque := PanelContainer.new()
	plaque.add_theme_stylebox_override("panel", plate)
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(plaque)

	_hail_call = Label.new()
	_hail_call.theme_type_variation = Palette.MUTED_VARIANT
	_hail_call.add_theme_font_override("font", load("res://art/fonts/LilitaOne-Regular.ttf") as Font)
	_hail_call.add_theme_color_override("font_color", Color.WHITE)
	_hail_call.add_theme_color_override("font_outline_color", Palette.ABYSS)
	_hail_call.add_theme_constant_override("outline_size", 7)
	_hail_call.add_theme_font_size_override("font_size", 30)
	_hail_call.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hail_call.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hail_call.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.add_child(_hail_call)

	return wrap


func _build_smoke() -> CPUParticles2D:
	var plume := CPUParticles2D.new()
	plume.amount = 40
	plume.lifetime = 4.6
	plume.preprocess = 4.2
	plume.emitting = true
	plume.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	plume.emission_sphere_radius = 8.0
	plume.direction = Vector2(0.12, -1.0)
	plume.spread = 14.0
	plume.gravity = Vector2(9.0, -16.0)
	plume.initial_velocity_min = 16.0
	plume.initial_velocity_max = 34.0
	plume.angular_velocity_min = -22.0
	plume.angular_velocity_max = 22.0
	plume.texture = Feel.soft_dot()
	plume.scale_amount_min = 0.7
	plume.scale_amount_max = 1.1

	var growth := Curve.new()
	growth.add_point(Vector2(0.0, 0.3))
	growth.add_point(Vector2(1.0, 2.2))
	plume.scale_amount_curve = growth

	plume.color = Color(0.56, 0.51, 0.52, 0.55)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.66, 0.56, 0.51, 0.7))
	ramp.set_color(1, Color(0.62, 0.62, 0.66, 0.0))
	ramp.add_point(0.45, Color(0.62, 0.58, 0.6, 0.45))
	plume.color_ramp = ramp

	return plume


func _build_snow() -> CPUParticles2D:
	var flurry := CPUParticles2D.new()
	flurry.amount = 40
	flurry.lifetime = 4.2
	flurry.preprocess = 4.0
	flurry.emitting = true
	flurry.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	flurry.emission_rect_extents = Vector2(56.0, 34.0)
	flurry.direction = Vector2(0.3, 1.0)
	flurry.spread = 34.0
	flurry.gravity = Vector2(5.0, 28.0)
	flurry.initial_velocity_min = 6.0
	flurry.initial_velocity_max = 18.0
	flurry.texture = Feel.soft_dot()
	flurry.scale_amount_min = 0.10
	flurry.scale_amount_max = 0.18

	flurry.color = Color(1.0, 1.0, 1.0, 1.0)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0.0))
	ramp.set_color(1, Color(0.92, 0.97, 1.0, 0.0))
	ramp.add_point(0.22, Color(1, 1, 1, 1.0))
	ramp.add_point(0.75, Color(0.95, 0.98, 1.0, 0.7))
	flurry.color_ramp = ramp

	return flurry


func _build_sparkle() -> CPUParticles2D:
	var glints := CPUParticles2D.new()
	glints.amount = 28
	glints.lifetime = 2.2
	glints.preprocess = 2.2
	glints.emitting = true
	glints.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	glints.emission_rect_extents = Vector2(56.0, 26.0)
	glints.direction = Vector2(0, -1)
	glints.spread = 42.0
	glints.gravity = Vector2(0, -9.0)
	glints.initial_velocity_min = 4.0
	glints.initial_velocity_max = 11.0
	glints.texture = Feel.soft_dot()
	glints.scale_amount_min = 0.09
	glints.scale_amount_max = 0.17

	var twinkle := Curve.new()
	twinkle.add_point(Vector2(0.0, 0.2))
	twinkle.add_point(Vector2(0.4, 1.0))
	twinkle.add_point(Vector2(1.0, 0.15))
	glints.scale_amount_curve = twinkle

	glints.color = Color(1.0, 0.97, 0.85, 1.0)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1.0, 0.98, 0.9, 0.0))
	ramp.set_color(1, Color(Palette.GOLD, 0.0))
	ramp.add_point(0.3, Color(1.0, 0.99, 0.92, 1.0))
	ramp.add_point(0.7, Color(Palette.GOLD_LIGHT, 0.6))
	glints.color_ramp = ramp

	return glints


func _fetch_scene(path: String) -> Texture2D:
	if not ResourceLoader.exists(path):
		return null
	return load(path) as Texture2D


func _set_storm_mix(value: float) -> void:
	_canvas.storm_mix = value
	_canvas.queue_redraw()


func _set_flow(value: float) -> void:
	_flow = value


func _covered_shift(wanted: Vector2, pivot: Vector2, dolly: float) -> Vector2:
	var grow: float = dolly - 1.0
	return Vector2(
		clampf(wanted.x, (size.x - pivot.x) * -grow, pivot.x * grow),
		clampf(wanted.y, (size.y - pivot.y) * -grow, pivot.y * grow)
	)


func _tex_disp(tex_point: Vector2) -> Vector2:
	return Vector2(
		tex_point.x * SCENE_SIZE.x * _canvas.disp_scale,
		(tex_point.y * SCENE_SIZE.y - _canvas.crop_y) * _canvas.disp_scale
	)


func _zone_disp(slot: int) -> Vector2:
	return _tex_disp(ZONES[slot])


func _ship_home() -> Vector2:
	return Vector2(
		(size.x - SHIP_SIZE.x) * 0.5, size.y - reserved_bottom - SHIP_SIZE.y * 1.08
	)


func set_reserved_bottom(pixels: float) -> void:
	if is_equal_approx(reserved_bottom, pixels):
		return
	reserved_bottom = pixels
	_layout()


func set_reserved_top(pixels: float) -> void:
	if is_equal_approx(reserved_top, pixels):
		return
	reserved_top = pixels
	_seat_hail()
	_layout()


func _seat_hail() -> void:
	if reserved_top < HAIL_TOP_MODE_LIMIT:
		_hail.offset_top = reserved_top + HAIL_DROP
		return
	var usable: float = maxf(size.y - reserved_top - reserved_bottom, 1.0)
	_hail.offset_top = reserved_top + usable * HAIL_BAND_RATIO


func _on_berth_picked(slot: int) -> void:
	isle_chosen.emit(slot)


func _layout() -> void:
	if size.x <= 0.0 or size.y <= 0.0:
		return

	_canvas.size = size
	_canvas.disp_scale = size.x / SCENE_SIZE.x
	_canvas.crop_h = minf(size.y / _canvas.disp_scale, SCENE_SIZE.y)
	var row_ty: float = (ZONES[0].y + ZONES[1].y + ZONES[2].y) / 3.0 * SCENE_SIZE.y
	var usable: float = maxf(size.y - reserved_top - reserved_bottom, 1.0)
	var row_ratio: float = (reserved_top + usable * ZONE_ROW_RATIO) / size.y
	_canvas.crop_y = clampf(
		row_ty - row_ratio * _canvas.crop_h, 0.0, SCENE_SIZE.y - _canvas.crop_h
	)
	_canvas.queue_redraw()

	_seat_hail()
	_seat_ambience()

	_ship.size = SHIP_SIZE
	if not _ship.is_under_way():
		_ship.settle_at(_ship_home())

	for slot in _berths.size():
		var berth := _berths[slot]
		if berth.visible and not berth.is_settled and not berth.is_marked:
			berth.position = _zone_disp(slot) - Vector2(
				berth.size.x * 0.5, IsleBerth.ART_SIDE * 0.5
			)
