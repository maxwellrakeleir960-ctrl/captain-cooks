class_name TopBar
extends HBoxContainer

signal home_requested()
signal settings_requested()

@export var show_home: bool = true
@export var show_settings: bool = true
@export var show_top_up: bool = true

var purse: PurseBar = null


func _ready() -> void:
	add_theme_constant_override("separation", 16)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL

	if show_home:
		add_child(_glyph_button("res://art/ui/ic_home.png", "HOME", _on_home))
	else:
		add_child(_gap())

	var left_spring := Control.new()
	left_spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(left_spring)

	purse = PurseBar.new()
	purse.show_top_up = show_top_up
	add_child(purse)

	var right_spring := Control.new()
	right_spring.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(right_spring)

	if show_settings:
		add_child(_glyph_button("res://art/ui/ic_settings.png", "SETTINGS", _on_settings))
	else:
		add_child(_gap())


func _glyph_button(icon_path: String, fallback: String, handler: Callable) -> Button:
	var button := Button.new()
	button.theme_type_variation = Palette.GHOST_VARIANT
	button.custom_minimum_size = Vector2(112, 112)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(handler)

	var shell := PanelContainer.new()
	shell.theme_type_variation = Palette.WELL_VARIANT
	shell.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(shell)

	var icon := ArtFrame.new()
	icon.art_path = icon_path
	icon.caption = fallback
	shell.add_child(icon)
	return button


func _gap() -> Control:
	var gap := Control.new()
	gap.custom_minimum_size = Vector2(112, 112)
	return gap


func _on_home() -> void:
	Shanty.play(Shanty.TAP)
	home_requested.emit()


func _on_settings() -> void:
	Shanty.play(Shanty.TAP)
	settings_requested.emit()
