extends Deck

var _wheel: SpinWheel = null
var _spin: Button = null
var _status: Label = null
var _countdown: Label = null


func furnish() -> void:
	var bar := TopBar.new()
	bar.home_requested.connect(_on_home)
	bar.settings_requested.connect(_on_settings)
	bar.show_top_up = false
	shell.add_child(bar)

	shell.add_child(title("DAILY WHEEL"))
	shell.add_child(muted("One free spin every day."))
	shell.add_child(gap(16))

	var stage := Control.new()
	stage.custom_minimum_size = Vector2(0, 900)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(stage)

	_wheel = SpinWheel.new()
	_wheel.set_anchors_preset(Control.PRESET_CENTER)
	_wheel.custom_minimum_size = Vector2(700, 700)
	_wheel.size = Vector2(700, 700)
	_wheel.landed.connect(_on_landed)
	stage.add_child(_wheel)

	var pointer := ArtFrame.new()
	pointer.art_path = "res://art/ui/wheel_pointer.png"
	pointer.caption = ""
	pointer.size = Vector2(90, 110)
	stage.add_child(pointer)

	stage.resized.connect(_layout_stage.bind(stage, pointer))
	_layout_stage(stage, pointer)

	shell.add_child(spring())

	_status = value("")
	shell.add_child(_status)

	_countdown = muted("")
	shell.add_child(_countdown)

	_spin = action("SPIN", Palette.GO_VARIANT, _on_spin)
	shell.add_child(_spin)
	shell.add_child(action("BACK HOME", Palette.NAV_VARIANT, _on_home))
	shell.add_child(gap(6))
	add_disclaimer()

	_wheel.load_segments(Ledger.wheel_rewards.rewards)
	_refresh()

	var timer := Timer.new()
	timer.wait_time = 1.0
	timer.timeout.connect(_tick)
	add_child(timer)
	timer.start()
	_tick()


func _layout_stage(stage: Control, pointer: ArtFrame) -> void:
	var span: float = minf(stage.size.x, stage.size.y)
	if span <= 0.0:
		return
	var diameter: float = clampf(span, 320.0, 1000.0)
	_wheel.size = Vector2(diameter, diameter)
	_wheel.position = Vector2((stage.size.x - _wheel.size.x) * 0.5, 0.0)
	_wheel.pivot_offset = _wheel.size * 0.5

	pointer.size = Vector2(90, 110)
	pointer.position = Vector2(
		stage.size.x * 0.5 - 45.0, _wheel.position.y - 30.0
	)


func _refresh() -> void:
	var ready_to_spin: bool = Ledger.can_spin_wheel()
	_spin.disabled = not ready_to_spin
	if ready_to_spin:
		_status.text = "Your free spin is ready."
	else:
		_status.text = "You have already spun today."


func _on_spin() -> void:
	if _wheel.is_spinning or not Ledger.can_spin_wheel():
		return

	var rewards: Array[Reward] = Ledger.wheel_rewards.rewards
	if rewards.is_empty():
		return

	var winner: Reward = Ledger.wheel_rewards.draw(Ledger.rng)
	var index: int = maxi(rewards.find(winner), 0)

	_spin.disabled = true
	_status.text = "Spinning…"
	Shanty.play(Shanty.WHEEL_TICK)
	Ledger.mark_wheel_spun()

	_wheel.spin_to(index)


func _on_landed(index: int) -> void:
	var won: Reward = Ledger.wheel_rewards.at(index)
	if won == null:
		return

	Ledger.grant(won)
	Crier.daily_wheel_spun.emit(won)
	Shanty.play(Shanty.COLLECT)

	_status.text = "You won %s" % won.describe()
	CountUp.pop(self, _status, 1.2, 0.3)
	_refresh()


func _tick() -> void:
	if Ledger.can_spin_wheel():
		_countdown.text = ""
		return
	_countdown.text = "Next spin in %s" % _clock(Ledger.seconds_until_reset())


func _clock(seconds: int) -> String:
	var hours: int = seconds / 3600
	var minutes: int = (seconds % 3600) / 60
	var rest: int = seconds % 60
	return "%02d:%02d:%02d" % [hours, minutes, rest]


func _on_home() -> void:
	go(Helm.MENU)


func _on_settings() -> void:
	go(Helm.SETTINGS)
