extends Interactable
## Triggers sibling NPC dialogue via the unified Interactable interface.

@onready var _dialogue: CanvasLayer = get_parent().get_node_or_null("dialogue") as CanvasLayer

var _active_special_offer: Dictionary = {}


func _ready() -> void:
	super._ready()
	if prompt_text == "Interact":
		prompt_text = "Talk"
	prompt_offset = Vector2(0, -26)
	availability_check = _can_start_dialogue
	interacted.connect(_on_interacted)
	if _dialogue != null:
		if _dialogue.has_signal("choice_selected") and not _dialogue.is_connected("choice_selected", Callable(self, "_on_dialogue_choice_selected")):
			_dialogue.connect("choice_selected", Callable(self, "_on_dialogue_choice_selected"))
		if _dialogue.has_signal("conversation_completed") and not _dialogue.is_connected("conversation_completed", Callable(self, "_on_dialogue_conversation_completed")):
			_dialogue.connect("conversation_completed", Callable(self, "_on_dialogue_conversation_completed"))


func _exit_tree() -> void:
	if _dialogue != null:
		if _dialogue.has_signal("choice_selected") and _dialogue.is_connected("choice_selected", Callable(self, "_on_dialogue_choice_selected")):
			_dialogue.disconnect("choice_selected", Callable(self, "_on_dialogue_choice_selected"))
		if _dialogue.has_signal("conversation_completed") and _dialogue.is_connected("conversation_completed", Callable(self, "_on_dialogue_conversation_completed")):
			_dialogue.disconnect("conversation_completed", Callable(self, "_on_dialogue_conversation_completed"))


func get_prompt_text() -> String:
	var npc_id: StringName = _resolve_npc_id()
	if not npc_id.is_empty() and GameState != null:
		if GameState.has_method("has_ready_service_turn_in_for_npc") and bool(GameState.call("has_ready_service_turn_in_for_npc", npc_id)):
			var speaker: String = _resolve_speaker_name(npc_id)
			return "Serahkan Jasa (%s)" % speaker
		if GameState.has_method("get_available_special_offer_for_npc"):
			var offer: Dictionary = GameState.call("get_available_special_offer_for_npc", npc_id)
			if not offer.is_empty():
				var speaker_sp: String = _resolve_speaker_name(npc_id)
				var is_comm: bool = int(offer.get("category", 5)) == 6
				return ("Komisi Khusus (%s)" if is_comm else "Permintaan Khusus (%s)") % speaker_sp
	return prompt_text


func _resolve_living_npc_id() -> StringName:
	var npc_root: Node = get_parent()
	if npc_root == null or not npc_root.is_in_group(&"living_npcs"):
		return &""
	var prof: Variant = npc_root.get("profile")
	if prof != null:
		return StringName(prof.get("npc_id"))
	return &""


func _resolve_npc_id() -> StringName:
	var living_id: StringName = _resolve_living_npc_id()
	if not living_id.is_empty():
		return living_id
	var npc_root: Node = get_parent()
	if npc_root != null and npc_root.has_method("get_npc_id"):
		return StringName(npc_root.call("get_npc_id"))
	return &""


