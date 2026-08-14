class_name Disclaimer
extends Label

const TEXT: String = "Gold Coins are for entertainment only. No real money or real-world prizes."


func _ready() -> void:
	text = TEXT
	theme_type_variation = Palette.DISCLAIMER_VARIANT
	add_theme_stylebox_override("normal", _backing())
	horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size_flags_horizontal = Control.SIZE_EXPAND_FILL


func _backing() -> StyleBoxFlat:
	var plate := StyleBoxFlat.new()
	plate.bg_color = Color(Palette.ABYSS, 0.7)
	plate.set_corner_radius_all(14)
	plate.content_margin_left = 18.0
	plate.content_margin_right = 18.0
	plate.content_margin_top = 6.0
	plate.content_margin_bottom = 8.0
	return plate
