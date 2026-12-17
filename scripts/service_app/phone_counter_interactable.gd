class_name PhoneCounterInteractable
extends Interactable
## Physical upgrade counter storefront interactable opening PhoneCounterUI (Milestone E3).


func _ready() -> void:
	super._ready()
	if prompt_text == "Interact":
		prompt_text = "Konter Ponsel"
	availability_check = _can_open_counter
	interacted.connect(_on_counter_interacted)


func _can_open_counter() -> bool:
	return (
		SceneTransition != null
		and not SceneTransition.is_transitioning()
		and GameState != null
		and not GameState.is_modal_open()
		and not GameState.is_waiter_minigame_active()
		and not get_tree().paused
	)


func _on_counter_interacted(_actor: Node2D) -> void:
	if GameState != null:
		GameState.open_phone_counter_ui()

