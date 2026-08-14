extends Deck

var _rank_title: Label = null
var _rank_bar: ProgressBar = null

const SPYGLASS_POS: Vector2 = Vector2(0.835, 0.191)
const COIN_POS: Vector2 = Vector2(0.231, 0.317)
const HILT_POS: Vector2 = Vector2(0.535, 0.760)


func backdrop_art() -> String:
	return "res://art/bg/bg_menu.png"


func scrim_alpha() -> float:
	return 0.42


func furnish() -> void:
	var bar := TopBar.new()
	bar.show_home = false
	bar.settings_requested.connect(_on_settings)
	shell.add_child(bar)

	shell.add_child(gap(6))

	var logo := ArtFrame.new()
	logo.art_path = "res://art/brand/logo.png"
	logo.caption = "CAPTAIN COOKS"
	logo.custom_minimum_size = Vector2(0, 300)
	shell.add_child(logo)

	shell.add_child(spring())

	var captain_seat := MarginContainer.new()
	captain_seat.add_theme_constant_override("margin_bottom", -78)
	shell.add_child(captain_seat)

	var captain := ArtFrame.new()
	captain.art_path = Ledger.fleet.art_for(FleetEntry.Berth.CAPTAIN, Ledger.captain_id)
	captain.caption = "captain"
	captain.custom_minimum_size = Vector2(0, 560)
	captain_seat.add_child(captain)
	_animate_captain(captain)

	shell.add_child(_rank_strip())
	shell.add_child(gap(4))

	var journey: String = (
		"CONTINUE VOYAGE" if Ledger.open_voyage != null else "START VOYAGE"
	)
	shell.add_child(action(journey, Palette.GO_VARIANT, _on_play))

	var first: HBoxContainer = row(16)
	shell.add_child(first)
	first.add_child(action("DAILY CHEST", Palette.NAV_VARIANT, _on_chest))
	first.add_child(action("DAILY WHEEL", Palette.RARE_VARIANT, _on_wheel))

	var second: HBoxContainer = row(16)
	shell.add_child(second)
	second.add_child(action("LEADERBOARD", Palette.NAV_VARIANT, _on_leaderboard))
	second.add_child(action("SHIPS", Palette.NAV_VARIANT, _on_ships))

	var third: HBoxContainer = row(16)
	shell.add_child(third)
	third.add_child(action("CAPTAINS", Palette.NAV_VARIANT, _on_captains))
	third.add_child(action("SETTINGS", Palette.NAV_VARIANT, _on_settings))

	add_disclaimer()

	Crier.rank_advanced.connect(_on_rank_advanced)


func _animate_captain(captain: ArtFrame) -> void:
	captain.resized.connect(_seat_captain_flourish.bind(captain))

	var breathe: Tween = create_tween()
	breathe.set_loops()
	breathe.tween_property(captain, "scale", Vector2(1.012, 1.02), 2.6).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_IN_OUT)
	breathe.tween_property(captain, "scale", Vector2.ONE, 2.6).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_IN_OUT)

	var sway: Tween = create_tween()
	sway.set_loops()
	sway.tween_property(captain, "rotation", 0.006, 3.4).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_IN_OUT)
	sway.tween_property(captain, "rotation", -0.006, 3.4).set_trans(
		Tween.TRANS_SINE
	).set_ease(Tween.EASE_IN_OUT)

	match Ledger.captain_id:
		&"default":
			_attach_glint(captain, SPYGLASS_POS, Palette.GOLD_LIGHT)
		&"golden_cook":
			_attach_glint(captain, COIN_POS, Palette.GOLD_LIGHT)
		&"iron_cook":
			_attach_glint(captain, HILT_POS, Color(0.82, 0.88, 0.96))
		&"ghost_captain":
			_attach_mist(captain)


func _attach_glint(captain: ArtFrame, anchor_ratio: Vector2, tint: Color) -> void:
	var flare: Control = _build_lens_flare(tint)
	flare.set_meta("anchor_ratio", anchor_ratio)
	captain.add_child(flare)

	var sparkle: Tween = create_tween()
	sparkle.set_loops()
	sparkle.tween_interval(2.2)
	sparkle.tween_property(flare, "modulate:a", 0.85, 0.16).set_trans(Tween.TRANS_SINE)
	sparkle.parallel().tween_property(flare, "scale", Vector2(1.05, 1.05), 0.16)
	sparkle.parallel().tween_property(flare, "rotation", 0.15, 0.6)
	sparkle.tween_property(flare, "modulate:a", 0.0, 0.4).set_trans(Tween.TRANS_SINE)
	sparkle.parallel().tween_property(flare, "scale", Vector2(0.8, 0.8), 0.4)
	sparkle.tween_callback(_rewind_flare.bind(flare))

	if captain.size != Vector2.ZERO:
		_seat_captain_flourish(captain)


