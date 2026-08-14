class_name StatTile
extends PanelContainer

var _caption: Label = null
var _value: Label = null


static func _display_font() -> Font:
	return load("res://art/fonts/LilitaOne-Regular.ttf") as Font


func _ready() -> void:
	theme_type_variation = Palette.ORNATE_VARIANT
	custom_minimum_size.y = 180

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 6)
	center.add_child(column)

	_caption = Label.new()
	_caption.add_theme_font_override("font", _display_font())
	_caption.add_theme_color_override("font_color", Color.WHITE)
	_caption.add_theme_color_override("font_outline_color", Palette.ABYSS)
	_caption.add_theme_constant_override("outline_size", 6)
	_caption.add_theme_font_size_override("font_size", 24)
	_caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_caption)

	_value = Label.new()
	_value.theme_type_variation = Palette.GOLD_VARIANT
	_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(_value)


func setup(caption: String, value: String) -> void:
	_caption.text = caption
	_value.text = value


func set_value(value: String) -> void:
	_value.text = value


func set_tint(tint: Color) -> void:
	_value.add_theme_color_override("font_color", tint)


func value_label() -> Label:
	return _value


func flash() -> void:
	CountUp.pop(self, _value, 1.2, 0.24)
