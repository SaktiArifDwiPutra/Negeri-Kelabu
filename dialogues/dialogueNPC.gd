extends CanvasLayer

signal dialogue_finished
signal choice_selected(choice_id: StringName, outcome_id: StringName, node_id: StringName)
signal conversation_completed(last_node_id: StringName, selected_outcomes: Array[StringName])

const DEFAULT_SPEAKER: String = "Warga"
const MAX_AUTO_NODE_HOPS: int = 32
const ThreadIndicatorScript := preload("res://scripts/thread_indicator_widget.gd")

@export_file("*.json") var d_file

var dialogue: Array = []
var current_dialogue_id: int = 0
var d_active: bool = false

var _conversation_nodes: Dictionary = {}
var _current_node_id: StringName = &""
var _current_node_data: Dictionary = {}
var _selected_outcomes: Array[StringName] = []
var _choice_buttons: Array[Button] = []
var _owns_tree_pause: bool = false
var _last_validated_error: String = ""
var _thread_npc_id: StringName = &""
var _pending_thread_npc_id: StringName = &""

@onready var _nine_patch: NinePatchRect = $NinePatchRect
@onready var _name_label: RichTextLabel = $NinePatchRect/name
@onready var _chat_label: RichTextLabel = $NinePatchRect/chat
@onready var _cooldown_timer: Timer = $Timer
@onready var _choice_container: VBoxContainer = get_node_or_null("ChoiceContainer") as VBoxContainer
@onready var _thread_indicator: TextureRect = get_node_or_null("ThreadIndicator") as TextureRect


func _ready() -> void:
	# Keep dialogue input responsive while SceneTree is paused.
	process_mode = Node.PROCESS_MODE_ALWAYS
	if _nine_patch != null:
		_nine_patch.visible = false
	clear_thread_context()
	_clear_choice_buttons()


func _exit_tree() -> void:
	if Engine.is_editor_hint():
		return
	var gs: Node = _get_game_state()
	if gs != null and gs.has_method("unregister_active_dialogue"):
		gs.call("unregister_active_dialogue", self)
	_release_pause_if_owned()


## Backward-compatible entry point reading `d_file` (supports both legacy linear JSON arrays and node-graph dictionaries).
func start() -> void:
	if str(d_file).is_empty():
		push_warning("dialogueNPC: d_file is empty.")
		return
	start_conversation(str(d_file))


## Backward-compatible entry point accepting an Array of `{ "name": String, "text": String }`.
func start_lines(lines: Array) -> void:
	if lines.is_empty():
		return
	start_conversation(lines)


## Starts either an Automatic or Semi-Interactive conversation from a JSON file path or pre-parsed data.
## `context` supports `{ "scene_path": String, "anchor_id": StringName/String, "day_phase": String/int }`.
func start_conversation(source: Variant, entry_node_id: StringName = &"", context: Dictionary = {}) -> bool:
	if context.has("thread_npc_id"):
		_thread_npc_id = StringName(context.get("thread_npc_id", &""))
	else:
		_thread_npc_id = _pending_thread_npc_id
	_pending_thread_npc_id = &""

	if not _can_start_dialogue():
		_thread_npc_id = &""
		return false

	_last_validated_error = ""
	var parsed_res: Variant = _load_raw_source(source)
	var normalized: Dictionary = validate_and_normalize_dialogue(parsed_res)
	if not bool(normalized.get("ok", false)):
		push_warning("dialogueNPC: invalid dialogue data (%s)." % String(normalized.get("error", "unknown error")))
		return false

	_conversation_nodes = normalized.get("nodes", {}) as Dictionary
	var resolved_entry: StringName = _resolve_entry_node(normalized, entry_node_id, context)
	if resolved_entry == &"" or not _conversation_nodes.has(String(resolved_entry)):
		push_warning("dialogueNPC: resolved entry node '%s' missing." % String(resolved_entry))
		_conversation_nodes.clear()
		return false

	_selected_outcomes.clear()
	_clear_choice_buttons()
	d_active = true
	if _cooldown_timer != null and not _cooldown_timer.is_stopped():
		_cooldown_timer.stop()

	var gs: Node = _get_game_state()
	if gs != null and gs.has_method("register_active_dialogue"):
		gs.call("register_active_dialogue", self)

	if get_tree() != null and not get_tree().paused:
		_owns_tree_pause = true
		get_tree().paused = true

	if _nine_patch != null:
		_nine_patch.visible = true
	refresh_thread_indicator()

	if not _enter_node(resolved_entry):
		force_close()
		return false
	return true


