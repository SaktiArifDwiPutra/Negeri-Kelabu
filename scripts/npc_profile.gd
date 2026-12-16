class_name NpcProfile
extends Resource
## Persistent Living NPC identity and deterministic daily schedule definition (GOAL 18).

const NpcScheduleEntryScript := preload("res://scripts/npc_schedule_entry.gd")

@export var npc_id: StringName = &""
@export var display_name: String = ""
@export var role_title: String = ""
@export var sprite_frames: SpriteFrames = null
@export_file("*.json") var dialogue_file: String = ""
@export var default_dialogue_lines: Array[String] = []
@export var romance_capable: bool = false
@export var gift_favorite_ids: Array[StringName] = []
@export var gift_like_ids: Array[StringName] = []
@export var gift_dislike_ids: Array[StringName] = []
@export var gift_hate_ids: Array[StringName] = []
@export var flower_rejection_lines: Array[String] = []
@export var schedule: Array[NpcScheduleEntry] = []


## Deterministically resolves the active schedule entry for `(hour, minute)`.
## Times earlier than the first scheduled block wrap to the final block of the daily cycle.
func resolve_entry_at(hour: int, minute: int) -> NpcScheduleEntry:
	var valid_entries: Array[NpcScheduleEntry] = []
	for entry in schedule:
		if entry != null and is_instance_of(entry, NpcScheduleEntryScript):
			valid_entries.append(entry)
	if valid_entries.is_empty():
		return null

	valid_entries.sort_custom(func(a: NpcScheduleEntry, b: NpcScheduleEntry) -> bool:
		return a.get_start_total_minutes() < b.get_start_total_minutes()
	)

	var target_minutes: int = clampi(hour, 0, 23) * 60 + clampi(minute, 0, 59)
	var chosen: NpcScheduleEntry = valid_entries[-1]
	for entry in valid_entries:
		if entry.get_start_total_minutes() <= target_minutes:
			chosen = entry
		else:
			break
	return chosen


func build_fallback_dialogue_entries() -> Array[Dictionary]:
	var speaker: String = display_name if not display_name.is_empty() else "Warga"
	var out: Array[Dictionary] = []
	for line in default_dialogue_lines:
		var clean: String = line.strip_edges()
		if not clean.is_empty():
			out.append({"name": speaker, "text": clean})
	if out.is_empty():
		out.append({"name": speaker, "text": "Halo, selamat beraktivitas hari ini."})
	return out


func get_gift_reaction_key(item_id: StringName) -> StringName:
	if item_id in gift_favorite_ids:
		return &"favorite"
	if item_id in gift_like_ids:
		return &"like"
	if item_id in gift_dislike_ids:
		return &"dislike"
	if item_id in gift_hate_ids:
		return &"hate"
	return &"neutral"

