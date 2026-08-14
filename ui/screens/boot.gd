extends Deck

const HOLD_SECONDS: float = 1.4

var _bar: ProgressBar = null


func backdrop_art() -> String:
	return "res://art/bg/bg_menu.png"


func music_bed() -> StringName:
	return &""


func scrim_alpha() -> float:
	return 0.55


func furnish() -> void:
	shell.add_child(spring())

	var logo := ArtFrame.new()
	logo.art_path = "res://art/brand/logo.png"
	logo.caption = "CAPTAIN COOKS"
	logo.custom_minimum_size = Vector2(0, 400)
	shell.add_child(logo)

	shell.add_child(gap(60))

	shell.add_child(spring())

	shell.add_child(muted("Weighing anchor…"))

	_bar = ProgressBar.new()
	_bar.custom_minimum_size = Vector2(0, 38)
	_bar.show_percentage = false
	_bar.value = 0.0
	shell.add_child(_bar)

	shell.add_child(gap(20))
	add_disclaimer()

	_weigh_anchor()


func _weigh_anchor() -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_bar, "value", 100.0, HOLD_SECONDS)
	tween.set_trans(Tween.TRANS_SINE)
	await tween.finished

	if Ledger.adult_confirmed:
		Helm.sail_to(Helm.MENU)
	else:
		Helm.sail_to(Helm.AGE_GATE)
