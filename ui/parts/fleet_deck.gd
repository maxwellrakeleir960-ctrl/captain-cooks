class_name FleetDeck
extends Deck

var _cards: Dictionary = {}
var _notes: Dictionary = {}


func berth() -> FleetEntry.Berth:
	return FleetEntry.Berth.SHIP


func deck_title() -> String:
	return "FLEET"


func deck_blurb() -> String:
	return "Cosmetic only — nothing here changes how a voyage plays."


func furnish() -> void:
	var bar := TopBar.new()
	bar.home_requested.connect(_on_home)
	bar.settings_requested.connect(_on_settings)
	bar.show_top_up = false
	shell.add_child(bar)

	shell.add_child(title(deck_title()))
	shell.add_child(muted(deck_blurb()))
	shell.add_child(gap(8))

	var scroller := ScrollContainer.new()
	scroller.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroller.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shell.add_child(scroller)

	var list: VBoxContainer = column(14)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroller.add_child(list)

	for entry: FleetEntry in Ledger.fleet.berth_entries(berth()):
		list.add_child(_entry_card(entry))

	shell.add_child(gap(8))
	shell.add_child(action("BACK HOME", Palette.NAV_VARIANT, _on_home))
	shell.add_child(gap(6))
	add_disclaimer()

	Crier.fleet_changed.connect(_on_fleet_changed)


func _entry_card(entry: FleetEntry) -> PanelContainer:
	var panel: PanelContainer = card()
	var line: HBoxContainer = row(16)
	panel.add_child(line)

	var owned: bool = Ledger.owns(berth(), entry.entry_id)

	var art := ArtFrame.new()
	art.art_path = entry.art_path
	art.caption = entry.display_name
	art.custom_minimum_size = Vector2(220, 190)
	if not owned:
		art.modulate = Color(0.6, 0.64, 0.72, 1.0)
	line.add_child(art)

	var text: VBoxContainer = column(4)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)

	var name_label := Label.new()
	name_label.text = entry.display_name
	name_label.theme_type_variation = Palette.HEADING_VARIANT
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.add_child(name_label)

	var blurb := Label.new()
	blurb.text = entry.blurb
	blurb.theme_type_variation = Palette.MUTED_VARIANT
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(blurb)

	var note := Label.new()
	note.theme_type_variation = Palette.MUTED_VARIANT
	note.add_theme_font_size_override("font_size", 26)
	note.add_theme_color_override("font_color", Palette.GOLD)
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(note)
	_notes[entry.entry_id] = note

	var button := Button.new()
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 84)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(_on_select.bind(entry.entry_id))
	text.add_child(button)
	_cards[entry.entry_id] = button

	_paint(button, note, entry, owned)
	return panel


func _paint(button: Button, note: Label, entry: FleetEntry, owned: bool) -> void:
	if not owned:
		note.visible = true
		note.text = entry.progress_text(
			Ledger.ranking.rank,
			Ledger.records.value_of(Records.HIGHEST_MULTIPLIER),
			int(Ledger.records.value_of(Records.TOTAL_WON))
		)
		button.disabled = true
		button.text = "LOCKED"
		button.theme_type_variation = Palette.WOOD_VARIANT
		return

	note.visible = false
	if Ledger.selected_id(berth()) == entry.entry_id:
		button.disabled = true
		button.text = "SELECTED"
		button.theme_type_variation = Palette.GO_VARIANT
		return

	button.disabled = false
	button.text = "SELECT"
	button.theme_type_variation = Palette.NAV_VARIANT


func _on_select(entry_id: StringName) -> void:
	Shanty.play(Shanty.TAP)
	Ledger.select(berth(), entry_id)


func _on_fleet_changed(_berth: int, _entry_id: StringName) -> void:
	for entry: FleetEntry in Ledger.fleet.berth_entries(berth()):
		if not _cards.has(entry.entry_id):
			continue
		_paint(
			_cards[entry.entry_id],
			_notes[entry.entry_id],
			entry,
			Ledger.owns(berth(), entry.entry_id)
		)


func _on_home() -> void:
	go(Helm.MENU)


func _on_settings() -> void:
	go(Helm.SETTINGS)
