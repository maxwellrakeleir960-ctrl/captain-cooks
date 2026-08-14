class_name Deck
extends Control

var backdrop: ArtFrame = null
var shell: VBoxContainer = null
var frame: SafeFrame = null


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	_raise_shell()
	furnish()
	var bed: StringName = music_bed()
	if not bed.is_empty():
		Shanty.play_bed(bed)


func furnish() -> void:
	pass


func backdrop_art() -> String:
	return "res://art/bg/bg_menu.png"


func scrim_alpha() -> float:
	return 0.5


func music_bed() -> StringName:
	return Shanty.MENU_BED


func shell_separation() -> int:
	return 20


func flush_sides() -> bool:
	return false


func scrollable() -> bool:
	return false


func title(text: String) -> Label:
	return _label(text, Palette.TITLE_VARIANT)


func heading(text: String) -> Label:
	return _label(text, Palette.HEADING_VARIANT)


func value(text: String) -> Label:
	return _label(text, Palette.GOLD_VARIANT)


func body(text: String) -> Label:
	return _label(text, &"")


func muted(text: String) -> Label:
	return _label(text, Palette.MUTED_VARIANT)


func action(text: String, variant: StringName, handler: Callable) -> Button:
	var button := Button.new()
	button.text = text
	button.theme_type_variation = variant
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 116)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(handler)
	button.button_down.connect(_press_in.bind(button))
	button.button_up.connect(_press_out.bind(button))
	return button


func card() -> PanelContainer:
	var panel := PanelContainer.new()
	panel.theme_type_variation = Palette.CARD_VARIANT
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return panel


func row(separation: int = 16) -> HBoxContainer:
	var box := HBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return box


func column(separation: int = 12) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", separation)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return box


func spring() -> Control:
	var filler := Control.new()
	filler.size_flags_vertical = Control.SIZE_EXPAND_FILL
	filler.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return filler


func gap(height: int) -> Control:
	var filler := Control.new()
	filler.custom_minimum_size = Vector2(0, height)
	filler.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return filler


func add_disclaimer() -> void:
	shell.add_child(Disclaimer.new())


func go(key: StringName, payload: Dictionary = {}) -> void:
	Shanty.play(Shanty.TAP)
	Helm.sail_to(key, payload)


func manifest(key: StringName, fallback: Variant = null) -> Variant:
	return Helm.manifest(key, fallback)


func _label(text: String, variant: StringName) -> Label:
	var item := Label.new()
	item.text = text
	if not variant.is_empty():
		item.theme_type_variation = variant
	item.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	item.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	item.mouse_filter = Control.MOUSE_FILTER_IGNORE
	item.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return item


func _raise_shell() -> void:
	var wash := ColorRect.new()
	wash.color = Palette.ABYSS
	wash.set_anchors_preset(Control.PRESET_FULL_RECT)
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wash)

	backdrop = ArtFrame.new()
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	backdrop.show_placeholder = false
	backdrop.art_path = backdrop_art()
	add_child(backdrop)

	var scrim := ColorRect.new()
	scrim.color = Color(Palette.ABYSS, scrim_alpha())
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(scrim)

	frame = SafeFrame.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	if flush_sides():
		frame.pad_left = 0
		frame.pad_right = 0
		frame.pad_bottom = 0
	add_child(frame)

	shell = VBoxContainer.new()
	shell.add_theme_constant_override("separation", shell_separation())
	if scrollable():
		var scroller := ScrollContainer.new()
		scroller.set_anchors_preset(Control.PRESET_FULL_RECT)
		scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		frame.add_child(scroller)
		shell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroller.add_child(shell)
	else:
		frame.add_child(shell)


func gutter(separation: int = 12) -> MarginContainer:
	var wrap := MarginContainer.new()
	wrap.add_theme_constant_override("margin_left", 24)
	wrap.add_theme_constant_override("margin_right", 24)
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var stack := VBoxContainer.new()
	stack.name = "Stack"
	stack.add_theme_constant_override("separation", separation)
	stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.add_child(stack)
	return wrap


func _press_in(button: Button) -> void:
	button.pivot_offset = button.size * 0.5
	var tween: Tween = create_tween()
	tween.tween_property(button, "scale", Vector2(0.96, 0.94), 0.07)


func _press_out(button: Button) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(button, "scale", Vector2.ONE, 0.12)
	tween.set_trans(Tween.TRANS_BACK)
	tween.set_ease(Tween.EASE_OUT)