## Parses and returns legacy linear Array lines when `d_file` is valid; returns `[]` cleanly on invalid JSON.
func load_dialogue() -> Array:
	var raw: Variant = _load_raw_source(str(d_file))
	var normalized: Dictionary = validate_and_normalize_dialogue(raw)
	if not bool(normalized.get("ok", false)):
		return []
	var nodes: Dictionary = normalized.get("nodes", {}) as Dictionary
	var entry_id: String = String(normalized.get("entry_node", "start"))
	var entry_node: Dictionary = nodes.get(entry_id, {}) as Dictionary
	return (entry_node.get("lines", []) as Array).duplicate(true)


## Validates and normalizes either a linear Array or a Semi-Interactive Dictionary schema.
## Returns `{ "ok": bool, "error": String, "entry_node": String, "entry_rules": Array, "nodes": Dictionary }`.
func validate_and_normalize_dialogue(raw_data: Variant) -> Dictionary:
	if raw_data == null:
		var reason: String = _last_validated_error if not _last_validated_error.is_empty() else "null_or_unreadable_json"
		return _validation_fail(reason)
	_last_validated_error = ""

	if raw_data is Array:
		var linear_lines: Array[Dictionary] = _validate_line_array(raw_data as Array, DEFAULT_SPEAKER)
		if linear_lines.is_empty():
			return _validation_fail("empty_or_invalid_linear_array")
		return {
			"ok": true,
			"error": "",
			"default_speaker": DEFAULT_SPEAKER,
			"entry_node": "start",
			"entry_rules": [],
			"nodes": {
				"start": {
					"lines": linear_lines,
					"next": "",
					"choices": [],
				}
			},
		}

	if not (raw_data is Dictionary):
		return _validation_fail("root_must_be_array_or_dictionary")

	var root_dict: Dictionary = raw_data as Dictionary
	var default_speaker: String = String(root_dict.get("default_speaker", DEFAULT_SPEAKER)).strip_edges()
	if default_speaker.is_empty():
		default_speaker = DEFAULT_SPEAKER

	var raw_nodes_val: Variant = root_dict.get("nodes", null)
	if not (raw_nodes_val is Dictionary) or (raw_nodes_val as Dictionary).is_empty():
		return _validation_fail("missing_or_empty_nodes_dictionary")

	var raw_nodes: Dictionary = raw_nodes_val as Dictionary
	var normalized_nodes: Dictionary = {}

	for key_var in raw_nodes.keys():
		var node_id: String = String(key_var).strip_edges()
		if node_id.is_empty():
			return _validation_fail("empty_node_id")
		var node_val: Variant = raw_nodes[key_var]
		if not (node_val is Dictionary):
			return _validation_fail("node '%s' is not a Dictionary" % node_id)
		var node_dict: Dictionary = node_val as Dictionary
		var node_speaker: String = String(node_dict.get("speaker", default_speaker)).strip_edges()
		if node_speaker.is_empty():
			node_speaker = default_speaker

		var raw_lines_val: Variant = node_dict.get("lines", [])
		if not (raw_lines_val is Array):
			return _validation_fail("node '%s' lines is not an Array" % node_id)
		var norm_lines: Array[Dictionary] = _validate_line_array(raw_lines_val as Array, node_speaker)
		if (raw_lines_val as Array).size() > 0 and norm_lines.size() != (raw_lines_val as Array).size():
			return _validation_fail("node '%s' contains malformed line entry" % node_id)

		var next_id: String = String(node_dict.get("next", "")).strip_edges()
		if not next_id.is_empty() and not raw_nodes.has(next_id):
			return _validation_fail("node '%s' references missing next '%s'" % [node_id, next_id])

		var raw_choices_val: Variant = node_dict.get("choices", [])
		if not (raw_choices_val is Array):
			return _validation_fail("node '%s' choices is not an Array" % node_id)
		var norm_choices: Array[Dictionary] = []
		for c_idx in range((raw_choices_val as Array).size()):
			var c_val: Variant = (raw_choices_val as Array)[c_idx]
			if not (c_val is Dictionary):
				return _validation_fail("node '%s' choice %d is not a Dictionary" % [node_id, c_idx])
			var c_dict: Dictionary = c_val as Dictionary
			var label: String = String(c_dict.get("label", "")).strip_edges()
			if label.is_empty():
				return _validation_fail("node '%s' choice %d missing label" % [node_id, c_idx])
			var c_next: String = String(c_dict.get("next", "")).strip_edges()
			if not c_next.is_empty() and not raw_nodes.has(c_next):
				return _validation_fail("node '%s' choice '%s' references missing next '%s'" % [node_id, label, c_next])
			var c_id: String = String(c_dict.get("id", "choice_%d" % c_idx)).strip_edges()
			if c_id.is_empty():
				c_id = "choice_%d" % c_idx
			var outcome_id: String = String(c_dict.get("outcome_id", "")).strip_edges()
			norm_choices.append({
				"id": c_id,
				"label": label,
				"next": c_next,
				"outcome_id": outcome_id,
			})

		if norm_lines.is_empty() and norm_choices.is_empty():
			return _validation_fail("node '%s' has neither lines nor choices" % node_id)

		normalized_nodes[node_id] = {
			"lines": norm_lines,
			"next": next_id,
			"choices": norm_choices,
		}

	# Detect cycles in automatic `next` chains (interactive choices may intentionally branch freely without infinite loops).
	for start_id in normalized_nodes.keys():
		var visited: Dictionary = {}
		var cursor: String = String(start_id)
		while not cursor.is_empty():
			if visited.has(cursor):
				return _validation_fail("circular automatic 'next' chain involving '%s'" % cursor)
			visited[cursor] = true
			var nd: Dictionary = normalized_nodes[cursor] as Dictionary
			if not (nd.get("choices", []) as Array).is_empty():
				break
			cursor = String(nd.get("next", ""))

	var entry_node: String = String(root_dict.get("entry_node", "")).strip_edges()
	if entry_node.is_empty():
		entry_node = "start" if normalized_nodes.has("start") else String(normalized_nodes.keys()[0])
	if not normalized_nodes.has(entry_node):
		return _validation_fail("entry_node '%s' missing in nodes" % entry_node)

	var norm_rules: Array[Dictionary] = []
	var raw_rules_val: Variant = root_dict.get("entry_rules", [])
	if raw_rules_val != null:
		if not (raw_rules_val is Array):
			return _validation_fail("entry_rules is not an Array")
		for r_val in (raw_rules_val as Array):
			if not (r_val is Dictionary):
				return _validation_fail("entry_rule item is not a Dictionary")
			var r_dict: Dictionary = r_val as Dictionary
			var target_node: String = String(r_dict.get("node", "")).strip_edges()
			if target_node.is_empty() or not normalized_nodes.has(target_node):
				return _validation_fail("entry_rule references missing node '%s'" % target_node)
			norm_rules.append(r_dict.duplicate(true))

	return {
		"ok": true,
		"error": "",
		"default_speaker": default_speaker,
		"entry_node": entry_node,
		"entry_rules": norm_rules,
		"nodes": normalized_nodes,
	}


