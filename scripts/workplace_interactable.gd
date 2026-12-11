class_name WorkplaceInteractable
extends Interactable
## Reusable workplace storefront Interactable opening JobApplicationUI (GOAL 14).

@export var job_data: JobData = preload("res://resources/jobs/waiter_job.tres")


func _ready() -> void:
	super._ready()
	if prompt_text == "Interact":
		prompt_text = "Waiter Job"
	availability_check = _can_open_workplace
	interacted.connect(_on_workplace_interacted)


func _can_open_workplace() -> bool:
	return (
		job_data != null
		and not SceneTransition.is_transitioning()
		and not GameState.is_modal_open()
		and not get_tree().paused
	)


func _on_workplace_interacted(_actor: Node2D) -> void:
	if not _can_open_workplace():
		return
	GameState.open_job_ui(job_data)

