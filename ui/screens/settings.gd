extends Deck

const TERMS_URL: String = "https://captaincooksthegame.com/terms"
const PRIVACY_URL: String = "https://captaincooksthegame.com/privacy-policy"

const HOW_TO_PLAY: String = "Choose one of three islands. Two hide treasure, one hides danger. Every safe island raises your multiplier — collect at any time to bank your Gold Coins, or sail on for more. Reach the fifth island and the voyage collects automatically."

const DEV_TAPS_NEEDED: int = 5
const DEV_TAP_WINDOW_MS: int = 6000
const DEV_PASSPHRASE: String = "enable dev mode"

var _sound: CheckButton = null
var _music: CheckButton = null
var _haptics: CheckButton = null
var _reset_armed: bool = false
var _reset_button: Button = null
var _dev_taps: int = 0
var _dev_last_tap_ms: int = 0
var _dev_input_wrap: MarginContainer = null
var _dev_input: LineEdit = null


func furnish() -> void:
	var bar := TopBar.new()
	bar.home_requested.connect(_on_home)
	bar.show_settings = false
	bar.show_top_up = false
	shell.add_child(bar)

	shell.add_child(title("SETTINGS"))
	shell.add_child(gap(6))

	var audio_card: PanelContainer = card()
	shell.add_child(audio_card)
	var audio_inner: VBoxContainer = column(10)
	audio_card.add_child(audio_inner)

	_sound = _toggle("Sound effects", Ledger.sound_on)
	audio_inner.add_child(_sound)

	_music = _toggle("Music", Ledger.music_on)
	audio_inner.add_child(_music)

	_haptics = _toggle("Haptics", Ledger.haptics_on)
	audio_inner.add_child(_haptics)

	var help_card: PanelContainer = card()
	shell.add_child(help_card)
	var help_inner: VBoxContainer = column(6)
	help_card.add_child(help_inner)

	var how_to_play_tap := Button.new()
	how_to_play_tap.theme_type_variation = Palette.GHOST_VARIANT
	how_to_play_tap.text = "HOW TO PLAY"
	how_to_play_tap.focus_mode = Control.FOCUS_NONE
	how_to_play_tap.add_theme_font_override("font", load("res://art/fonts/LilitaOne-Regular.ttf") as Font)
	how_to_play_tap.add_theme_font_size_override("font_size", 46)
	how_to_play_tap.add_theme_color_override("font_color", Palette.GOLD)
	how_to_play_tap.add_theme_color_override("font_hover_color", Palette.GOLD)
	how_to_play_tap.add_theme_color_override("font_pressed_color", Palette.GOLD)
	how_to_play_tap.add_theme_color_override("font_outline_color", Palette.ABYSS)
	how_to_play_tap.add_theme_constant_override("outline_size", 6)
	how_to_play_tap.pressed.connect(_on_dev_dot_tapped)
	help_inner.add_child(how_to_play_tap)
	help_inner.add_child(body(HOW_TO_PLAY))

	_dev_input_wrap = gutter(0)
	_dev_input_wrap.visible = false
	help_inner.add_child(_dev_input_wrap)
	_dev_input = LineEdit.new()
	_dev_input.placeholder_text = "passphrase"
	_dev_input.secret = true
	_dev_input.custom_minimum_size = Vector2(0, 64)
	_dev_input.add_theme_stylebox_override("normal", _dev_input_style())
	_dev_input.add_theme_stylebox_override("focus", _dev_input_style())
	_dev_input.add_theme_color_override("font_color", Color.WHITE)
	_dev_input.add_theme_color_override("font_placeholder_color", Palette.MUTED)
	_dev_input.add_theme_font_size_override("font_size", 28)
	_dev_input.text_submitted.connect(_on_dev_passphrase_submitted)
	_dev_input_wrap.get_node("Stack").add_child(_dev_input)

	var links: HBoxContainer = row(14)
	shell.add_child(links)
	links.add_child(action("TERMS OF USE", Palette.NAV_VARIANT, _on_terms))
	links.add_child(action("PRIVACY POLICY", Palette.NAV_VARIANT, _on_privacy))

	shell.add_child(spring())

	_reset_button = action("RESET PROGRESS", Palette.PERIL_VARIANT, _on_reset)
	shell.add_child(_reset_button)

	shell.add_child(muted("Captain Cooks v%s" % _version()))
	shell.add_child(action("BACK HOME", Palette.NAV_VARIANT, _on_home))
	shell.add_child(gap(6))
	add_disclaimer()


func _toggle(label: String, on: bool) -> CheckButton:
	var check := CheckButton.new()
	check.text = label
	check.button_pressed = on
	check.focus_mode = Control.FOCUS_NONE
	check.custom_minimum_size = Vector2(0, 80)
	check.toggled.connect(_on_option_toggled)
	return check


func _on_option_toggled(_pressed: bool) -> void:
	Shanty.play(Shanty.TAP)
	Ledger.set_options(_sound.button_pressed, _music.button_pressed, _haptics.button_pressed)


func _on_terms() -> void:
	Shanty.play(Shanty.TAP)
	Porthole.show_page(TERMS_URL)


func _on_privacy() -> void:
	Shanty.play(Shanty.TAP)
	Porthole.show_page(PRIVACY_URL)


func _on_reset() -> void:
	Shanty.play(Shanty.TAP)
	if not _reset_armed:
		_reset_armed = true
		_reset_button.text = "TAP AGAIN TO ERASE EVERYTHING"
		return

	Ledger.reset()
	_reset_armed = false
	_reset_button.text = "PROGRESS RESET"
	_reset_button.disabled = true
	_sound.button_pressed = Ledger.sound_on
	_music.button_pressed = Ledger.music_on
	_haptics.button_pressed = Ledger.haptics_on


func _dev_input_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(Palette.ABYSS, 0.9)
	style.border_color = Color.WHITE
	style.set_border_width_all(3)
	style.set_corner_radius_all(18)
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	return style


func _on_dev_dot_tapped() -> void:
	var now: int = Time.get_ticks_msec()
	if now - _dev_last_tap_ms > DEV_TAP_WINDOW_MS:
		_dev_taps = 0
	_dev_last_tap_ms = now
	_dev_taps += 1
	if _dev_taps >= DEV_TAPS_NEEDED:
		_dev_taps = 0
		_dev_input_wrap.visible = true
		_dev_input.text = ""
		_dev_input.grab_focus()


func _on_dev_passphrase_submitted(entered: String) -> void:
	if entered.strip_edges().to_lower() == DEV_PASSPHRASE:
		Ledger.enable_dev_mode()
		Helm.announce("DEV MODE", "Purse, fleet and rank maxed.")
	_dev_input_wrap.visible = false
	_dev_input.text = ""


func _version() -> String:
	var stamped: String = String(
		ProjectSettings.get_setting("application/config/version", "")
	).strip_edges()
	return stamped if not stamped.is_empty() else "1.0"


func _on_home() -> void:
	go(Helm.MENU)
