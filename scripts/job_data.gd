class_name JobData
extends Resource
## Data-driven job definition for application, shift gating, and payout evaluation (GOAL 14).

@export var job_id: StringName = &""
@export var display_name: String = ""
@export var workplace_name: String = ""
@export_range(0, 23, 1) var shift_start_hour: int = 8
@export_range(0, 23, 1) var checkin_end_hour: int = 9
@export_range(0, 23, 1) var shift_end_hour: int = 17
@export_range(0.0, 100.0, 1.0) var stamina_cost: float = 20.0
@export_range(0, 10000, 1) var base_pay: int = 40
@export var required_outfit_id: StringName = &""
@export_range(0, 100, 1) var min_reputation: int = 0
@export_range(1, 10, 1) var max_warnings: int = 3
@export_file("*.tscn") var minigame_scene: String = ""
@export_file("*.tscn") var return_scene: String = "res://scenes/world.tscn"
@export var return_spawn_marker: String = "WaiterWorkplaceSpawn"
@export_enum("f", "b", "l", "r") var return_facing: String = "f"


func get_shift_window_text() -> String:
	return "%02d:00 - %02d:00" % [shift_start_hour, shift_end_hour]


func get_checkin_window_text() -> String:
	return "%02d:00 - %02d:00" % [shift_start_hour, checkin_end_hour]

