class_name BetDial
extends PanelContainer

signal bet_changed(amount: int)

var amount: int = 500

var _rules: VoyageRules = null
var _value: Label = null
var _minus: Button = null
var _plus: Button = null
var _locked: bool = false


func _ready() -> void:
	theme_type_variation = Palette.ORNATE_VARIANT
	custom_minimum_size.y = 180

	var seat := MarginContainer.new()
	add_child(seat)

	var canvas := Control.new()
	seat.add_child(canvas)

	var caption := Label.new()
	caption.text = "BET"
	caption.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	caption.add_theme_font_override("font", load("res://art/fonts/LilitaOne-Regular.ttf") as Font)
	caption.add_theme_color_override("font_color", Color.WHITE)
	caption.add_theme_color_override("font_outline_color", Palette.ABYSS)
	caption.add_theme_constant_override("outline_size", 6)
	caption.add_theme_font_size_override("font_size", 26)
	caption.set_anchors_preset(Control.PRESET_TOP_WIDE)
	caption.offset_top = 8.0
	canvas.add_child(caption)

	var row_window := CenterContainer.new()
	row_window.set_anchors_preset(Control.PRESET_FULL_RECT)
	row_window.offset_bottom = 0.0
	canvas.add_child(row_window)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row_window.add_child(row)

	_minus = _step_button("−")
	_minus.pressed.connect(_on_minus)
	_minus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_minus)

	_value = Label.new()
	_value.theme_type_variation = Palette.GOLD_VARIANT
	_value.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_value.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_value.custom_minimum_size = Vector2(180, 0)
	row.add_child(_value)

	_plus = _step_button("+")
	_plus.pressed.connect(_on_plus)
	_plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(_plus)


func setup(rules: VoyageRules, start: int) -> void:
	_rules = rules
	amount = rules.clamp_bet(start, Ledger.coins)
	_render()


func set_locked(locked: bool) -> void:
	_locked = locked
	_render()


func _step_button(glyph: String) -> Button:
	var button := Button.new()
	button.text = glyph
	button.theme_type_variation = Palette.GHOST_VARIANT
	button.custom_minimum_size = Vector2(74, 74)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_constant_override("outline_size", 0)
	button.add_theme_font_size_override("font_size", 46)
	button.add_theme_stylebox_override("normal", _disc(Palette.DEEP_SEA, Palette.GOLD_MID))
	button.add_theme_stylebox_override("hover", _disc(Palette.DEEP_SEA, Palette.GOLD))
	button.add_theme_stylebox_override("pressed", _disc(Palette.ABYSS, Palette.GOLD_MID))
	button.add_theme_stylebox_override("disabled", _disc(Palette.ABYSS, Palette.LOCKED))
	return button


func _disc(body: Color, edge: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = body
	style.border_color = edge
	style.set_border_width_all(3)
	style.set_corner_radius_all(37)
	return style


func _on_minus() -> void:
	_nudge(-1)


func _on_plus() -> void:
	_nudge(1)


func _nudge(direction: int) -> void:
	if _locked or _rules == null:
		return
	var stepped: int = amount + direction * _rules.bet_step
	var clamped: int = _rules.clamp_bet(stepped, Ledger.coins)
	if clamped == amount:
		return
	amount = clamped
	Shanty.play(Shanty.TAP)
	_render()
	CountUp.pop(self, _value, 1.14, 0.18)
	bet_changed.emit(amount)


func _render() -> void:
	if _value == null:
		return
	_value.text = Purse.pretty(amount)
	if _rules == null:
		return

	var ceiling: int = _rules.clamp_bet(_rules.max_bet, Ledger.coins)
	_minus.disabled = _locked or amount <= _rules.min_bet
	_plus.disabled = _locked or amount >= ceiling
