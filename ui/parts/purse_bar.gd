class_name PurseBar
extends PanelContainer

signal top_up_pressed()

@export var show_top_up: bool = true

var _label: Label = null
var _shown: int = 0


func _ready() -> void:
	theme_type_variation = Palette.WELL_VARIANT
	custom_minimum_size.y = 112

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(row)

	var coin := ArtFrame.new()
	coin.custom_minimum_size = Vector2(60, 60)
	coin.art_path = "res://art/ui/coin.png"
	coin.caption = ""
	coin.show_placeholder = false
	row.add_child(coin)

	_label = Label.new()
	_label.theme_type_variation = Palette.GOLD_VARIANT
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.custom_minimum_size = Vector2(200, 0)
	_label.add_theme_font_size_override("font_size", 56)
	row.add_child(_label)

	if show_top_up:
		var plus := Button.new()
		plus.theme_type_variation = Palette.GHOST_VARIANT
		plus.text = "+"
		plus.custom_minimum_size = Vector2(68, 68)
		plus.focus_mode = Control.FOCUS_NONE
		plus.add_theme_constant_override("outline_size", 0)
		plus.add_theme_font_size_override("font_size", 44)
		plus.add_theme_color_override("font_color", Color.WHITE)
		plus.add_theme_stylebox_override("normal", _plus_disc(Palette.GO, Palette.GO_DARK))
		plus.add_theme_stylebox_override("hover", _plus_disc(Palette.GO_LIGHT, Palette.GO_DARK))
		plus.add_theme_stylebox_override("pressed", _plus_disc(Palette.GO_DARK, Palette.GO))
		plus.pressed.connect(_on_top_up)
		row.add_child(plus)

	_shown = Ledger.coins
	_label.text = Purse.pretty(_shown)
	Crier.purse_changed.connect(_on_purse_changed)


func _plus_disc(body: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = body
	style.border_color = edge
	style.set_border_width_all(3)
	style.set_corner_radius_all(30)
	return style


func snap_to(amount: int) -> void:
	_shown = amount
	_label.text = Purse.pretty(amount)


func _on_purse_changed(coins: int) -> void:
	if coins == _shown:
		return
	var from: int = _shown
	_shown = coins
	CountUp.coins(self, _label, from, coins)
	CountUp.pop(self, _label, 1.12, 0.2)


func _on_top_up() -> void:
	Shanty.play(Shanty.TAP)
	top_up_pressed.emit()
	Helm.sail_to(Helm.CHEST)