func get_last_validation_error() -> String:
	return _last_validated_error


func is_dialogue_open() -> bool:
	return d_active and _nine_patch != null and _nine_patch.visible


func are_choices_visible() -> bool:
	return _choice_container != null and _choice_container.visible and not _choice_buttons.is_empty()


func get_current_node_id() -> StringName:
	return _current_node_id


func get_selected_outcomes() -> Array[StringName]:
	return _selected_outcomes.duplicate()


func resolve_entry_node_for_context(norm_data: Dictionary, requested_entry: StringName = &"", context: Dictionary = {}) -> StringName:
	return _resolve_entry_node(norm_data, requested_entry, context)


func override_node_lines(node_id: StringName, lines: Array) -> void:
	var key: String = String(node_id)
	if not _conversation_nodes.has(key):
		return
	var node_dict: Dictionary = (_conversation_nodes[key] as Dictionary).duplicate(true)
	var fallback_speaker: String = String(node_dict.get("speaker", DEFAULT_SPEAKER))
	var norm_lines: Array[Dictionary] = _validate_line_array(lines, fallback_speaker)
	if norm_lines.is_empty():
		return
	node_dict["lines"] = norm_lines
	_conversation_nodes[key] = node_dict


## Immediately terminates any active dialogue safely (used by SceneTransition / modal cleanup).
func force_close() -> void:
	if _cooldown_timer != null and not _cooldown_timer.is_stopped():
		_cooldown_timer.stop()
	_clear_choice_buttons()
	if _nine_patch != null:
		_nine_patch.visible = false
	clear_thread_context()
	dialogue.clear()
	_conversation_nodes.clear()
	_current_node_data.clear()
	_current_node_id = &""
	current_dialogue_id = 0
	var was_active: bool = d_active
	d_active = false
	var gs: Node = _get_game_state()
	if gs != null and gs.has_method("unregister_active_dialogue"):
		gs.call("unregister_active_dialogue", self)
	_release_pause_if_owned()
	if was_active:
		dialogue_finished.emit()


