extends Deck


func furnish() -> void:
	var bar := TopBar.new()
	bar.home_requested.connect(_on_home)
	bar.settings_requested.connect(_on_settings)
	bar.show_top_up = false
	shell.add_child(bar)

	shell.add_child(title("LEADERBOARD"))
	shell.add_child(muted("Your personal bests, stored on this device."))
	shell.add_child(gap(10))

	for board: StringName in Records.BOARDS:
		shell.add_child(_record_row(board))

	shell.add_child(spring())
	shell.add_child(_rank_card())
	shell.add_child(gap(10))
	shell.add_child(action("BACK HOME", Palette.NAV_VARIANT, _on_home))
	shell.add_child(gap(6))
	add_disclaimer()


func _record_row(board: StringName) -> PanelContainer:
	var panel: PanelContainer = card()
	var line: HBoxContainer = row(16)
	panel.add_child(line)

	var text: VBoxContainer = column(2)
	text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.add_child(text)

	var name_label := Label.new()
	name_label.text = Records.title_of(board)
	name_label.theme_type_variation = Palette.HEADING_VARIANT
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	text.add_child(name_label)

	var blurb := Label.new()
	blurb.text = Records.blurb_of(board)
	blurb.theme_type_variation = Palette.MUTED_VARIANT
	blurb.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	blurb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.add_child(blurb)

	var amount := Label.new()
	amount.text = Ledger.records.format(board)
	amount.theme_type_variation = Palette.GOLD_VARIANT
	amount.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	amount.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	amount.custom_minimum_size = Vector2(260, 0)
	line.add_child(amount)

	return panel


func _rank_card() -> PanelContainer:
	var panel: PanelContainer = card()
	var inner: VBoxContainer = column(6)
	panel.add_child(inner)

	var book: RankBook = Ledger.ranking
	inner.add_child(muted("CURRENT RANK"))

	var rank_label := Label.new()
	rank_label.text = "%d · %s" % [book.rank, book.title()]
	rank_label.theme_type_variation = Palette.GOLD_VARIANT
	rank_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	inner.add_child(rank_label)

	var bar := ProgressBar.new()
	bar.custom_minimum_size = Vector2(0, 36)
	bar.show_percentage = false
	bar.value = book.xp_ratio() * 100.0
	inner.add_child(bar)

	if Ledger.ranks.is_capped(book.rank):
		inner.add_child(muted("Highest rank reached"))
	else:
		inner.add_child(muted("%d / %d XP to the next rank" % [book.xp, book.xp_needed()]))

	return panel


func _on_home() -> void:
	go(Helm.MENU)


func _on_settings() -> void:
	go(Helm.SETTINGS)
