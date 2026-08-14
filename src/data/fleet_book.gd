class_name FleetBook
extends Resource

@export var ships: Array[FleetEntry] = []
@export var captains: Array[FleetEntry] = []


func berth_entries(berth: FleetEntry.Berth) -> Array[FleetEntry]:
	if berth == FleetEntry.Berth.CAPTAIN:
		return captains
	return ships


func find(berth: FleetEntry.Berth, entry_id: StringName) -> FleetEntry:
	for entry: FleetEntry in berth_entries(berth):
		if entry.entry_id == entry_id:
			return entry
	return null


func starter_id(berth: FleetEntry.Berth) -> StringName:
	for entry: FleetEntry in berth_entries(berth):
		if entry.is_free():
			return entry.entry_id
	var entries: Array[FleetEntry] = berth_entries(berth)
	if entries.is_empty():
		return &""
	return entries[0].entry_id


func art_for(berth: FleetEntry.Berth, entry_id: StringName) -> String:
	var entry: FleetEntry = find(berth, entry_id)
	if entry == null:
		return ""
	return entry.art_path


func newly_earned(
	berth: FleetEntry.Berth,
	owned: Array[StringName],
	rank: int,
	best_multiplier: float,
	total_won: int
) -> Array[StringName]:
	var fresh: Array[StringName] = []
	for entry: FleetEntry in berth_entries(berth):
		if owned.has(entry.entry_id):
			continue
		if entry.is_free() or entry.is_earned_by(rank, best_multiplier, total_won):
			fresh.append(entry.entry_id)
	return fresh
