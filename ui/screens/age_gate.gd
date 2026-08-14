extends Deck

const TERMS_URL: String = "https://captaincooksthegame.com/terms"
const PRIVACY_URL: String = "https://captaincooksthegame.com/privacy-policy"

const PREAMBLE: String = "Captain Cooks is a social game with simulated gambling. It is played with virtual Gold Coins that have no value and cannot be exchanged for anything."


func scrim_alpha() -> float:
	return 0.72


func music_bed() -> StringName:
	return &""


func furnish() -> void:
	shell.add_child(spring())

	var panel: PanelContainer = card()
	shell.add_child(panel)

	var inner: VBoxContainer = column(18)
	panel.add_child(inner)

	inner.add_child(heading("BEFORE YOU SAIL"))
	inner.add_child(gap(4))
	inner.add_child(body(PREAMBLE))
	inner.add_child(gap(4))
	inner.add_child(value("You must be 18 or older to play."))
	inner.add_child(gap(14))

	inner.add_child(action("I AM 18 OR OLDER", Palette.GO_VARIANT, _on_confirmed))
	inner.add_child(action("I AM UNDER 18", Palette.PERIL_VARIANT, _on_declined))

	inner.add_child(gap(10))

	var links: HBoxContainer = row(24)
	links.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_child(links)
	links.add_child(_link("Terms of Use", TERMS_URL))
	links.add_child(_link("Privacy Policy", PRIVACY_URL))

	shell.add_child(spring())
	add_disclaimer()


func _link(text: String, url: String) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = Palette.GHOST_VARIANT
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_color_override("font_color", Palette.SEA_TEAL)
	button.pressed.connect(_on_link.bind(url))
	return button


func _on_link(url: String) -> void:
	Shanty.play(Shanty.TAP)
	Porthole.show_page(url)


func _on_confirmed() -> void:
	Ledger.confirm_adult()
	go(Helm.MENU)


func _on_declined() -> void:
	Shanty.play(Shanty.TAP)
	get_tree().quit()
