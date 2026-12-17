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


func get_prompt_text() -> String:
	var living_npc_id: StringName = _resolve_living_npc_id()
	if not living_npc_id.is_empty() and GameState != null and GameState.has_method("has_ready_service_turn_in_for_npc"):
		if bool(GameState.call("has_ready_service_turn_in_for_npc", living_npc_id)):
			var speaker: String = _resolve_speaker_name(living_npc_id)
			return "Serahkan Jasa (%s)" % speaker
	return prompt_text


func _resolve_living_npc_id() -> StringName:
	var npc_root: Node = get_parent()
	if npc_root == null or not npc_root.is_in_group(&"living_npcs"):
		return &""
	var prof: Variant = npc_root.get("profile")
	if prof != null:
		return StringName(prof.get("npc_id"))
	return &""


func _resolve_speaker_name(npc_id: StringName) -> String:
	var npc_root: Node = get_parent()
	if npc_root != null:
		var prof: Variant = npc_root.get("profile")
		if prof != null:
			var disp: String = String(prof.get("display_name")).strip_edges()
			if not disp.is_empty():
				return disp
	return String(npc_id).capitalize()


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
	if not _can_start_dialogue():
		return
	var npc_root: Node = get_parent()
	if actor != null and npc_root.has_method("face_toward"):
		npc_root.call("face_toward", actor.global_position)

	var living_npc_id: StringName = _resolve_living_npc_id()

	if not living_npc_id.is_empty() and _dialogue.has_method("set_thread_context"):
		_dialogue.call("set_thread_context", living_npc_id)
	elif _dialogue.has_method("clear_thread_context"):
		_dialogue.call("clear_thread_context")

	var started: bool = false
	if not living_npc_id.is_empty() and GameState != null and GameState.has_method("try_turn_in_service_request_with_npc") and _dialogue.has_method("start_lines"):
		var turn_in_res: Dictionary = GameState.call("try_turn_in_service_request_with_npc", living_npc_id)
		if bool(turn_in_res.get("ok", false)):
			var speaker: String = _resolve_speaker_name(living_npc_id)
			var thank_you_line: String = String(turn_in_res.get("thank_you_line", "Terima kasih atas bantuannya!"))
			_dialogue.call("start_lines", [{"name": speaker, "text": thank_you_line}])
			started = bool(_dialogue.get("d_active"))

	if not started and npc_root.has_method("get_dialogue_request") and _dialogue.has_method("start_conversation"):
		var req: Dictionary = npc_root.call("get_dialogue_request")
		var src: String = String(req.get("source", ""))
		if not src.is_empty():
			var ctx: Dictionary = (req.get("context", {}) as Dictionary).duplicate(true)
			if not living_npc_id.is_empty():
				ctx["thread_npc_id"] = living_npc_id
			started = bool(_dialogue.call(
				"start_conversation",
				src,
				StringName(req.get("entry_node", &"")),
				ctx
			))

	if not started and npc_root.has_method("get_next_dialogue_lines"):
		var lines: Array = npc_root.call("get_next_dialogue_lines")
		if not lines.is_empty() and _dialogue.has_method("start_lines"):
			if not living_npc_id.is_empty() and _dialogue.has_method("set_thread_context"):
				_dialogue.call("set_thread_context", living_npc_id)
			_dialogue.call("start_lines", lines)
			started = bool(_dialogue.get("d_active"))

	if not started:
		if not living_npc_id.is_empty() and _dialogue.has_method("set_thread_context"):
			_dialogue.call("set_thread_context", living_npc_id)
		_dialogue.start()
		started = bool(_dialogue.get("d_active"))

	if started and not living_npc_id.is_empty():
		GameState.record_npc_conversation(living_npc_id)
		if _dialogue.has_method("refresh_thread_indicator"):
			_dialogue.call("refresh_thread_indicator")
