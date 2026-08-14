extends SceneTree

const THEME_PATH: String = "res://ui/captain_cooks_theme.tres"

const FONT_DISPLAY_PATH: String = "res://art/fonts/LilitaOne-Regular.ttf"
const FONT_BODY_PATH: String = "res://art/fonts/Nunito-Variable.ttf"
const PANEL_ORNATE_PATH: String = "res://art/ui/panel_ornate.png"
const TOGGLE_ON_PATH: String = "res://art/ui/toggle_on.png"
const TOGGLE_OFF_PATH: String = "res://art/ui/toggle_off.png"

const FONT_BODY: int = 34
const FONT_HEADING: int = 46
const FONT_TITLE: int = 72
const FONT_VALUE: int = 52
const FONT_SMALL: int = 33
const FONT_BUTTON: int = 40


var _display: Font = null
var _body: Font = null


func _initialize() -> void:
	_load_fonts()
	var theme := Theme.new()
	theme.default_font_size = FONT_BODY
	if _display != null:
		theme.default_font = _display

	_forge_labels(theme)
	_forge_buttons(theme)
	_forge_panels(theme)
	_forge_misc(theme)

	var err: Error = ResourceSaver.save(theme, THEME_PATH)
	if err != OK:
		push_error("forge_theme: could not write %s (%d)." % [THEME_PATH, err])
	else:
		print("forge_theme: wrote %s" % THEME_PATH)
	quit()


func _load_fonts() -> void:
	if ResourceLoader.exists(FONT_DISPLAY_PATH):
		_display = load(FONT_DISPLAY_PATH) as Font
	if ResourceLoader.exists(FONT_BODY_PATH):
		var base: Font = load(FONT_BODY_PATH) as Font
		var heavy := FontVariation.new()
		heavy.base_font = base
		heavy.variation_opentype = {"wght": 800}
		_body = heavy


func _forge_labels(theme: Theme) -> void:
	theme.set_color("font_color", "Label", Color.WHITE)
	if _display != null:
		theme.set_font("font", "Label", _display)
	theme.set_font_size("font_size", "Label", FONT_BODY)
	theme.set_color("font_outline_color", "Label", Palette.ABYSS)
	theme.set_constant("outline_size", "Label", 5)

	_label_variant(theme, Palette.TITLE_VARIANT, Palette.GOLD, FONT_TITLE, 10, true)
	_label_variant(theme, Palette.HEADING_VARIANT, Palette.GOLD, FONT_HEADING, 6, true)
	_label_variant(theme, Palette.VALUE_VARIANT, Palette.PARCHMENT, FONT_VALUE, 5, true)
	_label_variant(theme, Palette.GOLD_VARIANT, Palette.GOLD, FONT_VALUE, 5, true)
	_label_variant(theme, Palette.MUTED_VARIANT, Color.WHITE, FONT_SMALL, 6, true)
	_label_variant(theme, Palette.DISCLAIMER_VARIANT, Color.WHITE, 28, 6, true)


func _label_variant(
	theme: Theme, variant: StringName, tint: Color, size: int, outline: int,
	display: bool = false
) -> void:
	theme.add_type(variant)
	theme.set_type_variation(variant, "Label")
	theme.set_color("font_color", variant, tint)
	theme.set_font_size("font_size", variant, size)
	theme.set_color("font_outline_color", variant, Palette.ABYSS)
	theme.set_constant("outline_size", variant, outline)
	if display and _display != null:
		theme.set_font("font", variant, _display)


