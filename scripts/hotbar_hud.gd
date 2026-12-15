class_name HotbarHud
extends CanvasLayer
## Persistent 6-slot bottom gameplay Hotbar HUD supporting quick selection and FOOD quick-use (GOAL 20B).

var _slots: Array[Node] = []

@onready var _root_ctrl: Control = $HotbarRoot
@onready var _panel: NinePatchRect = $HotbarRoot/Panel
@onready var _slot_container: HBoxContainer = $HotbarRoot/Panel/SlotContainer


func _ready() -> void:
	layer = 2
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"gameplay_hud")

	if _root_ctrl != null:
		_root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
