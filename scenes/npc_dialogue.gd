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


func _on_interacted(actor: Node2D) -> void:
	if _dialogue == null:
		push_warning("Node 'dialogue' not found on %s." % get_parent().name)
		return
	var npc_root: Node = get_parent()
	if actor != null and npc_root.has_method("face_toward"):
		npc_root.call("face_toward", actor.global_position)
	if npc_root.has_method("get_dialogue_request") and _dialogue.has_method("start_conversation"):
		var req: Dictionary = npc_root.call("get_dialogue_request")
		var src: String = String(req.get("source", ""))
		if not src.is_empty():
			var ok: bool = bool(_dialogue.call(
				"start_conversation",
				src,
				StringName(req.get("entry_node", &"")),
				req.get("context", {}) as Dictionary
			))
			if ok:
				return
	if npc_root.has_method("get_next_dialogue_lines"):
		var lines: Array = npc_root.call("get_next_dialogue_lines")
		if not lines.is_empty() and _dialogue.has_method("start_lines"):
			_dialogue.call("start_lines", lines)
			return
	_dialogue.start()