func _attach_mist(captain: ArtFrame) -> void:
	var mist := CPUParticles2D.new()
	mist.name = "GhostMist"
	mist.set_meta("anchor_ratio", Vector2(0.5, 0.92))
	mist.amount = 16
	mist.lifetime = 3.4
	mist.preprocess = 3.2
	mist.emitting = true
	mist.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	mist.emission_rect_extents = Vector2(110.0, 16.0)
	mist.direction = Vector2(0.0, -1.0)
	mist.spread = 30.0
	mist.gravity = Vector2(0.0, -12.0)
	mist.initial_velocity_min = 8.0
	mist.initial_velocity_max = 22.0
	mist.angular_velocity_min = -10.0
	mist.angular_velocity_max = 10.0
	mist.texture = Feel.soft_dot()
	mist.scale_amount_min = 1.3
	mist.scale_amount_max = 2.6

	var grow := Curve.new()
	grow.add_point(Vector2(0.0, 0.35))
	grow.add_point(Vector2(1.0, 2.0))
	mist.scale_amount_curve = grow

	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.62, 0.95, 0.98, 0.0))
	ramp.set_color(1, Color(0.55, 0.9, 0.96, 0.0))
	ramp.add_point(0.22, Color(0.68, 1.0, 1.0, 0.32))
	ramp.add_point(0.7, Color(0.58, 0.92, 0.98, 0.14))
	mist.color_ramp = ramp

	captain.add_child(mist)
	if captain.size != Vector2.ZERO:
		_seat_captain_flourish(captain)


func _build_lens_flare(tint: Color) -> Control:
	var flare := Control.new()
	flare.name = "LensGlint"
	flare.size = Vector2.ZERO
	flare.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flare.modulate = Color(1, 1, 1, 0.0)

	var shine := CanvasItemMaterial.new()
	shine.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD

	for beam: Vector2 in [Vector2(36, 36), Vector2(150, 8), Vector2(8, 52)]:
		var streak := TextureRect.new()
		streak.texture = Feel.soft_dot()
		streak.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		streak.stretch_mode = TextureRect.STRETCH_SCALE
		streak.size = beam
		streak.position = -beam * 0.5
		streak.mouse_filter = Control.MOUSE_FILTER_IGNORE
		streak.self_modulate = tint
		streak.material = shine
		flare.add_child(streak)

	var core := TextureRect.new()
	core.texture = Feel.soft_dot()
	core.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	core.stretch_mode = TextureRect.STRETCH_SCALE
	core.size = Vector2(16, 16)
	core.position = Vector2(-8, -8)
	core.mouse_filter = Control.MOUSE_FILTER_IGNORE
	core.self_modulate = Color(1.0, 0.99, 0.93)
	core.material = shine
	flare.add_child(core)

	return flare


func _rewind_flare(flare: Control) -> void:
	flare.rotation = -0.1


func _seat_captain_flourish(captain: ArtFrame) -> void:
	captain.pivot_offset = Vector2(captain.size.x * 0.5, captain.size.y)
	var art: Texture2D = captain.texture
	if art == null:
		return
	var art_size: Vector2 = art.get_size()
	var fit: float = minf(captain.size.x / art_size.x, captain.size.y / art_size.y)
	var drawn: Vector2 = art_size * fit
	var corner: Vector2 = (captain.size - drawn) * 0.5
	for fx: Node in captain.get_children():
		if not fx.has_meta("anchor_ratio"):
			continue
		var ratio: Vector2 = fx.get_meta("anchor_ratio")
		var spot: Vector2 = corner + drawn * ratio
		if fx is Control:
			(fx as Control).position = spot
		elif fx is Node2D:
			(fx as Node2D).position = spot


func _rank_strip() -> PanelContainer:
	var panel: PanelContainer = card()
	var inner: VBoxContainer = column(6)
	panel.add_child(inner)

	_rank_title = Label.new()
	_rank_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_rank_title.theme_type_variation = Palette.HEADING_VARIANT
	_rank_title.add_theme_font_size_override("font_size", 38)
	inner.add_child(_rank_title)

	_rank_bar = ProgressBar.new()
	_rank_bar.custom_minimum_size = Vector2(0, 42)
	_rank_bar.show_percentage = false
	inner.add_child(_rank_bar)

	_refresh_rank()
	return panel


func _refresh_rank() -> void:
	var book: RankBook = Ledger.ranking
	_rank_title.text = "Rank %d  ·  %s" % [book.rank, book.title()]
	_rank_bar.value = book.xp_ratio() * 100.0


func _on_rank_advanced(_rank: int, _title: String) -> void:
	_refresh_rank()


func _on_play() -> void:
	go(Helm.GAMEPLAY)


func _on_chest() -> void:
	go(Helm.CHEST)


func _on_wheel() -> void:
	go(Helm.WHEEL)


func _on_leaderboard() -> void:
	go(Helm.LEADERBOARD)


func _on_ships() -> void:
	go(Helm.SHIPS)


func _on_captains() -> void:
	go(Helm.CAPTAINS)


func _on_settings() -> void:
	go(Helm.SETTINGS)
