class_name HotbarHud
extends CanvasLayer
## Persistent 6-slot bottom gameplay Hotbar HUD supporting quick selection and FOOD quick-use (GOAL 20B).

var _slots: Array[Node] = []

@onready var _root_ctrl: Control = $HotbarRoot
@onready var _world_drop_catcher: Control = get_node_or_null("HotbarRoot/WorldDropCatcher") as Control
@onready var _panel: NinePatchRect = $HotbarRoot/Panel
@onready var _slot_container: HBoxContainer = $HotbarRoot/Panel/SlotContainer


func _ready() -> void:
	layer = 2
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"gameplay_hud")

	if _root_ctrl != null:
		_root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _world_drop_catcher != null:
		_world_drop_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_world_drop_catcher.set_drag_forwarding(
			Callable(),
			Callable(self, "_can_drop_on_world"),
			Callable(self, "_drop_on_world")
		)
	if _panel != null:
		_panel.mouse_filter = Control.MOUSE_FILTER_STOP

	if _slot_container != null:
		_slot_container.add_theme_constant_override(&"separation", 2)
		_slots = _slot_container.get_children()
		for i: int in range(_slots.size()):
			var slot: Node = _slots[i]
			slot.set("container_type", GameState.ContainerType.HOTBAR)
			slot.set("slot_index", i)
			slot.set("focus_mode", Control.FOCUS_NONE)
			if slot.has_method("set_key_hint"):
				slot.set_key_hint(str(i + 1))
			if slot.has_signal("slot_clicked"):
				slot.slot_clicked.connect(_on_slot_clicked)
			if slot.has_signal("slot_dropped"):
				slot.slot_dropped.connect(_on_slot_dropped)

	GameState.hotbar_changed.connect(_on_hotbar_changed)
	GameState.hotbar_selection_changed.connect(_on_selection_changed)
	_refresh_slots()
	_refresh_selection()
	_sync_visibility()


func _process(_delta: float) -> void:
	_sync_visibility()


func _input(event: InputEvent) -> void:
	if not _is_hotbar_input_allowed():
		return

	for i: int in range(GameState.HOTBAR_SIZE):
		if event.is_action_pressed("hotbar_%d" % (i + 1)):
			GameState.set_selected_hotbar_index(i)
			get_viewport().set_input_as_handled()
			return

	if event.is_action_pressed("quick_use"):
		GameState.use_hotbar_slot(-1)
		get_viewport().set_input_as_handled()
		return

	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.pressed:
			if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				GameState.cycle_hotbar_selection(-1)
				get_viewport().set_input_as_handled()
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				GameState.cycle_hotbar_selection(1)
				get_viewport().set_input_as_handled()


func get_slot_count() -> int:
	return _slots.size()


func should_be_visible() -> bool:
	if not is_inside_tree() or get_tree() == null:
		return false
	if get_tree().paused:
		return false
	if GameState.is_modal_open() or GameState.is_waiter_minigame_active():
		return false
	if SceneTransition.is_transitioning():
		return false
	return true


func _is_hotbar_input_allowed() -> bool:
	return visible and should_be_visible()


func _sync_visibility() -> void:
	var target_visible: bool = should_be_visible()
	if visible != target_visible:
		visible = target_visible
	if not visible and _world_drop_catcher != null:
		_world_drop_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _notification(what: int) -> void:
	if what == NOTIFICATION_DRAG_BEGIN:
		if _world_drop_catcher != null and _is_hotbar_input_allowed():
			var drag_data: Variant = get_viewport().gui_get_drag_data()
			if drag_data is Dictionary and StringName((drag_data as Dictionary).get("source_type", &"")) == &"hotbar":
				_world_drop_catcher.mouse_filter = Control.MOUSE_FILTER_PASS
	elif what == NOTIFICATION_DRAG_END:
		if _world_drop_catcher != null:
			_world_drop_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _can_drop_on_world(_at_position: Vector2, data: Variant) -> bool:
	if not _is_hotbar_input_allowed():
		return false
	if not (data is Dictionary):
		return false
	var payload: Dictionary = data as Dictionary
	return StringName(payload.get("source_type", &"")) == &"hotbar" and int(payload.get("slot_index", -1)) >= 0


func _drop_on_world(at_position: Vector2, data: Variant) -> void:
	if _world_drop_catcher != null:
		_world_drop_catcher.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not _can_drop_on_world(at_position, data):
		return
	var payload: Dictionary = data as Dictionary
	var slot_index: int = int(payload.get("slot_index", -1))
	var world_pos: Vector2 = get_viewport().get_canvas_transform().affine_inverse() * at_position
	attempt_world_gift_drop(world_pos, slot_index)


