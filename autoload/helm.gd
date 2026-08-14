extends Node

const FADE_SECONDS: float = 0.22
const VEIL_COLOR: Color = Color(0.039, 0.082, 0.149, 1.0)

const BOOT: StringName = &"boot"
const AGE_GATE: StringName = &"age_gate"
const MENU: StringName = &"menu"
const GAMEPLAY: StringName = &"gameplay"
const WIN: StringName = &"win"
const LOSE: StringName = &"lose"
const CHEST: StringName = &"chest"
const WHEEL: StringName = &"wheel"
const LEADERBOARD: StringName = &"leaderboard"
const SHIPS: StringName = &"ships"
const CAPTAINS: StringName = &"captains"
const SETTINGS: StringName = &"settings"

const SCREENS: Dictionary = {
	BOOT: "res://ui/screens/boot.tscn",
	AGE_GATE: "res://ui/screens/age_gate.tscn",
	MENU: "res://ui/screens/main_menu.tscn",
	GAMEPLAY: "res://ui/screens/gameplay.tscn",
	WIN: "res://ui/screens/win_screen.tscn",
	LOSE: "res://ui/screens/lose_screen.tscn",
	CHEST: "res://ui/screens/daily_chest.tscn",
	WHEEL: "res://ui/screens/daily_wheel.tscn",
	LEADERBOARD: "res://ui/screens/leaderboard.tscn",
	SHIPS: "res://ui/screens/ships.tscn",
	CAPTAINS: "res://ui/screens/captains.tscn",
	SETTINGS: "res://ui/screens/settings.tscn",
}

const ANNOUNCE_BAND_TOP: float = 560.0
const ANNOUNCE_BAND_HEIGHT: float = 190.0
const ANNOUNCE_IN_SECONDS: float = 0.4
const ANNOUNCE_HOLD_SECONDS: float = 1.7
const ANNOUNCE_OUT_SECONDS: float = 0.5

var cargo: Dictionary = {}

var _layer: CanvasLayer = null
var _veil: ColorRect = null
var _in_transit: bool = false
var _announce_queue: Array[Array] = []
var _announcing: bool = false


func _ready() -> void:
	_layer = CanvasLayer.new()
	_layer.layer = 128
	add_child(_layer)

	_veil = ColorRect.new()
	_veil.color = VEIL_COLOR
	_veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.modulate.a = 0.0
	_veil.visible = false
	_layer.add_child(_veil)


func sail_to(key: StringName, payload: Dictionary = {}) -> void:
	if _in_transit:
		return

	var path: String = path_for(key)
	if path.is_empty():
		push_error("Helm: no screen registered under '%s'." % key)
		return

	cargo = payload
	_in_transit = true

	await _fade_to(1.0)
	var err: Error = get_tree().change_scene_to_file(path)
	if err != OK:
		push_error("Helm: could not sail to %s (%d)." % [path, err])
	await get_tree().process_frame
	await _fade_to(0.0)
	_in_transit = false


func path_for(key: StringName) -> String:
	return String(SCREENS.get(key, ""))


func manifest(key: StringName, fallback: Variant = null) -> Variant:
	return cargo.get(key, fallback)


func clear_cargo() -> void:
	cargo = {}


func announce(headline: String, detail: String) -> void:
	_announce_queue.append([headline, detail])
	if not _announcing:
		_drain_announcements()


func _drain_announcements() -> void:
	_announcing = true
	while not _announce_queue.is_empty():
		var next: Array = _announce_queue.pop_front()
		await _show_announcement(String(next[0]), String(next[1]))
	_announcing = false


func _show_announcement(headline: String, detail: String) -> void:
	if _layer == null:
		return

	var wrap := CenterContainer.new()
	wrap.set_anchors_preset(Control.PRESET_TOP_WIDE)
	wrap.offset_top = ANNOUNCE_BAND_TOP
	wrap.offset_bottom = ANNOUNCE_BAND_TOP + ANNOUNCE_BAND_HEIGHT
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_layer.add_child(wrap)

	var card := PanelContainer.new()
	card.theme_type_variation = Palette.CARD_VARIANT
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(card)

	var stack := VBoxContainer.new()
	stack.add_theme_constant_override("separation", 4)
	stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(stack)

	var head := Label.new()
	head.text = headline
	head.theme_type_variation = Palette.HEADING_VARIANT
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(head)

	var sub := Label.new()
	sub.text = detail
	sub.theme_type_variation = Palette.GOLD_VARIANT
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stack.add_child(sub)

	card.modulate.a = 0.0
	await get_tree().process_frame
	card.pivot_offset = card.size * 0.5
	card.scale = Vector2(0.7, 0.7)

	var tween: Tween = create_tween()
	tween.set_parallel(true)
	tween.tween_property(card, "scale", Vector2.ONE, ANNOUNCE_IN_SECONDS).set_trans(
		Tween.TRANS_BACK
	).set_ease(Tween.EASE_OUT)
	tween.tween_property(card, "modulate:a", 1.0, ANNOUNCE_IN_SECONDS * 0.7)
	tween.set_parallel(false)
	tween.tween_interval(ANNOUNCE_HOLD_SECONDS)
	tween.tween_property(card, "modulate:a", 0.0, ANNOUNCE_OUT_SECONDS)
	tween.tween_callback(wrap.queue_free)
	await tween.finished


func _fade_to(target: float) -> void:
	_veil.visible = true
	var tween: Tween = create_tween()
	tween.tween_property(_veil, "modulate:a", target, FADE_SECONDS)
	await tween.finished
	_veil.visible = target > 0.0