func _resolve_speaker_name(npc_id: StringName) -> String:
	var npc_root: Node = get_parent()
	if npc_root != null:
		if npc_root.has_method("get_display_name"):
			var custom_disp: String = String(npc_root.call("get_display_name")).strip_edges()
			if not custom_disp.is_empty():
				return custom_disp
		var prof: Variant = npc_root.get("profile")
		if prof != null:
			var disp: String = String(prof.get("display_name")).strip_edges()
			if not disp.is_empty():
				return disp
	if NpcManager != null and NpcManager.has_method("get_npc_display_name"):
		var mgr_disp: String = String(NpcManager.call("get_npc_display_name", npc_id)).strip_edges()
		if not mgr_disp.is_empty():
			return mgr_disp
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
	var npc_id: StringName = _resolve_npc_id()
	_active_special_offer = {}

	if not living_npc_id.is_empty() and _dialogue.has_method("set_thread_context"):
		_dialogue.call("set_thread_context", living_npc_id)
	elif _dialogue.has_method("clear_thread_context"):
		_dialogue.call("clear_thread_context")

	# Priority 1: Ready Jasa Warga turn-in (atomic completion).
	var started: bool = false
	if not npc_id.is_empty() and GameState != null and GameState.has_method("try_turn_in_service_request_with_npc") and _dialogue.has_method("start_lines"):
		var turn_in_res: Dictionary = GameState.call("try_turn_in_service_request_with_npc", npc_id)
		if bool(turn_in_res.get("ok", false)):
			var speaker: String = _resolve_speaker_name(npc_id)
			var thank_you_line: String = String(turn_in_res.get("thank_you_line", "Terima kasih atas bantuannya!"))
			_dialogue.call("start_lines", [{"name": speaker, "text": thank_you_line}])
			started = bool(_dialogue.get("d_active"))

	# Priority 2: Direct Special Request Offer (merged with normal conversation inside a single graph).
	if not started and not npc_id.is_empty() and GameState != null and GameState.has_method("get_available_special_offer_for_npc") and _dialogue.has_method("start_conversation"):
		var offer: Dictionary = GameState.call("get_available_special_offer_for_npc", npc_id)
		if not offer.is_empty():
			var speaker_sp: String = _resolve_speaker_name(npc_id)
			var merged_graph: Dictionary = _build_merged_special_offer_dialogue(npc_root, npc_id, speaker_sp, offer)
			if not merged_graph.is_empty():
				_active_special_offer = {
					"npc_id": npc_id,
					"speaker": speaker_sp,
					"request_id": StringName(offer.get("request_id", &"")),
					"title": String(offer.get("title", "")),
					"region_id": StringName(offer.get("region_id", &"")),
					"expiration_days": int(offer.get("expiration_days", 2)),
				}
				var offer_ctx: Dictionary = {}
				if not living_npc_id.is_empty():
					offer_ctx["thread_npc_id"] = living_npc_id
				started = bool(_dialogue.call("start_conversation", merged_graph, &"special_offer", offer_ctx))
				if not started:
					_active_special_offer = {}

	# Priority 3: Normal GOAL 19 / static dialogue.
	if not started and npc_root.has_method("get_dialogue_request") and _dialogue.has_method("start_conversation"):
		var req: Dictionary = npc_root.call("get_dialogue_request")
		var src_var: Variant = req.get("source", "")
		var has_src: bool = (src_var is Dictionary and not (src_var as Dictionary).is_empty()) or (src_var is String and not String(src_var).is_empty())
		if has_src:
			var ctx: Dictionary = (req.get("context", {}) as Dictionary).duplicate(true)
			if not living_npc_id.is_empty():
				ctx["thread_npc_id"] = living_npc_id
			started = bool(_dialogue.call(
				"start_conversation",
				src_var,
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


func _build_merged_special_offer_dialogue(npc_root: Node, _npc_id: StringName, speaker: String, offer: Dictionary) -> Dictionary:
	var nodes: Dictionary = {}
	var norm_entry_key: String = ""

	if npc_root != null and npc_root.has_method("get_dialogue_request") and _dialogue.has_method("validate_and_normalize_dialogue"):
		var req: Dictionary = npc_root.call("get_dialogue_request")
		var src_var: Variant = req.get("source", "")
		var has_src: bool = (src_var is Dictionary and not (src_var as Dictionary).is_empty()) or (src_var is String and not String(src_var).is_empty())
		if has_src:
			var norm_res: Dictionary = _dialogue.call("validate_and_normalize_dialogue", src_var)
			if bool(norm_res.get("ok", false)):
				var raw_nodes: Dictionary = norm_res.get("nodes", {}) as Dictionary
				for k_var: Variant in raw_nodes.keys():
					var orig_id: String = String(k_var)
					var nd: Dictionary = (raw_nodes[k_var] as Dictionary).duplicate(true)
					var nxt: String = String(nd.get("next", ""))
					if not nxt.is_empty():
						nd["next"] = "norm_%s" % nxt
					var remapped_choices: Array[Dictionary] = []
					for c_var: Variant in (nd.get("choices", []) as Array):
						var c_dict: Dictionary = (c_var as Dictionary).duplicate(true)
						var c_nxt: String = String(c_dict.get("next", ""))
						if not c_nxt.is_empty():
							c_dict["next"] = "norm_%s" % c_nxt
						remapped_choices.append(c_dict)
					nd["choices"] = remapped_choices
					nodes["norm_%s" % orig_id] = nd
				var req_entry: StringName = StringName(req.get("entry_node", &""))
				var ctx: Dictionary = (req.get("context", {}) as Dictionary).duplicate(true)
				var resolved_entry: StringName = _dialogue.call("resolve_entry_node_for_context", norm_res, req_entry, ctx)
				if not resolved_entry.is_empty() and nodes.has("norm_%s" % String(resolved_entry)):
					norm_entry_key = "norm_%s" % String(resolved_entry)

	if norm_entry_key.is_empty() and npc_root != null and npc_root.has_method("get_next_dialogue_lines"):
		var lines: Array = npc_root.call("get_next_dialogue_lines")
		if not lines.is_empty():
			nodes["norm_fallback"] = {
				"lines": lines.duplicate(true),
				"next": "",
				"choices": [],
			}
			norm_entry_key = "norm_fallback"

	var title_txt: String = String(offer.get("title", "Tugas Khusus")).strip_edges()
	var desc_txt: String = String(offer.get("description", "")).strip_edges()
	var exp_days: int = maxi(1, int(offer.get("expiration_days", 2)))
	var is_comm: bool = int(offer.get("category", 5)) == 6
	var intro_line: String = ("Ada komisi khusus: \"%s\"." if is_comm else "Ada tugas khusus: \"%s\".") % title_txt
	var accept_label: String = "Terima Komisi Khusus" if is_comm else "Terima Permintaan Khusus"
	var offer_lines: Array[Dictionary] = [
		{"name": speaker, "text": intro_line},
	]
	if not desc_txt.is_empty():
		for chunk: String in _split_dialogue_chunks(desc_txt, 44):
			offer_lines.append({"name": speaker, "text": chunk})
	offer_lines.append({"name": speaker, "text": "Batas waktunya %d hari. Mau ambil?" % exp_days})

	var choices: Array[Dictionary] = [
		{
			"id": "special_accept",
			"label": accept_label,
			"next": "special_accept_reply",
			"outcome_id": "special_accept",
		},
		{
			"id": "special_decline",
			"label": "Tolak",
			"next": "special_decline_reply",
			"outcome_id": "special_decline",
		},
		{
			"id": "special_chat",
			"label": "Ngobrol Biasa",
			"next": norm_entry_key,
			"outcome_id": "special_chat",
		},
	]
	if norm_entry_key.is_empty():
		nodes["norm_chat_fallback"] = {
			"lines": [{"name": speaker, "text": "Baiklah, ngobrol santai dulu saja kalau begitu."}],
			"next": "",
			"choices": [],
		}
		choices[2]["next"] = "norm_chat_fallback"

	nodes["special_offer"] = {
		"lines": offer_lines,
		"next": "",
		"choices": choices,
	}
	var accept_text: String = "Sip! Tugas \"%s\" kukirim ke Jasa Warga. Batasnya %d hari ya." % [title_txt, exp_days]
	var accept_lines: Array[Dictionary] = []
	for chunk: String in _split_dialogue_chunks(accept_text, 44):
		accept_lines.append({"name": speaker, "text": chunk})

	var decline_lines: Array[Dictionary] = [
		{"name": speaker, "text": "Tidak apa-apa."},
		{"name": speaker, "text": "Kalau besok sempat, temui saya lagi ya."},
	]

	nodes["special_accept_reply"] = {
		"lines": accept_lines,
		"next": "",
		"choices": [],
	}
	nodes["special_decline_reply"] = {
		"lines": decline_lines,
		"next": "",
		"choices": [],
	}

	return {
		"schema_version": 1,
		"default_speaker": speaker,
		"entry_node": "special_offer",
		"nodes": nodes,
	}


func _on_dialogue_choice_selected(_choice_id: StringName, outcome_id: StringName, node_id: StringName) -> void:
	if node_id != &"special_offer" or _active_special_offer.is_empty() or GameState == null:
		return
	var npc_id: StringName = StringName(_active_special_offer.get("npc_id", &""))
	var req_id: StringName = StringName(_active_special_offer.get("request_id", &""))
	var region_id: StringName = StringName(_active_special_offer.get("region_id", &""))
	var speaker: String = String(_active_special_offer.get("speaker", "Warga"))
	if npc_id.is_empty() or req_id.is_empty():
		return

	if outcome_id == &"special_accept" and GameState.has_method("accept_special_offer_for_npc"):
		var res: Dictionary = GameState.call("accept_special_offer_for_npc", npc_id, req_id, region_id, true)
		if not bool(res.get("ok", false)) and _dialogue != null and _dialogue.has_method("override_node_lines"):
			_dialogue.call("override_node_lines", &"special_accept_reply", [
				{"name": speaker, "text": "Wah, sepertinya permintaan khusus"},
				{"name": speaker, "text": "hari ini sudah tidak tersedia lagi."},
			])
	elif outcome_id == &"special_decline" and GameState.has_method("decline_special_offer_for_npc"):
		GameState.call("decline_special_offer_for_npc", npc_id, req_id)


func _on_dialogue_conversation_completed(_last_node_id: StringName, _selected_outcomes: Array[StringName]) -> void:
	_active_special_offer = {}


func _split_dialogue_chunks(text: String, max_chars: int = 44) -> Array[String]:
	var clean: String = text.strip_edges()
	var out: Array[String] = []
	if clean.is_empty():
		return out
	var words: PackedStringArray = clean.split(" ", false)
	var current: String = ""
	for w: String in words:
		if current.is_empty():
			current = w
		elif current.length() + 1 + w.length() <= max_chars:
			current += " " + w
		else:
			out.append(current)
			current = w
	if not current.is_empty():
		out.append(current)
	return out
