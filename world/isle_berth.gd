class_name IsleBerth
extends Button

signal picked(slot: int)

const BERTH_SIZE: Vector2 = Vector2(300, 372)
const ART_SIDE: float = 300.0
const FRAME_SIDE: float = 272.0
const PLAQUE_Y: float = 288.0
const BOB_SECONDS: float = 2.9
const BOB_LIFT: float = 5.5
const BOB_SWAY_DEGREES: float = 1.2
const FRAME_PULSE_RATE: float = 4.2
const FRAME_GLOW_LAYERS: int = 3
const DEPART_SECONDS: float = 0.22
const FLAG_SWAP_SECONDS: float = 0.18
const PERIL_REVEAL_SCALE: float = 1.3
const PILL_TEXT_COLOR: Color = Color("ffd400")

var slot: int = 0
var is_settled: bool = false
var is_marked: bool = false

var _deckle: Control = null
var _art: ArtFrame = null
var _tag: Label = null
var _flag: Label = null
var _pill: PanelContainer = null
var _clock: float = 0.0
var _phase: float = 0.0
var _frame_alpha: float = 0.0
var _glow_layers: Array[StyleBoxFlat] = []
var _ring := StyleBoxFlat.new()
var _pill_style := StyleBoxFlat.new()


func _init() -> void:
	for layer in FRAME_GLOW_LAYERS:
		var glow := StyleBoxFlat.new()
		glow.draw_center = false
		glow.set_border_width_all(12 + layer * 9)
		glow.set_corner_radius_all(36 + layer * 12)
		_glow_layers.append(glow)
	_ring.draw_center = false
	_ring.set_border_width_all(5)
	_ring.set_corner_radius_all(32)
	_pill_style.bg_color = Color(Palette.ABYSS, 0.78)
	_pill_style.set_corner_radius_all(14)
	_pill_style.border_color = Palette.GOLD_MID
	_pill_style.set_border_width_all(3)
	_pill_style.content_margin_left = 22.0
	_pill_style.content_margin_right = 22.0
	_pill_style.content_margin_top = 8.0
	_pill_style.content_margin_bottom = 8.0


func _ready() -> void:
	size = BERTH_SIZE
	pivot_offset = size * 0.5
	theme_type_variation = Palette.GHOST_VARIANT
	focus_mode = Control.FOCUS_NONE
	pressed.connect(_on_pressed)

	_deckle = Control.new()
	_deckle.set_anchors_preset(Control.PRESET_FULL_RECT)
	_deckle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_deckle)

	_art = ArtFrame.new()
	_art.position = Vector2.ZERO
	_art.size = Vector2(ART_SIDE, ART_SIDE)
	_art.caption = ""
	_art.show_placeholder = false
	_deckle.add_child(_art)

	_flag = Label.new()
	_flag.text = "DANGER"
	_flag.theme_type_variation = Palette.HEADING_VARIANT
	_flag.add_theme_color_override("font_color", Palette.PERIL_GLOW)
	_flag.add_theme_stylebox_override("normal", _flag_backing())
	_flag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_flag.position = Vector2(0.0, PLAQUE_Y - 8.0)
	_flag.size = Vector2(ART_SIDE, 64.0)
	_flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flag.visible = false
	_deckle.add_child(_flag)

	_pill = PanelContainer.new()
	_pill.add_theme_stylebox_override("panel", _pill_style)
	_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_deckle.add_child(_pill)

	_tag = Label.new()
	_tag.theme_type_variation = Palette.GOLD_VARIANT
	_tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_tag.add_theme_font_size_override("font_size", 42)
	_tag.add_theme_constant_override("outline_size", 4)
	_tag.add_theme_color_override("font_shadow_color", Color(0.05, 0.07, 0.11, 0.85))
	_tag.add_theme_constant_override("shadow_offset_x", 0)
	_tag.add_theme_constant_override("shadow_offset_y", 3)
	_tag.add_theme_constant_override("shadow_outline_size", 4)
	_pill.add_child(_tag)

	_pill.resized.connect(_seat_pill)

	set_process(true)


