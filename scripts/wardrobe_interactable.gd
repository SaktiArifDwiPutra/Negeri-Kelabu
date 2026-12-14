class_name WardrobeInteractable
extends Interactable
## Room wardrobe Interactable opening WardrobeUI inside kos_mc_room.tscn (GOAL 16).


func _ready() -> void:
	super._ready()
	if prompt_text == "Interact":
		prompt_text = "Wardrobe"
	availability_check = _can_open_wardrobe
	interacted.connect(_on_wardrobe_interacted)


func _can_open_wardrobe() -> bool:
	return (
		not SceneTransition.is_transitioning()
		and not GameState.is_modal_open()
		and not get_tree().paused
	)


func _on_wardrobe_interacted(_actor: Node2D) -> void:
	if not _can_open_wardrobe():
		return
	GameState.open_wardrobe_ui()