func _forge_buttons(theme: Theme) -> void:
	_texture_variant(theme, Palette.GO_VARIANT, "green")
	_texture_variant(theme, Palette.TIDE_VARIANT, "tide")
	_texture_variant(theme, Palette.NAV_VARIANT, "navy")
	_texture_variant(theme, Palette.RARE_VARIANT, "purple")
	_texture_variant(theme, Palette.WOOD_VARIANT, "wood")
	_texture_variant(theme, Palette.PERIL_VARIANT, "red")

	theme.add_type(Palette.GHOST_VARIANT)
	theme.set_type_variation(Palette.GHOST_VARIANT, "Button")
	var ghost := StyleBoxEmpty.new()
	theme.set_stylebox("normal", Palette.GHOST_VARIANT, ghost)
	theme.set_stylebox("hover", Palette.GHOST_VARIANT, ghost)
	theme.set_stylebox("pressed", Palette.GHOST_VARIANT, ghost)
	theme.set_stylebox("disabled", Palette.GHOST_VARIANT, ghost)
	theme.set_stylebox("focus", Palette.GHOST_VARIANT, ghost)
	theme.set_color("font_color", Palette.GHOST_VARIANT, Palette.PARCHMENT)
	theme.set_font_size("font_size", Palette.GHOST_VARIANT, FONT_BODY)

	theme.set_stylebox("normal", "Button", _glossy("navy", false))
	theme.set_stylebox("hover", "Button", _glossy("navy", false))
	theme.set_stylebox("pressed", "Button", _glossy("navy", true))
	theme.set_stylebox("disabled", "Button", _glossy_disabled("navy"))
	theme.set_stylebox("focus", "Button", StyleBoxEmpty.new())
	theme.set_color("font_color", "Button", Palette.PARCHMENT)
	theme.set_color("font_pressed_color", "Button", Palette.PARCHMENT)
	theme.set_color("font_hover_color", "Button", Palette.GOLD_LIGHT)
	theme.set_color("font_disabled_color", "Button", Palette.MUTED)
	theme.set_font_size("font_size", "Button", FONT_BUTTON)
	if _display != null:
		theme.set_font("font", "Button", _display)


func _texture_variant(theme: Theme, variant: StringName, base: String) -> void:
	theme.add_type(variant)
	theme.set_type_variation(variant, "Button")
	theme.set_stylebox("normal", variant, _glossy(base, false))
	theme.set_stylebox("hover", variant, _glossy(base, false))
	theme.set_stylebox("pressed", variant, _glossy(base, true))
	theme.set_stylebox("disabled", variant, _glossy_disabled(base))
	theme.set_stylebox("focus", variant, StyleBoxEmpty.new())
	theme.set_color("font_color", variant, Color.WHITE)
	theme.set_color("font_pressed_color", variant, Color.WHITE)
	theme.set_color("font_hover_color", variant, Color.WHITE)
	theme.set_color("font_disabled_color", variant, Palette.PARCHMENT.darkened(0.18))
	theme.set_color("font_outline_color", variant, Palette.ABYSS)
	theme.set_constant("outline_size", variant, 6)
	theme.set_font_size("font_size", variant, FONT_BUTTON)
	if _display != null:
		theme.set_font("font", variant, _display)


func _glossy(base: String, pressed: bool) -> StyleBoxTexture:
	var suffix: String = "_pressed" if pressed else ""
	var plate: String = "res://art/ui/plate_%s%s.png" % [base, suffix]
	var baked: String = "res://art/ui/btn_%s%s.png" % [base, suffix]
	var box := StyleBoxTexture.new()
	if ResourceLoader.exists(plate):
		box.texture = load(plate) as Texture2D
		box.set_texture_margin_all(52.0)
	else:
		box.texture = load(baked) as Texture2D
		box.set_texture_margin_all(44.0)
	box.content_margin_left = 30.0
	box.content_margin_right = 30.0
	box.content_margin_top = 22.0
	box.content_margin_bottom = 22.0
	return box


func _glossy_disabled(base: String) -> StyleBoxTexture:
	var box: StyleBoxTexture = _glossy(base, true)
	box.modulate_color = Color(0.52, 0.56, 0.64, 0.9)
	return box




