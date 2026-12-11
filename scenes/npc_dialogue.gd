extends Interactable
## Triggers sibling NPC dialogue via the unified Interactable interface.

@onready var _dialogue: CanvasLayer = get_parent().get_node_or_null("dialogue") as CanvasLayer


func _ready() -> void:
	super._ready()
	if prompt_text == "Interact":
		prompt_text = "Talk"
	prompt_offset = Vector2(0, -26)
	availability_check = _can_start_dialogue
	interacted.connect(_on_interacted)


func _can_start_dialogue() -> bool:
	return (
		_dialogue != null
		and not bool(_dialogue.get("d_active"))
		and not GameState.is_modal_open()
		and not get_tree().paused
	)


func _on_interacted(_actor: Node2D) -> void:
	if _dialogue != null:
		_dialogue.start()
	else:
		push_warning("Node 'dialogue' not found on %s." % get_parent().name)
