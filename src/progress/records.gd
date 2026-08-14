class_name Records
extends RefCounted

enum Tally { BEST, SUM }

const HIGHEST_WIN: StringName = &"highest_win"
const HIGHEST_MULTIPLIER: StringName = &"highest_multiplier"
const LONGEST_STREAK: StringName = &"longest_streak"
const TOTAL_WON: StringName = &"total_won"

const BOARDS: Array[StringName] = [
	HIGHEST_WIN,
	HIGHEST_MULTIPLIER,
	LONGEST_STREAK,
	TOTAL_WON,
]

const TITLES: Dictionary = {
	HIGHEST_WIN: "Highest Win",
	HIGHEST_MULTIPLIER: "Highest Multiplier",
	LONGEST_STREAK: "Longest Safe Streak",
	TOTAL_WON: "Total Gold Coins Won",
}

const BLURBS: Dictionary = {
	HIGHEST_WIN: "Your biggest single collect",
	HIGHEST_MULTIPLIER: "The best multiplier you banked",
	LONGEST_STREAK: "Safe islands in a row, across voyages",
	TOTAL_WON: "Gold Coins collected all-time",
}

const TALLIES: Dictionary = {
	HIGHEST_WIN: Tally.BEST,
	HIGHEST_MULTIPLIER: Tally.BEST,
	LONGEST_STREAK: Tally.BEST,
	TOTAL_WON: Tally.SUM,
}

var _values: Dictionary = {}


func _init() -> void:
	for board: StringName in BOARDS:
		_values[board] = 0.0


func submit(board: StringName, value: float) -> bool:
	if not _values.has(board):
		return false

	var current: float = float(_values[board])
	if tally_of(board) == Tally.SUM:
		_values[board] = current + value
		return true

	if value > current:
		_values[board] = value
		return true
	return false


func value_of(board: StringName) -> float:
	return float(_values.get(board, 0.0))


func set_value(board: StringName, value: float) -> void:
	if _values.has(board):
		_values[board] = value


func format(board: StringName) -> String:
	var value: float = value_of(board)
	if board == HIGHEST_MULTIPLIER:
		return Purse.pretty_multiplier(value)
	if board == LONGEST_STREAK:
		return str(int(value))
	return Purse.pretty(int(value))


static func title_of(board: StringName) -> String:
	return String(TITLES.get(board, "Record"))


static func blurb_of(board: StringName) -> String:
	return String(BLURBS.get(board, ""))


static func tally_of(board: StringName) -> Tally:
	return TALLIES.get(board, Tally.BEST)