func _forge_panels(theme: Theme) -> void:
	theme.set_stylebox(
		"panel", "Panel", _panel(Palette.DEEP_SEA, Palette.GOLD_SHADOW, 26, 4, 0.8)
	)

	theme.add_type(Palette.WELL_VARIANT)
	theme.set_type_variation(Palette.WELL_VARIANT, "Panel")
	theme.set_stylebox(
		"panel", Palette.WELL_VARIANT,
		_panel(Palette.ABYSS.lightened(0.05), Palette.GOLD_MID, 22, 3, 0.9)
	)

	theme.add_type(Palette.CARD_VARIANT)
	theme.set_type_variation(Palette.CARD_VARIANT, "Panel")
	theme.set_stylebox(
		"panel", Palette.CARD_VARIANT, _panel(Palette.DEEP_SEA, Palette.GOLD_MID, 24, 4, 0.8)
	)

	theme.add_type(Palette.FRAME_VARIANT)
	theme.set_type_variation(Palette.FRAME_VARIANT, "Panel")
	theme.set_stylebox(
		"panel", Palette.FRAME_VARIANT, _panel(Palette.HULL, Palette.GOLD, 18, 5)
	)

	theme.add_type(Palette.ORNATE_VARIANT)
	theme.set_type_variation(Palette.ORNATE_VARIANT, "Panel")
	theme.set_stylebox("panel", Palette.ORNATE_VARIANT, _ornate_panel())


func _ornate_panel() -> StyleBox:
	if not ResourceLoader.exists(PANEL_ORNATE_PATH):
		return _panel(Palette.DEEP_SEA, Palette.GOLD_MID, 24, 4)
	var box := StyleBoxTexture.new()
	box.texture = load(PANEL_ORNATE_PATH) as Texture2D
	box.set_texture_margin_all(56.0)
	box.content_margin_left = 30.0
	box.content_margin_right = 30.0
	box.content_margin_top = 16.0
	box.content_margin_bottom = 22.0
	return box


func _panel(
	body: Color, edge: Color, radius: int, border: int, alpha: float = 1.0
) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = Color(body, alpha)
	box.set_corner_radius_all(radius)
	box.set_border_width_all(border)
	box.border_color = edge
	box.content_margin_left = 24.0
	box.content_margin_right = 24.0
	box.content_margin_top = 18.0
	box.content_margin_bottom = 18.0
	return box


func _forge_misc(theme: Theme) -> void:
	var track := StyleBoxFlat.new()
	track.bg_color = Palette.ABYSS
	track.set_corner_radius_all(8)
	track.set_border_width_all(4)
	track.border_color = Color.BLACK

	var fill := StyleBoxFlat.new()
	fill.bg_color = Palette.GOLD
	fill.set_corner_radius_all(8)
	fill.set_border_width_all(4)
	fill.border_color = Color.BLACK

	theme.set_stylebox("background", "ProgressBar", track)
	theme.set_stylebox("fill", "ProgressBar", fill)
	theme.set_color("font_color", "ProgressBar", Palette.ABYSS)
	theme.set_font_size("font_size", "ProgressBar", FONT_SMALL)

	var check_empty := StyleBoxEmpty.new()
	theme.set_stylebox("normal", "CheckButton", check_empty)
	theme.set_stylebox("hover", "CheckButton", check_empty)
	theme.set_stylebox("pressed", "CheckButton", check_empty)
	theme.set_stylebox("hover_pressed", "CheckButton", check_empty)
	theme.set_stylebox("disabled", "CheckButton", check_empty)
	theme.set_stylebox("focus", "CheckButton", check_empty)
	theme.set_color("font_color", "CheckButton", Color.WHITE)
	theme.set_color("font_hover_color", "CheckButton", Color.WHITE)
	theme.set_color("font_pressed_color", "CheckButton", Color.WHITE)
	theme.set_color("font_outline_color", "CheckButton", Palette.ABYSS)
	theme.set_constant("outline_size", "CheckButton", 6)
	theme.set_font_size("font_size", "CheckButton", FONT_BODY)
	if _display != null:
		theme.set_font("font", "CheckButton", _display)
	if ResourceLoader.exists(TOGGLE_ON_PATH) and ResourceLoader.exists(TOGGLE_OFF_PATH):
		theme.set_icon("checked", "CheckButton", load(TOGGLE_ON_PATH) as Texture2D)
		theme.set_icon("unchecked", "CheckButton", load(TOGGLE_OFF_PATH) as Texture2D)
		theme.set_constant("h_separation", "CheckButton", 16)