func _seat_pill() -> void:
	_pill.position = Vector2((size.x - _pill.size.x) * 0.5, PLAQUE_Y)


func _flag_backing() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Palette.ABYSS, 0.78)
	style.set_corner_radius_all(16)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	return style


func _process(delta: float) -> void:
	_clock += delta
	var wave: float = (_clock / BOB_SECONDS + _phase) * TAU
	_deckle.pivot_offset = _deckle.size * 0.5
	_deckle.position.y = sin(wave) * BOB_LIFT
	_deckle.rotation = deg_to_rad(sin(wave * 0.8) * BOB_SWAY_DEGREES)
	if _frame_alpha > 0.0:
		queue_redraw()


func _draw() -> void:
	if _frame_alpha <= 0.0:
		return
	var pulse: float = 0.55 + 0.40 * (0.5 + 0.5 * sin(_clock * FRAME_PULSE_RATE))
	var inset: float = (size.x - FRAME_SIDE) * 0.5
	var top: float = (ART_SIDE - FRAME_SIDE) * 0.5
	var base := Rect2(inset, top, FRAME_SIDE, FRAME_SIDE)
	for layer in FRAME_GLOW_LAYERS:
		var glow: StyleBoxFlat = _glow_layers[layer]
		var spread: float = float(layer + 1) * 9.0
		glow.border_color = Color(
			Palette.GOLD_LIGHT, pulse * (0.34 - float(layer) * 0.09) * _frame_alpha
		)
		draw_style_box(glow, base.grow(spread))
	_ring.border_color = Color(Palette.GOLD, (0.75 + 0.25 * pulse) * _frame_alpha)
	draw_style_box(_ring, base)


func deal(berth_slot: int, tag: String) -> void:
	slot = berth_slot
	_phase = float(berth_slot) * 0.41
	is_settled = false
	is_marked = false
	disabled = false
	_frame_alpha = 0.0
	self_modulate = Color.WHITE
	_art.show_placeholder = false
	_art.swap_to("")
	_art.self_modulate = Color.WHITE
	_art.scale = Vector2.ONE
	_flag.visible = false
	_flag.modulate = Color.WHITE
	_tag.text = tag
	_tag.add_theme_color_override("font_color", PILL_TEXT_COLOR)
	_pill.visible = true
	_pill.modulate = Color.WHITE
	_pill.size = Vector2.ZERO
	_seat_pill()
	queue_redraw()


func mark() -> void:
	is_marked = true
	disabled = true
	_frame_alpha = 1.0
	queue_redraw()


func depart() -> void:
	is_marked = false
	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_method(_set_frame_alpha, _frame_alpha, 0.0, DEPART_SECONDS)
	tween.tween_property(_pill, "modulate:a", 0.0, DEPART_SECONDS)
	tween.tween_property(_flag, "modulate:a", 0.0, DEPART_SECONDS)
	await tween.finished
	_pill.visible = false


func flag_as_peril() -> void:
	if _flag.visible:
		return
	_flag.visible = true
	CountUp.pop(self, _flag, 1.3, 0.3)
	var fade: Tween = create_tween()
	fade.tween_property(_pill, "modulate:a", 0.0, FLAG_SWAP_SECONDS)
	fade.tween_callback(_stow_pill)


func reveal(isle: Isle) -> void:
	is_settled = true
	is_marked = false
	disabled = true
	_frame_alpha = 0.0
	_art.pivot_offset = _art.size * 0.5
	_art.swap_to(isle.art_path())
	_flag.visible = isle.is_peril()
	_pill.visible = false
	queue_redraw()
	var end_scale: Vector2 = Vector2.ONE * PERIL_REVEAL_SCALE if isle.is_peril() else Vector2.ONE
	Feel.pop_in(self, _art, 0.4, end_scale)


func _stow_pill() -> void:
	_pill.visible = false


func _set_frame_alpha(value: float) -> void:
	_frame_alpha = value
	queue_redraw()


func _on_pressed() -> void:
	if is_settled or is_marked:
		return
	Shanty.play(Shanty.TAP)
	Feel.squash(self, _deckle, 0.1, 0.3)
	picked.emit(slot)