## Evaluates a world-space gift drop at `world_pos` reusing existing InteractionDetector range.
func attempt_world_gift_drop(world_pos: Vector2, slot_index: int) -> Dictionary:
	if not _is_hotbar_input_allowed():
		return {"ok": false, "reason": "blocked"}
	var target_npc: Node2D = _find_npc_at_world_pos(world_pos)
	if target_npc == null:
		return {"ok": false, "reason": "no_npc"}
	if not _is_npc_in_interaction_range(target_npc):
		# Out of range: do nothing, preserve item and allowance, and show zero feedback.
		return {"ok": false, "reason": "out_of_range"}

	if GameState.has_method("try_turn_in_service_item_via_hotbar"):
		var quest_res: Dictionary = GameState.call("try_turn_in_service_item_via_hotbar", target_npc, slot_index)
		if bool(quest_res.get("ok", false)):
			var q_player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
			if q_player != null and target_npc.has_method("face_toward"):
				target_npc.call("face_toward", q_player.global_position)
			var q_speaker: String = "Warga"
			var q_prof: Variant = target_npc.get("profile")
			if q_prof != null and not String(q_prof.get("display_name")).is_empty():
				q_speaker = String(q_prof.get("display_name"))
			var thank_you_line: String = String(quest_res.get("thank_you_line", "Terima kasih atas bantuannya!"))
			_show_npc_dialogue_line(target_npc, q_speaker, thank_you_line, true)
			return quest_res

	var res: Dictionary = GameState.validate_and_deliver_hotbar_gift(target_npc, slot_index)
	var player: Node2D = get_tree().get_first_node_in_group(&"player") as Node2D
	var monologue: String = String(res.get("monologue", ""))
	if not monologue.is_empty():
		_show_npc_dialogue_line(target_npc, "MC", monologue, false)
		return res
	if bool(res.get("ok", false)):
		if player != null and target_npc.has_method("face_toward"):
			target_npc.call("face_toward", player.global_position)
		var speaker: String = "Warga"
		var prof: Variant = target_npc.get("profile")
		if prof != null and not String(prof.get("display_name")).is_empty():
			speaker = String(prof.get("display_name"))
		var npc_line: String = String(res.get("npc_response", ""))
		if not npc_line.is_empty():
			_show_npc_dialogue_line(target_npc, speaker, npc_line, true)
	return res


func _find_npc_at_world_pos(world_pos: Vector2) -> Node2D:
	if get_tree() == null:
		return null
	var best: Node2D = null
	var best_dist: float = INF
	var candidates: Array[Node] = []
	candidates.append_array(get_tree().get_nodes_in_group(&"living_npcs"))
	candidates.append_array(get_tree().get_nodes_in_group(&"ambient_npcs"))
	for node: Node in candidates:
		var npc: Node2D = node as Node2D
		if npc == null or not is_instance_valid(npc) or npc.is_queued_for_deletion():
			continue
		var hit_rect: Rect2 = Rect2(npc.global_position + Vector2(-14.0, -28.0), Vector2(28.0, 34.0))
		if hit_rect.has_point(world_pos):
			var d: float = npc.global_position.distance_squared_to(world_pos)
			if d < best_dist:
				best_dist = d
				best = npc
	return best


func _is_npc_in_interaction_range(npc: Node2D) -> bool:
	var player: Node = get_tree().get_first_node_in_group(&"player")
	if player == null:
		return false
	var detector: Node = player.get_node_or_null("InteractionDetector")
	var interactable: Node = npc.get_node_or_null("DialogueInteractable")
	if detector == null or interactable == null:
		return false
	if detector.has_method("is_interactable_in_range"):
		return bool(detector.call("is_interactable_in_range", interactable))
	return false


func _show_npc_dialogue_line(npc: Node2D, speaker: String, text: String, show_thread: bool) -> void:
	if npc.has_method("present_gift_dialogue"):
		npc.call("present_gift_dialogue", speaker, text, show_thread)
		return
	var dlg: Node = npc.get_node_or_null("dialogue")
	if dlg == null:
		return
	if dlg.has_method("clear_thread_context"):
		dlg.call("clear_thread_context")
	if dlg.has_method("start_lines"):
		dlg.call("start_lines", [{"name": speaker, "text": text}])


func _on_hotbar_changed() -> void:
	_refresh_slots()
	_refresh_selection()


func _on_selection_changed(_index: int) -> void:
	_refresh_selection()


func _on_slot_clicked(_container: GameState.ContainerType, slot_index: int, button_index: int, _shift_pressed: bool) -> void:
	if not _is_hotbar_input_allowed():
		return
	if button_index == MOUSE_BUTTON_LEFT:
		GameState.set_selected_hotbar_index(slot_index)
	elif button_index == MOUSE_BUTTON_RIGHT:
		GameState.set_selected_hotbar_index(slot_index)
		GameState.use_hotbar_slot(slot_index)


func _on_slot_dropped(target_container: GameState.ContainerType, target_index: int, payload: Dictionary) -> void:
	if not _is_hotbar_input_allowed():
		return
	if target_container != GameState.ContainerType.HOTBAR:
		return
	var src_type: StringName = StringName(payload.get("source_type", &""))
	if src_type != &"hotbar":
		return
	var src_index: int = int(payload.get("slot_index", -1))
	if src_index < 0:
		return
	var res: Dictionary = GameState.transfer_slot(
		GameState.ContainerType.HOTBAR,
		src_index,
		GameState.ContainerType.HOTBAR,
		target_index
	)
	if bool(res.get("ok", false)):
		GameState.set_selected_hotbar_index(target_index)


func _refresh_slots() -> void:
	var slots_data: Array[Dictionary] = GameState.get_hotbar_slots()
	for i: int in range(mini(slots_data.size(), _slots.size())):
		if _slots[i].has_method("update_slot"):
			_slots[i].update_slot(slots_data[i])


func _refresh_selection() -> void:
	var selected: int = GameState.get_selected_hotbar_index()
	for i: int in range(_slots.size()):
		if _slots[i].has_method("set_selected"):
			_slots[i].set_selected(i == selected)
