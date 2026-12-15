class_name NpcScheduleEntry
extends Resource
## Single deterministic daily schedule block for a named Living NPC (GOAL 18).

enum ScheduleBehavior {
	STAND,
	STROLL_NEAR_ANCHOR,
}

@export var entry_id: StringName = &""
@export_range(0, 23) var start_hour: int = 6
@export_range(0, 59) var start_minute: int = 0
@export var scene_path: String = "res://scenes/world.tscn"
@export var anchor_id: StringName = &""
@export var fallback_anchor_id: StringName = &""
## Optional exit/portal anchor in the source scene walked to when moving to another scene.
@export var portal_anchor_id: StringName = &""
@export var behavior: ScheduleBehavior = ScheduleBehavior.STAND
@export var facing: StringName = &"f"
@export var activity_label: String = ""
@export var dialogue_node_id: StringName = &""
@export var dialogue_lines: Array[String] = []


func get_start_total_minutes() -> int:
	return clampi(start_hour, 0, 23) * 60 + clampi(start_minute, 0, 59)


func build_dialogue_entries(speaker_name: String) -> Array[Dictionary]:
	var resolved_name: String = speaker_name if not speaker_name.is_empty() else "Warga"
	var out: Array[Dictionary] = []
	for line in dialogue_lines:
		var clean_line: String = line.strip_edges()
		if not clean_line.is_empty():
			out.append({
				"name": resolved_name,
				"text": clean_line,
			})
	return out

