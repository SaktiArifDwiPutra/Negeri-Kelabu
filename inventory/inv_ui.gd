extends Control
## Persistent Harvest Moon-inspired Backpack & Equipment overlay and pickup toast HUD (GOAL 10 & Revamp).

const TOAST_NORMAL_COLOR: Color = Color(0.12, 0.14, 0.16, 1.0)
const TOAST_WARNING_COLOR: Color = Color(0.78, 0.12, 0.12, 1.0)
const DEFAULT_HINT_TITLE: String = "Backpack"
const DEFAULT_HINT_DESC: String = "Select an item to inspect details."
const DEFAULT_PREVIEW_FRAMES_PATHS: Array[String] = [
	"res://arts/characters/NPC/animations/Idle/south/frame_000.png",
	"res://arts/characters/NPC/animations/Idle/south/frame_001.png",
	"res://arts/characters/NPC/animations/Idle/south/frame_002.png",
	"res://arts/characters/NPC/animations/Idle/south/frame_003.png",
]

var is_open: bool = false
var _owns_tree_pause: bool = false
var _selected_source: StringName = &""
var _selected_index: int = -1
var _slots: Array[Node] = []
var _hud_visibility_snapshot: Dictionary = {}
var _preview_frames_cache: Dictionary = {}

@onready var _backdrop_root: Control = $BackpackRoot
@onready var _panel: Control = $BackpackRoot/Panel
@onready var _close_button: Button = $BackpackRoot/Panel/CloseButton
@onready var _character_pane: Control = $BackpackRoot/Panel/CharacterPane
@onready var _preview_sprite: AnimatedSprite2D = $BackpackRoot/Panel/CharacterPane/PreviewFrame/PreviewSprite
@onready var _body_equip_slot: Control = $BackpackRoot/Panel/CharacterPane/BodyEquipSlot
@onready var _equipped_name_label: Label = $BackpackRoot/Panel/CharacterPane/EquippedNameLabel
@onready var _backpack_card: Control = $BackpackRoot/Panel/BackpackCard
@onready var _backpack_header: Label = $BackpackRoot/Panel/BackpackCard/BackpackHeader
@onready var _grid: GridContainer = $BackpackRoot/Panel/BackpackCard/GridContainer
@onready var _detail_panel: Control = $BackpackRoot/Panel/DetailPanel
@onready var _detail_icon: TextureRect = $BackpackRoot/Panel/DetailPanel/DetailVBox/DetailTopRow/DetailIcon
@onready var _item_name_label: Label = $BackpackRoot/Panel/DetailPanel/DetailVBox/DetailTopRow/ItemNameLabel
@onready var _item_desc_label: Label = $BackpackRoot/Panel/DetailPanel/DetailVBox/ItemDescLabel
@onready var _eat_button: Button = $BackpackRoot/Panel/DetailPanel/DetailVBox/DetailTopRow/EatButton
@onready var _pickup_toast: NinePatchRect = $PickupToast
@onready var _toast_label: Label = $PickupToast/ToastLabel
@onready var _toast_timer: Timer = $ToastTimer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _grid != null:
		_slots = _grid.get_children()
		for i: int in range(_slots.size()):
			var slot: Node = _slots[i]
			slot.set("slot_index", i)
			if slot.has_signal("slot_selected"):
				slot.slot_selected.connect(_on_slot_selected)
			if slot.has_signal("equipment_dropped"):
				slot.equipment_dropped.connect(_on_equipment_dropped_on_slot)

	if _body_equip_slot != null:
		_body_equip_slot.set("equip_slot", ItemData.EquipSlot.BODY)
		if _body_equip_slot.has_signal("equip_slot_selected"):
			_body_equip_slot.equip_slot_selected.connect(_on_equip_slot_selected)
		if _body_equip_slot.has_signal("backpack_item_dropped"):
			_body_equip_slot.backpack_item_dropped.connect(_on_backpack_item_dropped)

	if _backpack_card != null:
		_backpack_card.set_drag_forwarding(
			Callable(),
			Callable(self, "_can_drop_on_backpack_card"),
			Callable(self, "_drop_on_backpack_card")
		)
		_backpack_card.gui_input.connect(_on_non_action_gui_input)

	if _eat_button != null:
		_eat_button.pressed.connect(_on_eat_pressed)
		_eat_button.visible = false
	if _close_button != null:
		_close_button.pressed.connect(close)
	if _toast_timer != null:
		_toast_timer.timeout.connect(_on_toast_timer_timeout)
	if _pickup_toast != null:
		_pickup_toast.visible = false

	GameState.inventory_changed.connect(_on_inventory_changed)
	GameState.pickup_feedback.connect(_on_pickup_feedback)
	GameState.outfit_changed.connect(_on_outfit_changed)
	GameState.equipment_changed.connect(_on_equipment_changed)

	is_open = false
	_owns_tree_pause = false
	if _backdrop_root != null:
		_backdrop_root.visible = false
		_backdrop_root.gui_input.connect(_on_non_action_gui_input)
	if _panel != null:
		_panel.gui_input.connect(_on_non_action_gui_input)
	if _character_pane != null:
		_character_pane.gui_input.connect(_on_non_action_gui_input)
	if _detail_panel != null:
		_detail_panel.gui_input.connect(_on_non_action_gui_input)

	_refresh_slots()
	_refresh_equipment_ui()
	_clear_selection()


