class_name SleepBed
extends Interactable
## Mattress Interactable allowing MC to sleep before 23:00 and wake up at 06:00 next day.

@export_file("*.tscn") var target_scene: String = "res://scenes/kos_mc_room.tscn"
@export var wake_spawn_marker: String = "McRoomSpawn"
@export_enum("f", "b", "l", "r") var wake_facing: String = "f"


func _ready() -> void:
	super._ready()
	if prompt_text == "Interact":
		prompt_text = "Sleep"
	availability_check = _can_sleep
	interacted.connect(_on_bed_interacted)


func _can_sleep() -> bool:
	return not SceneTransition.is_transitioning() and GameClock.get_hour() < GameClock.FAINT_DEADLINE_HOUR


func _on_bed_interacted(_actor: Node2D) -> void:
	if not _can_sleep():
		return
	SceneTransition.transition_sleep(
		GameClock.NORMAL_WAKE_HOUR,
		GameClock.NORMAL_WAKE_MINUTE,
		target_scene,
		wake_spawn_marker,
		wake_facing
	)

