class_name Isle
extends RefCounted

enum Kind { SAFE, PERIL }

const SAFE_IDS: Array[StringName] = [
	&"palm",
	&"treasure",
	&"jungle",
	&"golden_chest",
	&"calm_bay",
]

const PERIL_IDS: Array[StringName] = [
	&"pirate_attack",
	&"kraken",
	&"storm",
	&"whirlpool",
	&"skull_island",
	&"volcano",
]

const TITLES: Dictionary = {
	&"palm": "Palm Island",
	&"treasure": "Treasure Island",
	&"jungle": "Jungle Island",
	&"golden_chest": "Golden Chest Island",
	&"calm_bay": "Calm Bay",
	&"pirate_attack": "Pirate Attack",
	&"kraken": "Kraken",
	&"storm": "Storm",
	&"whirlpool": "Whirlpool",
	&"skull_island": "Skull Island",
	&"volcano": "Volcano Island",
}

const FACADE_POOL: Array[StringName] = [
	&"veiled_a",
	&"veiled_b",
	&"veiled_c",
]

var kind: Kind = Kind.SAFE
var id: StringName = &""
var facade_id: StringName = &""
var is_revealed: bool = false
var is_exposed: bool = false


func _init(isle_kind: Kind = Kind.SAFE, isle_id: StringName = &"") -> void:
	kind = isle_kind
	id = isle_id


func pack() -> String:
	var flags: String = ""
	if is_revealed:
		flags += "r"
	if is_exposed:
		flags += "x"
	return "%d:%s:%s:%s" % [kind, id, facade_id, flags]


static func unpack(text: String) -> Isle:
	var bits: PackedStringArray = text.split(":")
	if bits.size() < 4:
		return null
	var isle_kind: Kind = Kind.PERIL if bits[0].to_int() == Kind.PERIL else Kind.SAFE
	var isle := Isle.new(isle_kind, StringName(bits[1]))
	isle.facade_id = StringName(bits[2])
	isle.is_revealed = bits[3].contains("r")
	isle.is_exposed = bits[3].contains("x")
	return isle


func is_peril() -> bool:
	return kind == Kind.PERIL


func title() -> String:
	return String(TITLES.get(id, "Uncharted Waters"))


func art_path() -> String:
	if is_peril():
		return "res://art/perils/peril_%s.png" % id
	return "res://art/isles/isle_%s.png" % id


func facade_path() -> String:
	if facade_id.is_empty():
		return "res://art/isles/isle_covered.png"
	return "res://art/isles/isle_%s.png" % facade_id
