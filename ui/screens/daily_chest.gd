extends Deck

const CHEST_COUNT: int = 3
const PREAMBLE_INSET: int = 110

var _buttons: Array[Button] = []
var _frames: Array[ArtFrame] = []
var _tags: Array[Label] = []
var _prizes: Array[Reward] = []
var _status: Label = null
var _countdown: Label = null
var _opened: bool = false


func furnish() -> void:
	var bar := TopBar.new()
	bar.home_requested.connect(_on_home)
	bar.settings_requested.connect(_on_settings)
	bar.show_top_up = false
	shell.add_child(bar)

	shell.add_child(title("DAILY CHEST"))
	var preamble: MarginContainer = gutter(0)
	preamble.add_theme_constant_override("margin_left", PREAMBLE_INSET)
	preamble.add_theme_constant_override("margin_right", PREAMBLE_INSET)
	shell.add_child(preamble)
	preamble.get_node("Stack").add_child(
		muted("One free chest every day. Choose wisely — you will see what the others held.")
	)
	shell.add_child(spring())

	var rack: HBoxContainer = row(14)
	rack.alignment = BoxContainer.ALIGNMENT_CENTER
	shell.add_child(rack)

	for index in CHEST_COUNT:
		rack.add_child(_build_chest(index))

	shell.add_child(gap(10))

	_status = value("")
	shell.add_child(_status)

	_countdown = muted("")
	shell.add_child(_countdown)

	shell.add_child(spring())

	shell.add_child(action("BACK HOME", Palette.NAV_VARIANT, _on_home))
	shell.add_child(gap(6))
	add_disclaimer()

	if Ledger.can_claim_chest():
		_prizes = _roll_prizes()
		_status.text = "Pick a chest."
	else:
		_seal()

	_tick()
	var timer: Timer = Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(_tick)
	add_child(timer)
	timer.start()


func _build_chest(index: int) -> Control:
	var stack: VBoxContainer = column(6)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	var button := Button.new()
	button.theme_type_variation = Palette.GHOST_VARIANT
	button.custom_minimum_size = Vector2(0, 260)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(_on_chest_pressed.bind(index))

	var shell_panel := PanelContainer.new()
	shell_panel.theme_type_variation = Palette.CARD_VARIANT
	shell_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	shell_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(shell_panel)

	var frame := ArtFrame.new()
	frame.art_path = "res://art/ui/chest_closed.png"
	frame.caption = "chest"
	shell_panel.add_child(frame)

	var tag := Label.new()
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.theme_type_variation = Palette.MUTED_VARIANT
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag.visible = false
	tag.text = ""

	stack.add_child(button)
	stack.add_child(tag)

	_buttons.append(button)
	_frames.append(frame)
	_tags.append(tag)
	return stack


func _roll_prizes() -> Array[Reward]:
	var drawn: Array[Reward] = []
	for i in CHEST_COUNT:
		drawn.append(Ledger.chest_rewards.draw(Ledger.rng))
	return drawn


func _on_chest_pressed(index: int) -> void:
	if _opened or not Ledger.can_claim_chest():
		return
	if index >= _prizes.size() or _prizes[index] == null:
		return

	_opened = true
	Shanty.play(Shanty.CHEST_OPEN)

	var won: Reward = _prizes[index]
	Ledger.grant(won)
	Ledger.mark_chest_claimed()
	Crier.daily_chest_claimed.emit(won)

	for slot in _buttons.size():
		_buttons[slot].disabled = true
		var prize: Reward = _prizes[slot]
		if prize == null:
			continue
		_frames[slot].swap_to("res://art/ui/chest_open.png")
		_frames[slot].caption = prize.label
		_tags[slot].text = prize.describe()
		_tags[slot].visible = true
		if slot == index:
			_tags[slot].add_theme_color_override("font_color", Palette.GOLD)
			CountUp.pop(self, _buttons[slot], 1.12, 0.32)
		else:
			_buttons[slot].modulate = Color(0.55, 0.6, 0.68, 1.0)

	_status.text = "You opened %s" % won.describe()


func _seal() -> void:
	_opened = true
	for button in _buttons:
		button.disabled = true
		button.modulate = Color(0.55, 0.6, 0.68, 1.0)
	_status.text = "Today's chest is already open."


func _tick() -> void:
	if Ledger.can_claim_chest() and not _opened:
		_countdown.text = ""
		return
	_countdown.text = "Next chest in %s" % _clock(Ledger.seconds_until_reset())


func _clock(seconds: int) -> String:
	var hours: int = seconds / 3600
	var minutes: int = (seconds % 3600) / 60
	var rest: int = seconds % 60
	return "%02d:%02d:%02d" % [hours, minutes, rest]


func _on_home() -> void:
	go(Helm.MENU)


func _on_settings() -> void:
	go(Helm.SETTINGS)
