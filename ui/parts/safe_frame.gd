@tool
class_name SafeFrame
extends MarginContainer

@export var pad_left: int = 28
@export var pad_right: int = 28
@export var pad_top: int = 18
@export var pad_bottom: int = 18


func _ready() -> void:
	_apply()
	var viewport: Viewport = get_viewport()
	if viewport != null and not viewport.size_changed.is_connected(_apply):
		viewport.size_changed.connect(_apply)


func _apply() -> void:
	var inset: Vector4 = _display_inset()
	add_theme_constant_override("margin_left", pad_left + int(inset.x))
	add_theme_constant_override("margin_top", pad_top + int(inset.y))
	add_theme_constant_override("margin_right", pad_right + int(inset.z))
	add_theme_constant_override("margin_bottom", pad_bottom + int(inset.w))


func _display_inset() -> Vector4:
	if Engine.is_editor_hint() or not OS.has_feature("mobile"):
		return Vector4.ZERO

	var window: Vector2i = DisplayServer.window_get_size()
	if window.x <= 0 or window.y <= 0:
		return Vector4.ZERO

	var safe: Rect2i = DisplayServer.get_display_safe_area()
	if safe.size.x <= 0 or safe.size.y <= 0:
		return Vector4.ZERO
	if safe.size.x > window.x or safe.size.y > window.y:
		return Vector4.ZERO

	var canvas: Vector2 = get_viewport_rect().size
	var scale_x: float = canvas.x / float(window.x)
	var scale_y: float = canvas.y / float(window.y)

	var lid: float = canvas.y * 0.25
	var flank: float = canvas.x * 0.25

	return Vector4(
		clampf(safe.position.x * scale_x, 0.0, flank),
		clampf(safe.position.y * scale_y, 0.0, lid),
		clampf((window.x - safe.position.x - safe.size.x) * scale_x, 0.0, flank),
		clampf((window.y - safe.position.y - safe.size.y) * scale_y, 0.0, lid)
	)
