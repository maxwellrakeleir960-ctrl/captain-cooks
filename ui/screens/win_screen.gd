extends Deck

var _payout: int = 0
var _multiplier: float = 1.0
var _xp: int = 0
var _stage: int = 0
var _auto: bool = false
var _claimed: bool = false

var _coins_label: Label = null


func backdrop_art() -> String:
	return "res://art/bg/bg_win.png"


func scrim_alpha() -> float:
	return 0.5


func furnish() -> void:
	_payout = int(manifest(&"payout", 0))
	_multiplier = float(manifest(&"multiplier", 1.0))
	_xp = int(manifest(&"xp", 0))
	_stage = int(manifest(&"stage", 0))
	_auto = bool(manifest(&"auto", false))

	shell.add_child(spring())
	shell.add_child(title("TREASURE FOUND!"))

	if _auto:
		shell.add_child(muted("You sailed the whole voyage — the hoard is yours."))
	else:
		shell.add_child(muted("Banked before the danger found you."))

	shell.add_child(gap(6))
	shell.add_child(_big_multiplier())

	var chest := ArtFrame.new()
	chest.art_path = "res://art/ui/chest_open.png"
	chest.caption = "treasure"
	chest.custom_minimum_size = Vector2(0, 300)
	chest.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(chest)

	shell.add_child(_prize_card())
	shell.add_child(gap(10))

	shell.add_child(action("COLLECT", Palette.GO_VARIANT, _on_collect))

	var lower: HBoxContainer = row(14)
	shell.add_child(lower)
	lower.add_child(action("PLAY AGAIN", Palette.NAV_VARIANT, _on_play_again))
	lower.add_child(action("BACK HOME", Palette.NAV_VARIANT, _on_home))

	shell.add_child(gap(6))
	add_disclaimer()

	_celebrate()


func _big_multiplier() -> Label:
	var label: Label = title(Purse.pretty_multiplier(_multiplier))
	label.add_theme_font_size_override("font_size", 128)
	return label


func _prize_card() -> PanelContainer:
	var panel: PanelContainer = card()
	var inner: VBoxContainer = column(6)
	panel.add_child(inner)

	inner.add_child(muted("YOU WON"))

	var amount_row: HBoxContainer = row(16)
	amount_row.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_child(amount_row)

	var coin := ArtFrame.new()
	coin.art_path = "res://art/ui/coin.png"
	coin.caption = ""
	coin.show_placeholder = false
	coin.custom_minimum_size = Vector2(72, 72)
	amount_row.add_child(coin)

	_coins_label = Label.new()
	_coins_label.text = "0"
	_coins_label.theme_type_variation = Palette.GOLD_VARIANT
	_coins_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_coins_label.add_theme_font_size_override("font_size", 84)
	amount_row.add_child(_coins_label)

	var details: HBoxContainer = row(20)
	details.alignment = BoxContainer.ALIGNMENT_CENTER
	inner.add_child(details)
	var cleared: Label = muted("Islands cleared: %d" % _stage)
	cleared.autowrap_mode = TextServer.AUTOWRAP_OFF
	cleared.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	details.add_child(cleared)
	var gained: Label = muted("XP gained: +%d" % _xp)
	gained.autowrap_mode = TextServer.AUTOWRAP_OFF
	gained.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	details.add_child(gained)

	return panel


func _celebrate() -> void:
	CountUp.coins(self, _coins_label, 0, _payout, 0.9)

	var confetti := CPUParticles2D.new()
	confetti.amount = 90
	confetti.lifetime = 2.6
	confetti.one_shot = true
	confetti.explosiveness = 0.55
	confetti.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	confetti.emission_rect_extents = Vector2(540, 8)
	confetti.direction = Vector2(0, 1)
	confetti.spread = 40.0
	confetti.gravity = Vector2(0, 340)
	confetti.initial_velocity_min = 180.0
	confetti.initial_velocity_max = 420.0
	confetti.angular_velocity_min = -320.0
	confetti.angular_velocity_max = 320.0
	confetti.scale_amount_min = 6.0
	confetti.scale_amount_max = 12.0
	confetti.color = Palette.GOLD

	var ramp := Gradient.new()
	ramp.set_color(0, Palette.GOLD)
	ramp.set_color(1, Palette.SEA_TEAL)
	ramp.add_point(0.5, Palette.PERIL)
	confetti.color_ramp = ramp

	confetti.position = Vector2(get_viewport_rect().size.x * 0.5, -20.0)
	add_child(confetti)
	confetti.emitting = true


func _claim() -> void:
	if _claimed:
		return
	_claimed = true
	if _payout > 0:
		Ledger.earn(_payout)


func _exit_tree() -> void:
	_claim()


func _on_collect() -> void:
	_claim()
	go(Helm.MENU)


func _on_play_again() -> void:
	_claim()
	go(Helm.GAMEPLAY)


func _on_home() -> void:
	_claim()
	go(Helm.MENU)
