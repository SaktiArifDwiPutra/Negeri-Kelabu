class_name Interactable
extends Area2D
## Reusable world-space interaction target detected by InteractionDetector.

signal interacted(actor: Node2D)

@export var prompt_text: String = "Interact"
@export var enabled: bool = true
@export var interaction_priority: int = 0
@export var prompt_offset: Vector2 = Vector2(0, -24)

var availability_check: Callable = Callable()


func _ready() -> void:
	# Isolate interactables on dedicated physics layer 6 (value 32).
	collision_layer = 32
	collision_mask = 0
	monitorable = true


func can_interact(_actor: Node2D) -> bool:
	if not enabled:
		return false
	if availability_check.is_valid() and not bool(availability_check.call()):
		return false
	return true


func interact(actor: Node2D) -> void:
	if not can_interact(actor):
		return
	interacted.emit(actor)


func get_prompt_text() -> String:
	return prompt_text


func get_prompt_global_position() -> Vector2:
	return global_position + prompt_offset
