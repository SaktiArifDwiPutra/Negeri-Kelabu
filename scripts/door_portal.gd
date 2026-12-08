class_name DoorPortal
extends Interactable
## Reusable doorway Interactable that triggers a SceneTransition to a target scene and spawn marker.

@export_file("*.tscn") var target_scene: String = ""
@export var target_spawn_marker: String = ""
@export_enum("f", "b", "l", "r") var exit_facing: String = "f"


func _ready() -> void:
	super._ready()
	availability_check = _can_enter_door
	interacted.connect(_on_door_interacted)


func _can_enter_door() -> bool:
	return not target_scene.is_empty() and not SceneTransition.is_transitioning()


func _on_door_interacted(_actor: Node2D) -> void:
	if target_scene.is_empty():
		return
	SceneTransition.transition_to(target_scene, target_spawn_marker, exit_facing)