func _input(event: InputEvent) -> void:
	if not is_dialogue_open():
		return

	if are_choices_visible():
		if event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and _is_pos_inside_choice_buttons(mb.position):
				return
			# Background clicks never dismiss dialogue or auto-pick a choice.
			get_viewport().set_input_as_handled()
			return

		if event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
			_move_choice_focus(-1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
			_move_choice_focus(1)
			get_viewport().set_input_as_handled()
			return
		if event.is_action_pressed("ui_accept"):
			_activate_focused_choice()
			get_viewport().set_input_as_handled()
			return
		if event is InputEventKey:
			get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		next_script()
		get_viewport().set_input_as_handled()
		return

	# Prevent movement/inventory/interact keys from leaking behind active automatic dialogue.
	if event is InputEventKey:
		get_viewport().set_input_as_handled()


func next_script() -> void:
	if not d_active or are_choices_visible():
		return

	current_dialogue_id += 1
	if current_dialogue_id >= dialogue.size():
		var choices: Array = _current_node_data.get("choices", []) as Array
		if not choices.is_empty():
			_show_choices(choices)
			return

		var next_id: String = String(_current_node_data.get("next", ""))
		if not next_id.is_empty():
			if _enter_node(StringName(next_id)):
				return

		_finish_conversation()
		return

	_display_current_line()


func _on_timer_timeout() -> void:
	d_active = false


func _enter_node(node_id: StringName) -> bool:
	var hops: int = 0
	var cursor: StringName = node_id
	while cursor != &"" and hops < MAX_AUTO_NODE_HOPS:
		hops += 1
		var key: String = String(cursor)
		if not _conversation_nodes.has(key):
			push_warning("dialogueNPC: missing node '%s'." % key)
			return false
		_current_node_id = cursor
		_current_node_data = _conversation_nodes[key] as Dictionary
		dialogue = (_current_node_data.get("lines", []) as Array).duplicate(true)
		current_dialogue_id = 0
		_clear_choice_buttons()

		if not dialogue.is_empty():
			_display_current_line()
			return true

		var choices: Array = _current_node_data.get("choices", []) as Array
		if not choices.is_empty():
			_show_choices(choices)
			return true

		var next_id: String = String(_current_node_data.get("next", ""))
		if next_id.is_empty():
			_finish_conversation()
			return true
		cursor = StringName(next_id)

	push_warning("dialogueNPC: exceeded max automatic node hops from '%s'." % String(node_id))
	return false


func _display_current_line() -> void:
	if current_dialogue_id < 0 or current_dialogue_id >= dialogue.size():
		return
	var line_dict: Dictionary = dialogue[current_dialogue_id] as Dictionary
	if _name_label != null:
		_name_label.text = String(line_dict.get("name", DEFAULT_SPEAKER))
	if _chat_label != null:
		_chat_label.text = String(line_dict.get("text", ""))


func _show_choices(choices: Array) -> void:
	_clear_choice_buttons()
	if _choice_container == null or choices.is_empty():
		return

	_choice_container.visible = true
	for i in range(choices.size()):
		var c_dict: Dictionary = choices[i] as Dictionary
		var btn: Button = _create_choice_button(i, c_dict)
		_choice_container.add_child(btn)
		_choice_buttons.append(btn)

	# Configure explicit neighbor wiring for deterministic keyboard focus navigation.
	for i in range(_choice_buttons.size()):
		var prev_idx: int = (i - 1 + _choice_buttons.size()) % _choice_buttons.size()
		var next_idx: int = (i + 1) % _choice_buttons.size()
		_choice_buttons[i].focus_neighbor_top = _choice_buttons[prev_idx].get_path()
		_choice_buttons[i].focus_neighbor_bottom = _choice_buttons[next_idx].get_path()

	if not _choice_buttons.is_empty():
		_choice_buttons[0].grab_focus()


func _create_choice_button(index: int, choice_dict: Dictionary) -> Button:
	var btn := Button.new()
	btn.name = "ChoiceButton_%d" % index
	btn.text = String(choice_dict.get("label", "..."))
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.focus_mode = Control.FOCUS_ALL
	btn.mouse_filter = Control.MOUSE_FILTER_STOP
	btn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.add_theme_font_size_override(&"font_size", 9)
	btn.add_theme_color_override(&"font_color", Color(0.08, 0.09, 0.12, 1.0))
	btn.add_theme_color_override(&"font_focus_color", Color(0.08, 0.09, 0.12, 1.0))
	btn.add_theme_color_override(&"font_hover_color", Color(0.08, 0.09, 0.12, 1.0))
	btn.add_theme_color_override(&"font_pressed_color", Color(0.08, 0.09, 0.12, 1.0))

	var normal_sb := StyleBoxFlat.new()
	normal_sb.bg_color = Color("#dcd2c0")
	normal_sb.border_color = Color("#141720")
	normal_sb.set_border_width_all(1)
	normal_sb.set_content_margin_all(4)
	btn.add_theme_stylebox_override(&"normal", normal_sb)

	var focus_sb := StyleBoxFlat.new()
	focus_sb.bg_color = Color("#fff1c2")
	focus_sb.border_color = Color("#7a4414")
	focus_sb.set_border_width_all(2)
	focus_sb.set_content_margin_all(3)
	btn.add_theme_stylebox_override(&"hover", focus_sb)
	btn.add_theme_stylebox_override(&"focus", focus_sb)
	btn.add_theme_stylebox_override(&"pressed", focus_sb)

	btn.pressed.connect(_on_choice_pressed.bind(index))
	return btn


func _on_choice_pressed(index: int) -> void:
	if not d_active or not are_choices_visible():
		return
	var choices: Array = _current_node_data.get("choices", []) as Array
	if index < 0 or index >= choices.size():
		return

	var chosen: Dictionary = choices[index] as Dictionary
	var choice_id: StringName = StringName(chosen.get("id", "choice_%d" % index))
	var outcome_id: StringName = StringName(chosen.get("outcome_id", ""))
	var next_id: String = String(chosen.get("next", ""))
	var from_node: StringName = _current_node_id

	if outcome_id != &"":
		_selected_outcomes.append(outcome_id)

	_clear_choice_buttons()
	choice_selected.emit(choice_id, outcome_id, from_node)

	if next_id.is_empty():
		_finish_conversation()
		return

	if not _enter_node(StringName(next_id)):
		_finish_conversation()


func _finish_conversation() -> void:
	var finished_node: StringName = _current_node_id
	var outcomes_copy: Array[StringName] = _selected_outcomes.duplicate()
	_clear_choice_buttons()
	if _nine_patch != null:
		_nine_patch.visible = false
	clear_thread_context()
	_conversation_nodes.clear()
	_current_node_data.clear()

	var gs: Node = _get_game_state()
	if gs != null and gs.has_method("unregister_active_dialogue"):
		gs.call("unregister_active_dialogue", self)

	_release_pause_if_owned()

	if _cooldown_timer != null:
		_cooldown_timer.start()
	else:
		d_active = false

	conversation_completed.emit(finished_node, outcomes_copy)
	dialogue_finished.emit()


func _clear_choice_buttons() -> void:
	for btn in _choice_buttons:
		if is_instance_valid(btn):
			if btn.get_parent() != null:
				btn.get_parent().remove_child(btn)
			btn.queue_free()
	_choice_buttons.clear()
	if _choice_container != null:
		for child in _choice_container.get_children():
			_choice_container.remove_child(child)
			child.queue_free()
		_choice_container.visible = false


func _move_choice_focus(delta: int) -> void:
	if _choice_buttons.is_empty():
		return
	var cur_idx: int = _get_focused_choice_index()
	if cur_idx < 0:
		cur_idx = 0
	else:
		cur_idx = (cur_idx + delta + _choice_buttons.size()) % _choice_buttons.size()
	_choice_buttons[cur_idx].grab_focus()


func _activate_focused_choice() -> void:
	if _choice_buttons.is_empty():
		return
	var cur_idx: int = _get_focused_choice_index()
	if cur_idx < 0:
		cur_idx = 0
		_choice_buttons[0].grab_focus()
		return
	_on_choice_pressed(cur_idx)


func _get_focused_choice_index() -> int:
	if get_viewport() == null:
		return -1
	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	for i in range(_choice_buttons.size()):
		if _choice_buttons[i] == focus_owner:
			return i
	return -1


func _is_pos_inside_choice_buttons(pos: Vector2) -> bool:
	for btn in _choice_buttons:
		if is_instance_valid(btn) and btn.visible and btn.get_global_rect().has_point(pos):
			return true
	return false


func _can_start_dialogue() -> bool:
	if d_active:
		return false
	var st: Node = _get_scene_transition()
	if st != null and bool(st.call("is_transitioning")):
		return false
	var gs: Node = _get_game_state()
	if gs != null and bool(gs.call("is_modal_open")):
		return false
	if get_tree() != null and get_tree().paused:
		return false
	return true


func _release_pause_if_owned() -> void:
	if not _owns_tree_pause:
		return
	_owns_tree_pause = false
	if get_tree() == null:
		return
	var gs: Node = _get_game_state()
	if gs != null and bool(gs.call("has_non_dialogue_modal_open")):
		return
	get_tree().paused = false


func _load_raw_source(source: Variant) -> Variant:
	if source is Array or source is Dictionary:
		return source
	if not (source is String):
		return null
	var path: String = String(source)
	if path.is_empty() or not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var text: String = f.get_as_text()
	var json := JSON.new()
	var err: Error = json.parse(text)
	if err != OK:
		_last_validated_error = "JSON parse error line %d: %s" % [json.get_error_line(), json.get_error_message()]
		return null
	return json.data


func _validate_line_array(arr: Array, fallback_speaker: String) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for item in arr:
		if not (item is Dictionary):
			return []
		var d: Dictionary = item as Dictionary
		var text: String = String(d.get("text", "")).strip_edges()
		if text.is_empty():
			return []
		var speaker: String = String(d.get("name", fallback_speaker)).strip_edges()
		if speaker.is_empty():
			speaker = fallback_speaker
		out.append({
			"name": speaker,
			"text": text,
		})
	return out


func _resolve_entry_node(normalized: Dictionary, explicit_entry: StringName, context: Dictionary) -> StringName:
	if explicit_entry != &"":
		return explicit_entry
	var rules: Array = normalized.get("entry_rules", []) as Array
	for rule_var in rules:
		var rule: Dictionary = rule_var as Dictionary
		if _rule_matches_context(rule, context):
			return StringName(rule.get("node", ""))
	return StringName(normalized.get("entry_node", "start"))


func _rule_matches_context(rule: Dictionary, context: Dictionary) -> bool:
	if rule.has("scene_path"):
		var want_scene: String = String(rule.get("scene_path", ""))
		var got_scene: String = String(context.get("scene_path", ""))
		if got_scene.is_empty() or (got_scene != want_scene and not got_scene.ends_with(want_scene)):
			return false
	if rule.has("anchor_id"):
		var want_anchor: String = String(rule.get("anchor_id", "")).to_lower()
		var got_anchor: String = String(context.get("anchor_id", "")).to_lower()
		if got_anchor != want_anchor:
			return false
	if rule.has("day_phase"):
		var want_phase: String = String(rule.get("day_phase", "")).to_upper()
		var got_phase: String = String(context.get("day_phase", "")).to_upper()
		if got_phase != want_phase:
			return false
	if rule.has("min_tier"):
		var got_tier: int = int(context.get("relationship_tier", 0))
		if got_tier < int(rule.get("min_tier", 0)):
			return false
	if rule.has("max_tier"):
		var got_tier_max: int = int(context.get("relationship_tier", 0))
		if got_tier_max > int(rule.get("max_tier", 999)):
			return false
	return true


func set_thread_context(npc_id: StringName) -> void:
	_pending_thread_npc_id = npc_id
	_thread_npc_id = npc_id


func clear_thread_context() -> void:
	_pending_thread_npc_id = &""
	_thread_npc_id = &""
	if _thread_indicator != null and _thread_indicator.has_method("clear_indicator"):
		_thread_indicator.call("clear_indicator")


func refresh_thread_indicator() -> void:
	if _thread_indicator == null:
		return
	if _thread_npc_id.is_empty():
		if _thread_indicator.has_method("clear_indicator"):
			_thread_indicator.call("clear_indicator")
		return
	var gs: Node = _get_game_state()
	if gs == null or not gs.has_method("get_relationship"):
		if _thread_indicator.has_method("clear_indicator"):
			_thread_indicator.call("clear_indicator")
		return
	var rel: Dictionary = gs.call("get_relationship", _thread_npc_id)
	if _thread_indicator.has_method("apply_relationship"):
		_thread_indicator.call("apply_relationship", rel, true)


func _validation_fail(reason: String) -> Dictionary:
	_last_validated_error = reason
	return {
		"ok": false,
		"error": reason,
		"default_speaker": DEFAULT_SPEAKER,
		"entry_node": "",
		"entry_rules": [],
		"nodes": {},
	}


func _get_game_state() -> Node:
	if get_tree() == null or get_tree().root == null:
		return null
	return get_tree().root.get_node_or_null("GameState")


func _get_scene_transition() -> Node:
	if get_tree() == null or get_tree().root == null:
		return null
	return get_tree().root.get_node_or_null("SceneTransition")
