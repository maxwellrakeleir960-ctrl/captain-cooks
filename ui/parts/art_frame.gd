@tool
class_name ArtFrame
extends TextureRect

@export var art_path: String = "":
	set(value):
		art_path = value
		_reload()

@export var caption: String = "":
	set(value):
		caption = value
		queue_redraw()

@export var placeholder_tint: Color = Color("16294a")
@export var show_placeholder: bool = true


func _init() -> void:
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	_reload()


func has_art() -> bool:
	return texture != null


func swap_to(path: String) -> void:
	art_path = path


func _reload() -> void:
	if art_path.is_empty() or not ResourceLoader.exists(art_path):
		texture = null
	else:
		texture = load(art_path) as Texture2D
	queue_redraw()


func _draw() -> void:
	if texture != null or not show_placeholder:
		return

	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box, placeholder_tint, true)
	draw_rect(box, Palette.GOLD_SHADOW, false, 3.0)

	var text: String = caption
	if text.is_empty():
		text = art_path.get_file().get_basename()
	if text.is_empty():
		return

	var font: Font = get_theme_default_font()
	if font == null:
		return

	var font_size: int = clampi(int(size.x / 12.0), 14, 26)
	var measured: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size)
	var origin := Vector2((size.x - measured.x) * 0.5, size.y * 0.5 + font_size * 0.32)
	for offset: Vector2 in [Vector2(-1, 0), Vector2(1, 0), Vector2(0, -1), Vector2(0, 1)]:
		draw_string(
			font, origin + offset, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Palette.ABYSS
		)
	draw_string(font, origin, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color.WHITE)
