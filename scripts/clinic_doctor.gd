class_name ClinicDoctorInteractable
extends Interactable
## Clinic reception counter Interactable opening ClinicDoctorUI (GOAL 13).


func _ready() -> void:
	super._ready()
	if prompt_text == "Interact":
		prompt_text = "Clinic Doctor"
	availability_check = _can_open_clinic
	interacted.connect(_on_clinic_interacted)


func _can_open_clinic() -> bool:
	return (
		not SceneTransition.is_transitioning()
		and not GameState.is_modal_open()
		and not get_tree().paused
	)


func _on_clinic_interacted(_actor: Node2D) -> void:
	if not _can_open_clinic():
		return
	GameState.open_clinic_ui()