func _exit_tree() -> void:
	_restore_conflicting_huds()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		if is_open:
			close()
			get_viewport().set_input_as_handled()
		elif can_open():
			open()
			get_viewport().set_input_as_handled()
		return

	if not is_open:
		return

	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_left"):
		_navigate_grid(-1, 0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_right"):
		_navigate_grid(1, 0)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_up"):
		_navigate_grid(0, -1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("move_down"):
		_navigate_grid(0, 1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_focus_next"):
		_cycle_focus(1)
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("ui_focus_prev"):
		_cycle_focus(-1)
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey or event is InputEventMouseButton or event.is_action("interact") or event.is_action("ui_accept"):
		get_viewport().set_input_as_handled()


func can_open() -> bool:
	if is_open:
		return false
	if SceneTransition.is_transitioning():
		return false
	# Never stack over active NPC dialogue, WarungShopUI, ClinicDoctorUI, Waiter Minigame, or another pause owner.
	if get_tree().paused or GameState.is_modal_open():
		return false
	if GameState.is_waiter_minigame_active():
		return false
	return true


func open() -> void:
	if not can_open():
		return

	_owns_tree_pause = true
	get_tree().paused = true
	is_open = true
	_hide_conflicting_huds()
	if _backdrop_root != null:
		_backdrop_root.visible = true
	_refresh_slots()
	_refresh_equipment_ui()
	_select_first_occupied_or_clear()


func close() -> void:
	if not is_open:
		if _backdrop_root != null:
			_backdrop_root.visible = false
		_restore_conflicting_huds()
		return

	is_open = false
	if _backdrop_root != null:
		_backdrop_root.visible = false
	_clear_selection()
	if _owns_tree_pause:
		_owns_tree_pause = false
		get_tree().paused = false
	_restore_conflicting_huds()


func select_slot(index: int, grab_slot_focus: bool = true) -> void:
	if index < 0 or index >= _slots.size():
		_clear_selection()
		return

	_selected_source = &"backpack"
	_selected_index = index
	for i: int in range(_slots.size()):
		if _slots[i].has_method("set_selected"):
			_slots[i].set_selected(i == index)
	if _body_equip_slot != null and _body_equip_slot.has_method("set_selected"):
		_body_equip_slot.set_selected(false)

	if grab_slot_focus and is_open:
		_focus_selected_control()
	_update_action_button()

	var slot_data: Dictionary = GameState.get_inventory_slot(index)
	var item: ItemData = slot_data.get("item", null) as ItemData
	var qty: int = int(slot_data.get("quantity", 0))
	if item == null or qty <= 0:
		_set_detail_display(null, "Empty Slot", DEFAULT_HINT_DESC)
		return

	var title: String = "%s (%s)" % [item.display_name, item.get_category_name()]
	if qty > 1:
		title = "%s x%d (%s)" % [item.display_name, qty, item.get_category_name()]
	var desc: String = item.description if not item.description.is_empty() else "No description."
	_set_detail_display(item.icon, title, desc)


func select_equipment_slot(equip_slot: ItemData.EquipSlot = ItemData.EquipSlot.BODY, grab_slot_focus: bool = true) -> void:
	_selected_source = &"equipment"
	_selected_index = -1
	for slot: Node in _slots:
		if slot.has_method("set_selected"):
			slot.set_selected(false)
	if _body_equip_slot != null and _body_equip_slot.has_method("set_selected"):
		_body_equip_slot.set_selected(true)

	if grab_slot_focus and is_open:
		_focus_selected_control()
	_update_action_button()

	var eq_item: ItemData = GameState.get_equipped_item(equip_slot)
	if eq_item == null:
		_set_detail_display(null, "Pakaian (Default Outfit)", "No outfit equipped. Select or drag clothing here.")
		return

	var desc: String = eq_item.description if not eq_item.description.is_empty() else "Equipped clothing."
	_set_detail_display(eq_item.icon, "%s (Equipped)" % eq_item.display_name, desc)


func _selected_slot_is_consumable() -> bool:
	if _selected_source != &"backpack" or _selected_index < 0:
		return false
	var item: ItemData = GameState.get_inventory_slot(_selected_index).get("item", null) as ItemData
	return item != null and item.can_consume()


func _selected_slot_is_equippable() -> bool:
	if _selected_source != &"backpack" or _selected_index < 0:
		return false
	var item: ItemData = GameState.get_inventory_slot(_selected_index).get("item", null) as ItemData
	return item != null and item.can_equip() and GameState.is_equip_slot_functional(item.equip_slot)


func _selected_equipment_is_occupied() -> bool:
	return _selected_source == &"equipment" and GameState.get_equipped_item(ItemData.EquipSlot.BODY) != null


func _on_eat_pressed() -> void:
	if not is_open:
		return
	if _selected_source == &"backpack" and _selected_index >= 0:
		if _selected_slot_is_consumable():
			GameState.consume_food_at_slot(_selected_index)
		elif _selected_slot_is_equippable():
			var res: Dictionary = GameState.equip_clothing_at_slot(_selected_index)
			if bool(res.get("ok", false)):
				select_equipment_slot(ItemData.EquipSlot.BODY, true)
	elif _selected_source == &"equipment":
		var res: Dictionary = GameState.unequip_slot(ItemData.EquipSlot.BODY)
		if bool(res.get("ok", false)):
			var unequipped_item: ItemData = res.get("item", null) as ItemData
			var landed_idx: int = _find_backpack_slot_with_item(unequipped_item)
			if landed_idx >= 0:
				select_slot(landed_idx, true)
			else:
				_clear_selection()
		else:
			select_equipment_slot(ItemData.EquipSlot.BODY, true)


func _on_outfit_changed(_outfit_id: StringName) -> void:
	_update_character_preview()
	if is_open:
		_refresh_equipment_ui()
		if _selected_source == &"equipment":
			select_equipment_slot(ItemData.EquipSlot.BODY, false)
		else:
			_update_action_button()


func _on_equipment_changed(_equip_slot: ItemData.EquipSlot, _item: ItemData) -> void:
	_refresh_equipment_ui()
	if is_open and _selected_source == &"equipment":
		select_equipment_slot(ItemData.EquipSlot.BODY, false)


func _on_inventory_changed() -> void:
	_refresh_slots()
	if not is_open:
		return
	if _selected_source == &"backpack" and _selected_index >= 0:
		var slot_data: Dictionary = GameState.get_inventory_slot(_selected_index)
		if slot_data.is_empty():
			_clear_selection()
		else:
			select_slot(_selected_index, false)
	elif _selected_source == &"equipment":
		select_equipment_slot(ItemData.EquipSlot.BODY, false)


func _on_slot_selected(slot_index: int) -> void:
	if not is_open:
		return
	select_slot(slot_index, true)


func _on_equip_slot_selected(equip_slot: ItemData.EquipSlot) -> void:
	if not is_open:
		return
	select_equipment_slot(equip_slot, true)


func _on_backpack_item_dropped(backpack_slot_index: int, target_equip_slot: ItemData.EquipSlot) -> void:
	if not is_open or not GameState.is_equip_slot_functional(target_equip_slot):
		return
	var slot_data: Dictionary = GameState.get_inventory_slot(backpack_slot_index)
	var item: ItemData = slot_data.get("item", null) as ItemData
	if item == null or not item.can_equip() or item.equip_slot != target_equip_slot:
		return
	var res: Dictionary = GameState.equip_clothing_at_slot(backpack_slot_index)
	if bool(res.get("ok", false)):
		select_equipment_slot(target_equip_slot, true)


func _on_equipment_dropped_on_slot(target_slot_index: int, payload: Dictionary) -> void:
	if not is_open:
		return
	if StringName(payload.get("source_type", &"")) != &"equipment":
		return
	var source_slot: ItemData.EquipSlot = int(payload.get("equip_slot", ItemData.EquipSlot.NONE)) as ItemData.EquipSlot
	if not GameState.is_equip_slot_functional(source_slot):
		return

	var target_data: Dictionary = GameState.get_inventory_slot(target_slot_index)
	var target_item: ItemData = target_data.get("item", null) as ItemData
	if target_item != null and target_item.can_equip() and target_item.equip_slot == source_slot:
		var swap_res: Dictionary = GameState.equip_clothing_at_slot(target_slot_index)
		if bool(swap_res.get("ok", false)):
			select_slot(target_slot_index, true)
		return

	var dest_arg: int = target_slot_index if target_data.is_empty() else -1
	var res: Dictionary = GameState.unequip_slot(source_slot, dest_arg)
	if bool(res.get("ok", false)):
		var landed_idx: int = dest_arg if dest_arg >= 0 else _find_backpack_slot_with_item(res.get("item", null) as ItemData)
		if landed_idx >= 0:
			select_slot(landed_idx, true)
		else:
			_clear_selection()
	else:
		select_equipment_slot(source_slot, true)


func _can_drop_on_backpack_card(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	var payload: Dictionary = data as Dictionary
	if StringName(payload.get("source_type", &"")) != &"equipment":
		return false
	var item: ItemData = payload.get("item", null) as ItemData
	return item != null and item.can_equip()


func _drop_on_backpack_card(_at_position: Vector2, data: Variant) -> void:
	if not is_open or not _can_drop_on_backpack_card(Vector2.ZERO, data):
		return
	var payload: Dictionary = data as Dictionary
	var source_slot: ItemData.EquipSlot = int(payload.get("equip_slot", ItemData.EquipSlot.NONE)) as ItemData.EquipSlot
	var res: Dictionary = GameState.unequip_slot(source_slot, -1)
	if bool(res.get("ok", false)):
		var landed_idx: int = _find_backpack_slot_with_item(res.get("item", null) as ItemData)
		if landed_idx >= 0:
			select_slot(landed_idx, true)
		else:
			_clear_selection()
	else:
		select_equipment_slot(source_slot, true)


func _navigate_grid(dx: int, dy: int) -> void:
	var count: int = _slots.size()
	if count <= 0:
		return
	var cols: int = maxi(1, _grid.columns if _grid != null else 4)
	var rows: int = ceili(float(count) / float(cols))
	if _selected_source != &"backpack" or _selected_index < 0 or _selected_index >= count:
		select_slot(0, true)
		return
	var col: int = _selected_index % cols
	var row: int = floori(float(_selected_index) / float(cols))
	var next_col: int = posmod(col + dx, cols)
	var next_row: int = posmod(row + dy, rows)
	var next_index: int = next_row * cols + next_col
	if next_index >= count:
		next_index = count - 1
	select_slot(next_index, true)


func _cycle_focus(step: int) -> void:
	var slot_idx: int = _selected_index if (_selected_source == &"backpack" and _selected_index >= 0 and _selected_index < _slots.size()) else 0
	var slot_ctrl: Control = _slots[slot_idx] as Control if slot_idx < _slots.size() else null
	var action_visible: bool = _eat_button != null and _eat_button.visible and _eat_button.focus_mode != Control.FOCUS_NONE
	var current_focus: Control = get_viewport().gui_get_focus_owner()

	var next_ctrl: Control = null
	if step >= 0:
		if current_focus == slot_ctrl or current_focus in _slots:
			next_ctrl = _eat_button if action_visible else _body_equip_slot
		elif current_focus == _eat_button:
			if _selected_source == &"equipment":
				next_ctrl = _close_button
			else:
				next_ctrl = _body_equip_slot
		elif current_focus == _body_equip_slot:
			next_ctrl = _eat_button if action_visible else _close_button
		elif current_focus == _close_button:
			next_ctrl = slot_ctrl
		else:
			next_ctrl = slot_ctrl
	else:
		if current_focus == slot_ctrl or current_focus in _slots:
			next_ctrl = _close_button
		elif current_focus == _close_button:
			next_ctrl = _eat_button if (_selected_source == &"equipment" and action_visible) else _body_equip_slot
		elif current_focus == _body_equip_slot:
			next_ctrl = _eat_button if (_selected_source == &"backpack" and action_visible) else slot_ctrl
		elif current_focus == _eat_button:
			next_ctrl = _body_equip_slot if _selected_source == &"equipment" else slot_ctrl
		else:
			next_ctrl = slot_ctrl

	if next_ctrl == null or next_ctrl.focus_mode == Control.FOCUS_NONE:
		return
	next_ctrl.grab_focus()
	if next_ctrl == _body_equip_slot:
		select_equipment_slot(ItemData.EquipSlot.BODY, false)
	elif next_ctrl in _slots:
		select_slot(_slots.find(next_ctrl), false)


func _focus_selected_control() -> void:
	if _selected_source == &"equipment" and _body_equip_slot != null:
		if _body_equip_slot.is_inside_tree() and _body_equip_slot.focus_mode != Control.FOCUS_NONE:
			_body_equip_slot.grab_focus()
		return
	if _selected_source == &"backpack" and _selected_index >= 0 and _selected_index < _slots.size():
		var slot_ctrl: Control = _slots[_selected_index] as Control
		if slot_ctrl != null and slot_ctrl.is_inside_tree() and slot_ctrl.focus_mode != Control.FOCUS_NONE:
			slot_ctrl.grab_focus()


func _on_non_action_gui_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			if _eat_button != null and _eat_button.has_focus():
				_eat_button.release_focus()
			if _close_button != null and _close_button.has_focus():
				_close_button.release_focus()
			_focus_selected_control()


func _on_pickup_feedback(message: String, is_warning: bool) -> void:
	if _pickup_toast == null or _toast_label == null:
		return
	_toast_label.text = message
	_toast_label.add_theme_color_override("font_color", TOAST_WARNING_COLOR if is_warning else TOAST_NORMAL_COLOR)
	_pickup_toast.visible = true
	if _toast_timer != null:
		_toast_timer.start()


func _on_toast_timer_timeout() -> void:
	if _pickup_toast != null:
		_pickup_toast.visible = false


func _refresh_slots() -> void:
	var slots_data: Array[Dictionary] = GameState.get_inventory_slots()
	var occupied: int = 0
	for slot_entry: Dictionary in slots_data:
		if not slot_entry.is_empty():
			occupied += 1
	if _backpack_header != null:
		_backpack_header.text = "Backpack (%d/%d)" % [occupied, GameState.INVENTORY_SIZE]
	for i: int in range(mini(slots_data.size(), _slots.size())):
		if _slots[i].has_method("update_slot"):
			_slots[i].update_slot(slots_data[i])


func _refresh_equipment_ui() -> void:
	var body_item: ItemData = GameState.get_equipped_item(ItemData.EquipSlot.BODY)
	if _body_equip_slot != null and _body_equip_slot.has_method("update_equipped"):
		_body_equip_slot.update_equipped(body_item)
	if _equipped_name_label != null:
		_equipped_name_label.text = body_item.display_name if body_item != null else "Default Outfit"
	_update_character_preview()


func _update_character_preview() -> void:
	if _preview_sprite == null:
		return
	var outfit_id: StringName = GameState.get_equipped_outfit()
	var frames: SpriteFrames = _get_or_build_preview_frames(outfit_id)
	if frames == null:
		return
	if _preview_sprite.sprite_frames != frames:
		_preview_sprite.sprite_frames = frames
	_preview_sprite.play(&"idle f")


func _get_or_build_preview_frames(outfit_id: StringName) -> SpriteFrames:
	if _preview_frames_cache.has(outfit_id):
		return _preview_frames_cache[outfit_id] as SpriteFrames

	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")
	frames.add_animation(&"idle f")
	frames.set_animation_speed(&"idle f", 6.0)
	frames.set_animation_loop(&"idle f", true)

	if not outfit_id.is_empty() and Player.OUTFIT_ANIM_DIRS.has(outfit_id):
		var base_dir: String = String(Player.OUTFIT_ANIM_DIRS[outfit_id])
		for i: int in range(4):
			var tex_path: String = "%s/Idle/south/frame_%03d.png" % [base_dir, i]
			var tex: Texture2D = load(tex_path) as Texture2D
			if tex != null:
				frames.add_frame(&"idle f", tex)
	else:
		for tex_path: String in DEFAULT_PREVIEW_FRAMES_PATHS:
			var tex: Texture2D = load(tex_path) as Texture2D
			if tex != null:
				frames.add_frame(&"idle f", tex)

	_preview_frames_cache[outfit_id] = frames
	return frames


func _select_first_occupied_or_clear() -> void:
	var slots_data: Array[Dictionary] = GameState.get_inventory_slots()
	for i: int in range(slots_data.size()):
		if not slots_data[i].is_empty():
			select_slot(i, true)
			return
	if GameState.get_equipped_item(ItemData.EquipSlot.BODY) != null:
		select_equipment_slot(ItemData.EquipSlot.BODY, true)
		return
	_clear_selection()


func _clear_selection() -> void:
	_selected_source = &""
	_selected_index = -1
	for slot: Node in _slots:
		if slot.has_method("set_selected"):
			slot.set_selected(false)
	if _body_equip_slot != null and _body_equip_slot.has_method("set_selected"):
		_body_equip_slot.set_selected(false)
	_set_detail_display(null, DEFAULT_HINT_TITLE, DEFAULT_HINT_DESC)
	_update_action_button()


func _update_action_button() -> void:
	if _eat_button == null:
		return
	if not is_open:
		if _eat_button.has_focus():
			_eat_button.release_focus()
		_eat_button.visible = false
		return
	if _selected_slot_is_consumable():
		_eat_button.visible = true
		_eat_button.text = "Eat"
	elif _selected_slot_is_equippable():
		_eat_button.visible = true
		_eat_button.text = "Equip"
	elif _selected_equipment_is_occupied():
		_eat_button.visible = true
		_eat_button.text = "Unequip"
	else:
		if _eat_button.has_focus():
			_eat_button.release_focus()
		_eat_button.visible = false


func _set_detail_display(icon_tex: Texture2D, title_text: String, desc_text: String) -> void:
	if _detail_icon != null:
		_detail_icon.texture = icon_tex
		_detail_icon.visible = icon_tex != null
	if _item_name_label != null:
		_item_name_label.text = title_text
	if _item_desc_label != null:
		_item_desc_label.text = desc_text


func _find_backpack_slot_with_item(item: ItemData) -> int:
	if item == null:
		return -1
	var slots_data: Array[Dictionary] = GameState.get_inventory_slots()
	for i: int in range(slots_data.size()):
		if slots_data[i].get("item", null) == item:
			return i
	return -1


func _hide_conflicting_huds() -> void:
	if not _hud_visibility_snapshot.is_empty():
		return
	var candidates: Array[CanvasLayer] = []
	var clock_hud: CanvasLayer = GameClock.get_hud()
	if clock_hud != null and is_instance_valid(clock_hud):
		candidates.append(clock_hud)
	var survival_hud: CanvasLayer = GameState.get_survival_hud()
	if survival_hud != null and is_instance_valid(survival_hud):
		candidates.append(survival_hud)
	for node: Node in get_tree().get_nodes_in_group("gameplay_hud"):
		if node is CanvasLayer and not candidates.has(node):
			candidates.append(node as CanvasLayer)
	for hud: CanvasLayer in candidates:
		_hud_visibility_snapshot[hud] = hud.visible
		hud.visible = false


func _restore_conflicting_huds() -> void:
	if _hud_visibility_snapshot.is_empty():
		return
	if GameState.is_modal_open():
		return
	for hud_variant: Variant in _hud_visibility_snapshot.keys():
		var hud: CanvasLayer = hud_variant as CanvasLayer
		if hud != null and is_instance_valid(hud):
			hud.visible = bool(_hud_visibility_snapshot[hud_variant])
	_hud_visibility_snapshot.clear()
