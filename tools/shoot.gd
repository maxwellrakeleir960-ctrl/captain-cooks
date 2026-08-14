extends Node

const CANVAS: Vector2i = Vector2i(1080, 1920)
const SETTLE_FRAMES: int = 30

const ORDER: Array[String] = [
	"boot",
	"age_gate",
	"main_menu",
	"gameplay",
	"win_screen",
	"lose_screen",
	"daily_chest",
	"daily_wheel",
	"leaderboard",
	"ships",
	"captains",
	"settings",
]

const CARGO: Dictionary = {
	"win_screen": {&"payout": 2000, &"multiplier": 2.0, &"xp": 35, &"stage": 3, &"auto": false},
	"lose_screen": {&"bet": 500, &"peril": &"kraken", &"peril_title": "Kraken", &"xp": 10},
}

var _stage: SubViewport = null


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
	_sweep()


func _sweep() -> void:
	_stage = SubViewport.new()
	_stage.size = CANVAS
	_stage.transparent_bg = false
	_stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_stage.handle_input_locally = false
	add_child(_stage)

	DirAccess.open("user://").make_dir_recursive("shots")

	for i in 8:
		await get_tree().process_frame

	for key: String in ORDER:
		var path: String = "res://ui/screens/%s.tscn" % key
		if not ResourceLoader.exists(path):
			print("shoot: missing %s" % path)
			continue

		Helm.cargo = CARGO.get(key, {})

		var packed: PackedScene = load(path) as PackedScene
		var screen: Node = packed.instantiate()
		_stage.add_child(screen)

		for i in SETTLE_FRAMES:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw

		var shot: Image = _stage.get_texture().get_image()
		var err: Error = shot.save_png("user://shots/%s.png" % key)
		if err != OK:
			print("shoot: FAILED %s (%d)" % [key, err])

		_stage.remove_child(screen)
		screen.queue_free()
		await get_tree().process_frame

	print("shoot: %d screens -> %s" % [ORDER.size(), ProjectSettings.globalize_path("user://shots")])
	_restore_log()
	get_tree().quit()
