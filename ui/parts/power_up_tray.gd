class_name PowerUpTray
extends HBoxContainer

signal power_up_used(key: StringName)

const REVEAL: StringName = &"reveal"
const SHIELD: StringName = &"shield"
const SKIP: StringName = &"skip"

const ORDER: Array[StringName] = [REVEAL, SHIELD, SKIP]

const TITLES: Dictionary = {
	REVEAL: "REVEAL",
	SHIELD: "SHIELD",
	SKIP: "SKIP",
}

const BADGE_SIZE: float = 54.0
const BADGE_INSET: float = 42.0

const ICONS: Dictionary = {
	REVEAL: "res://art/ui/pu_reveal.png",
	SHIELD: "res://art/ui/pu_shield.png",
	SKIP: "res://art/ui/pu_skip.png",
}

var _buttons: Dictionary = {}
var _badges: Dictionary = {}
var _locked: bool = false


func _ready() -> void:
	alignment = BoxContainer.ALIGNMENT_CENTER
	add_theme_constant_override("separation", 120)

	for key: StringName in ORDER:
		add_child(_build_slot(key))

	Crier.power_ups_changed.connect(_on_counts_changed)
	refresh()


func refresh() -> void:
	for key: StringName in ORDER:
		var held: int = Ledger.count_of(key)
		var badge: Label = _badges[key]
		badge.text = str(held)
		var button: Button = _buttons[key]
		button.disabled = _locked or held <= 0
		button.modulate = Color.WHITE if held > 0 else Color(0.55, 0.6, 0.68, 1.0)


func set_locked(locked: bool) -> void:
	_locked = locked
	refresh()


func _build_slot(key: StringName) -> Control:
	var column := VBoxContainer.new()
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.add_theme_constant_override("separation", 8)

	var button := Button.new()
	button.theme_type_variation = Palette.GHOST_VARIANT
	button.custom_minimum_size = Vector2(124, 124)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_on_slot_pressed.bind(key))
	_buttons[key] = button

	var icon := ArtFrame.new()
	icon.art_path = String(ICONS[key])
	icon.caption = ""
	icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(icon)

	var badge_shell := PanelContainer.new()
	badge_shell.add_theme_stylebox_override("panel", _badge_style())
	badge_shell.custom_minimum_size = Vector2(54, 54)
	badge_shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge_shell.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	badge_shell.offset_left = -BADGE_INSET
	badge_shell.offset_top = -BADGE_INSET
	badge_shell.offset_right = BADGE_SIZE - BADGE_INSET
	badge_shell.offset_bottom = BADGE_SIZE - BADGE_INSET
	button.add_child(badge_shell)

	var badge := Label.new()
	badge.theme_type_variation = Palette.GOLD_VARIANT
	badge.add_theme_font_size_override("font_size", 30)
	badge.add_theme_color_override("font_color", Color.WHITE)
	badge.add_theme_constant_override("outline_size", 4)
	badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.text = "0"
	badge_shell.add_child(badge)
	_badges[key] = badge

	var caption := Label.new()
	caption.theme_type_variation = Palette.HEADING_VARIANT
	caption.add_theme_font_size_override("font_size", 30)
	caption.add_theme_color_override("font_color", Color.WHITE)
	caption.add_theme_constant_override("outline_size", 6)
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.text = String(TITLES[key])

	column.add_child(button)
	column.add_child(caption)
	return column


func _badge_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Palette.NAV
	style.border_color = Palette.PARCHMENT
	style.set_border_width_all(4)
	style.set_corner_radius_all(27)
	style.content_margin_left = 6.0
	style.content_margin_right = 6.0
	return style


func _on_slot_pressed(key: StringName) -> void:
	if _locked or Ledger.count_of(key) <= 0:
		return
	Shanty.play(Shanty.TAP)
	power_up_used.emit(key)


func _on_counts_changed(_reveal: int, _shield: int, _skip: int) -> void:
	refresh()
