extends Deck

var _bet: int = 0
var _peril: StringName = &""
var _peril_title: String = ""
var _xp: int = 0


func backdrop_art() -> String:
	return "res://art/bg/bg_lose.png"


func scrim_alpha() -> float:
	return 0.55


func furnish() -> void:
	_bet = int(manifest(&"bet", 0))
	_peril = StringName(manifest(&"peril", &""))
	_peril_title = String(manifest(&"peril_title", "Uncharted Waters"))
	_xp = int(manifest(&"xp", 0))

	shell.add_child(spring())

	var headline: Label = title("DANGER STRIKES!")
	headline.add_theme_color_override("font_color", Palette.PERIL_GLOW)
	shell.add_child(headline)

	shell.add_child(muted("The voyage ends here. The next one is one tap away."))
	shell.add_child(gap(8))

	var peril_art := ArtFrame.new()
	peril_art.art_path = "res://art/perils/peril_%s.png" % _peril
	peril_art.caption = _peril_title
	peril_art.custom_minimum_size = Vector2(0, 240)
	shell.add_child(peril_art)

	var name_label: Label = heading(_peril_title.to_upper())
	name_label.add_theme_color_override("font_color", Palette.PERIL_GLOW)
	shell.add_child(name_label)

	shell.add_child(_loss_card())
	shell.add_child(gap(10))

	shell.add_child(action("TRY AGAIN", Palette.GO_VARIANT, _on_retry))
	shell.add_child(action("BACK HOME", Palette.NAV_VARIANT, _on_home))

	shell.add_child(gap(6))
	add_disclaimer()

	_lurch()


func _loss_card() -> PanelContainer:
	var panel: PanelContainer = card()
	var inner: VBoxContainer = column(6)
	panel.add_child(inner)

	inner.add_child(muted("YOU LOST"))

	var amount_row: HBoxContainer = row(16)
	amount_row.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_child(amount_row)

	var coin := ArtFrame.new()
	coin.art_path = "res://art/ui/coin.png"
	coin.caption = ""
	coin.show_placeholder = false
	coin.custom_minimum_size = Vector2(64, 64)
	amount_row.add_child(coin)

	var amount := Label.new()
	amount.text = Purse.pretty(_bet)
	amount.theme_type_variation = Palette.GOLD_VARIANT
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	amount.add_theme_font_size_override("font_size", 76)
	amount.add_theme_color_override("font_color", Palette.PERIL_GLOW)
	amount_row.add_child(amount)

	inner.add_child(muted("XP gained: +%d" % _xp))
	return panel


func _lurch() -> void:
	Shanty.play(Shanty.PERIL_REVEAL)
	CountUp.shake(self, self, 30.0, 0.5)

	var flash := ColorRect.new()
	flash.color = Color(Palette.PERIL_GLOW, 0.42)
	flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)

	var tween: Tween = create_tween()
	tween.tween_property(flash, "color:a", 0.0, 0.55)
	tween.tween_callback(flash.queue_free)


func _on_retry() -> void:
	go(Helm.GAMEPLAY)


func _on_home() -> void:
	go(Helm.MENU)
