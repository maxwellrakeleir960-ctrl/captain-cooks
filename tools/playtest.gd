extends Node

const CANVAS: Vector2i = Vector2i(1080, 1920)

var _stage: SubViewport = null
var _screen: Node = null
var _shots: int = 0


var _log_snapshot: PackedByteArray = PackedByteArray()


func _preserve_log() -> void:
	if FileAccess.file_exists(Ledger.LOG_PATH):
		_log_snapshot = FileAccess.get_file_as_bytes(Ledger.LOG_PATH)


func _restore_log() -> void:
	if _log_snapshot.is_empty():
		return
	var file: FileAccess = FileAccess.open(Ledger.LOG_PATH, FileAccess.WRITE)
	file.store_buffer(_log_snapshot)
	file.close()


func _ready() -> void:
	_preserve_log()
	_run()


func _run() -> void:
	_stage = SubViewport.new()
	_stage.size = CANVAS
	_stage.transparent_bg = false
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_stage.handle_input_locally = false
	add_child(_stage)
	Helm._layer.reparent(_stage)

	DirAccess.open("user://").make_dir_recursive("play")

	Ledger.coins = 10000
	Ledger.power_ups = {&"reveal": 2, &"shield": 1, &"skip": 1}
	Ledger.ranking = RankBook.new(Ledger.ranks, 2, 0)

	var packed: PackedScene = load("res://ui/screens/gameplay.tscn") as PackedScene
	_screen = packed.instantiate()
	_stage.add_child(_screen)
	await _settle(30)
	await _shoot("01_idle")

	var toast_layer: CanvasLayer = Helm._layer
	print("unlocked realms at rank 2: %d" % _screen._unlocked_realms())
	_screen._award_xp(100000)
	print("unlocked realms after big xp: %d" % _screen._unlocked_realms())
	await _settle(18)
	await _shoot("01b_realm_toast")
	print("toast children mid-flight: %d" % toast_layer.get_child_count())
	await _settle(220)
	print("toast children after: %d" % toast_layer.get_child_count())

	Ledger.coins = 10000
	Ledger.ranking = RankBook.new(Ledger.ranks, 5, 0)

	var scape_check: VoyageScape = _screen._scape
	for realm_index in scape_check.realm_count():
		scape_check.set_realm(realm_index)
		scape_check.deal("1.2x")
		await _settle(20)
		await _shoot("00_realm_%d_%s" % [realm_index, scape_check.realm_title().to_snake_case()])
		print("realm %d (%s) frames non-null: %s" % [
			realm_index,
			scape_check.realm_title(),
			str(scape_check._canvas.frames.all(func(t): return t != null)),
		])
	scape_check.clear()

	print("purse before: %d" % Ledger.coins)
	_screen._voyages_started = 1
	_screen._on_start()
	print("realm: %s" % _screen._scape.realm_title())
	await _settle(24)
	await _shoot("02_dealt")
	print("stage=%d phase=%d spread=%d bet=%d" % [
		_screen._voyage.stage, _screen._voyage.phase, _screen._voyage.spread.size(), _screen._voyage.bet
	])

	_screen._on_power_up(&"reveal")
	await _settle(16)
	await _shoot("03_reveal_used")

	var safe_slot: int = _safe_slot()
	print("picking safe slot %d" % safe_slot)
	_screen._on_isle_picked(safe_slot)

	await _settle(130)
	await _shoot("04_sailing")
	await _settle(20)
	await _shoot("04b_sailing_later")

	await _settle(520)
	await _shoot("05_after_reveal")
	print("after pick: stage=%d multiplier=%.2f potential=%d can_bank=%s" % [
		_screen._voyage.stage,
		_screen._voyage.multiplier,
		_screen._voyage.potential_win(),
		str(_screen._voyage.can_bank()),
	])

	if _screen._voyage.can_bank():
		var payout: int = _screen._voyage.potential_win()
		print("collect would pay: %d" % payout)

	var scape: VoyageScape = _screen._scape
	print("scape size=%s" % scape.size)
	print("ship pos=%s scale=%s visible=%s under_way=%s" % [
		scape._ship.position, scape._ship.scale, scape._ship.visible, scape._ship.is_under_way()
	])
	print("canvas pos=%s scale=%s" % [scape._canvas.position, scape._canvas.scale])

	print("time_scale restored: %s" % str(is_equal_approx(Engine.time_scale, 1.0)))
	print("playtest: %d shots -> %s" % [_shots, ProjectSettings.globalize_path("user://play")])
	_restore_log()
	get_tree().quit()


func _safe_slot() -> int:
	for i in _screen._voyage.spread.size():
		if not _screen._voyage.spread[i].is_peril():
			return i
	return 0


func _settle(frames: int) -> void:
	for i in frames:
		await get_tree().process_frame


func _shoot(label: String) -> void:
	await RenderingServer.frame_post_draw
	var shot: Image = _stage.get_texture().get_image()
	shot.save_png("user://play/%s.png" % label)
	_shots += 1
