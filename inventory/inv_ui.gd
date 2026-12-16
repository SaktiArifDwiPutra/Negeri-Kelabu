extends Control
## Persistent Harvest Moon-inspired Backpack, Hotbar & Equipment overlay and pickup toast HUD (GOAL 10 & GOAL 20B).

const TOAST_NORMAL_COLOR: Color = Color(0.12, 0.14, 0.16, 1.0)
const TOAST_WARNING_COLOR: Color = Color(0.78, 0.12, 0.12, 1.0)
const ThreadIndicatorScript := preload("res://scripts/thread_indicator_widget.gd")
const DEFAULT_HINT_TITLE: String = "Backpack"
const DEFAULT_HINT_DESC: String = "Select an item to inspect details."
const DEFAULT_PREVIEW_FRAMES_PATHS: Array[String] = [
	"res://arts/characters/NPC/animations/Idle/south/frame_000.png",
	"res://arts/characters/NPC/animations/Idle/south/frame_001.png",
	"res://arts/characters/NPC/animations/Idle/south/frame_002.png",
	"res://arts/characters/NPC/animations/Idle/south/frame_003.png",
]

enum TabMode {
	INVENTORY,
	PERTEMANAN,
	HADIAH,
}

var is_open: bool = false
var _owns_tree_pause: bool = false
var _active_tab: TabMode = TabMode.INVENTORY
var _hadiah_selected_npc_id: StringName = &""
var _hadiah_detail_open: bool = false
var _selected_source: StringName = &""
var _selected_index: int = -1
var _slots: Array[Node] = []
var _hotbar_slots: Array[Node] = []
var _hud_visibility_snapshot: Dictionary = {}
var _preview_frames_cache: Dictionary = {}
var _portrait_cache: Dictionary = {}

@onready var _backdrop_root: Control = $BackpackRoot
@onready var _panel: Control = $BackpackRoot/Panel
@onready var _close_button: Button = $BackpackRoot/Panel/CloseButton
@onready var _inventory_tab_btn: Button = get_node_or_null("BackpackRoot/Panel/InventoryTabButton") as Button
@onready var _pertemanan_tab_btn: Button = get_node_or_null("BackpackRoot/Panel/PertemananTabButton") as Button
@onready var _hadiah_tab_btn: Button = get_node_or_null("BackpackRoot/Panel/HadiahTabButton") as Button
@onready var _pertemanan_pane: Control = get_node_or_null("BackpackRoot/Panel/PertemananPane") as Control
@onready var _hadiah_pane: Control = get_node_or_null("BackpackRoot/Panel/HadiahPane") as Control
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
@onready var _transfer_button: Button = get_node_or_null("BackpackRoot/Panel/DetailPanel/DetailVBox/DetailTopRow/TransferButton") as Button
@onready var _hotbar_card: Control = get_node_or_null("BackpackRoot/Panel/HotbarCard") as Control
@onready var _hotbar_header: Label = get_node_or_null("BackpackRoot/Panel/HotbarCard/HotbarHeader") as Label
@onready var _hotbar_container: HBoxContainer = get_node_or_null("BackpackRoot/Panel/HotbarCard/HotbarContainer") as HBoxContainer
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
			slot.set("container_type", GameState.ContainerType.BACKPACK)
			slot.set("slot_index", i)
			_connect_slot_signals(slot)

	if _hotbar_container != null:
		_hotbar_container.add_theme_constant_override(&"separation", 2)
		_hotbar_slots = _hotbar_container.get_children()
		for i: int in range(_hotbar_slots.size()):
			var hslot: Node = _hotbar_slots[i]
			hslot.set("container_type", GameState.ContainerType.HOTBAR)
			hslot.set("slot_index", i)
			if hslot.has_method("set_key_hint"):
				hslot.set_key_hint(str(i + 1))
			_connect_slot_signals(hslot)

	if _hotbar_header != null:
		_hotbar_header.add_theme_font_size_override(&"font_size", 5)
		_hotbar_header.add_theme_color_override(&"font_color", Color(0.16, 0.18, 0.21, 1.0))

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

	if _hotbar_card != null:
		_hotbar_card.gui_input.connect(_on_non_action_gui_input)

	if _eat_button != null:
		_eat_button.pressed.connect(_on_eat_pressed)
		_eat_button.visible = false
	if _transfer_button != null:
		_transfer_button.add_theme_font_size_override(&"font_size", 6)
		_transfer_button.pressed.connect(_on_transfer_pressed)
		_transfer_button.visible = false
	if _close_button != null:
		_close_button.add_theme_font_size_override(&"font_size", 6)
		_close_button.pressed.connect(close)
	for btn: Button in [_inventory_tab_btn, _pertemanan_tab_btn, _hadiah_tab_btn]:
		if btn != null:
			btn.add_theme_font_size_override(&"font_size", 6)
	if _inventory_tab_btn != null:
		_inventory_tab_btn.pressed.connect(func() -> void: set_active_tab(TabMode.INVENTORY))
	if _pertemanan_tab_btn != null:
		_pertemanan_tab_btn.pressed.connect(func() -> void: set_active_tab(TabMode.PERTEMANAN))
	if _hadiah_tab_btn != null:
		_hadiah_tab_btn.pressed.connect(func() -> void: set_active_tab(TabMode.HADIAH))
	if _pertemanan_pane != null:
		_pertemanan_pane.gui_input.connect(_on_non_action_gui_input)
	if _hadiah_pane != null:
		_hadiah_pane.gui_input.connect(_on_non_action_gui_input)
	if _toast_timer != null:
		_toast_timer.timeout.connect(_on_toast_timer_timeout)
	if _pickup_toast != null:
		_pickup_toast.visible = false

	GameState.inventory_changed.connect(_on_inventory_changed)
	GameState.hotbar_changed.connect(_on_hotbar_changed)
	GameState.pickup_feedback.connect(_on_pickup_feedback)
	GameState.outfit_changed.connect(_on_outfit_changed)
	GameState.equipment_changed.connect(_on_equipment_changed)
	if GameState.has_signal("relationship_changed"):
		GameState.relationship_changed.connect(_on_relationship_changed)
	if GameState.has_signal("gift_delivered"):
		GameState.gift_delivered.connect(_on_gift_delivered)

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
	_refresh_hotbar_slots()
	_refresh_equipment_ui()
	_clear_selection()
	set_active_tab(TabMode.INVENTORY)
	_update_toast_position()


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
	elif _active_tab == TabMode.INVENTORY and event.is_action_pressed("move_left"):
		_navigate_grid(-1, 0)
		get_viewport().set_input_as_handled()
	elif _active_tab == TabMode.INVENTORY and event.is_action_pressed("move_right"):
		_navigate_grid(1, 0)
		get_viewport().set_input_as_handled()
	elif _active_tab == TabMode.INVENTORY and event.is_action_pressed("move_up"):
		_navigate_grid(0, -1)
		get_viewport().set_input_as_handled()
	elif _active_tab == TabMode.INVENTORY and event.is_action_pressed("move_down"):
		_navigate_grid(0, 1)
		get_viewport().set_input_as_handled()
	elif _active_tab == TabMode.INVENTORY and event.is_action_pressed("ui_focus_next"):
		_cycle_focus(1)
		get_viewport().set_input_as_handled()
	elif _active_tab == TabMode.INVENTORY and event.is_action_pressed("ui_focus_prev"):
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
	_hadiah_detail_open = false
	set_active_tab(TabMode.INVENTORY)
	_update_toast_position()
	_refresh_slots()
	_refresh_hotbar_slots()
	_refresh_equipment_ui()
	_select_first_occupied_or_clear()


func close() -> void:
	if not is_open:
		if _backdrop_root != null:
			_backdrop_root.visible = false
		_update_toast_position()
		_restore_conflicting_huds()
		return

	is_open = false
	if _backdrop_root != null:
		_backdrop_root.visible = false
	_clear_selection()
	if _owns_tree_pause:
		_owns_tree_pause = false
		get_tree().paused = false
	_update_toast_position()
	_restore_conflicting_huds()


func select_slot(index: int, grab_slot_focus: bool = true) -> void:
	if index < 0 or index >= _slots.size():
		_clear_selection()
		return

	_selected_source = &"backpack"
	_selected_index = index
	_apply_slot_selection_highlights()

	if grab_slot_focus and is_open:
		_focus_selected_control()
	_update_action_buttons()

	var slot_data: Dictionary = GameState.get_inventory_slot(index)
	_apply_slot_detail_display(slot_data, "Empty Slot")


func select_hotbar_slot(index: int, grab_slot_focus: bool = true) -> void:
	if index < 0 or index >= _hotbar_slots.size():
		_clear_selection()
		return

	_selected_source = &"hotbar"
	_selected_index = index
	_apply_slot_selection_highlights()

	if grab_slot_focus and is_open:
		_focus_selected_control()
	_update_action_buttons()

	var slot_data: Dictionary = GameState.get_hotbar_slot(index)
	_apply_slot_detail_display(slot_data, "Empty Hotbar Slot %d" % (index + 1))


func select_equipment_slot(equip_slot: ItemData.EquipSlot = ItemData.EquipSlot.BODY, grab_slot_focus: bool = true) -> void:
	_selected_source = &"equipment"
	_selected_index = -1
	_apply_slot_selection_highlights()

	if grab_slot_focus and is_open:
		_focus_selected_control()
	_update_action_buttons()

	var eq_item: ItemData = GameState.get_equipped_item(equip_slot)
	if eq_item == null:
		_set_detail_display(null, "Pakaian (Default Outfit)", "No outfit equipped. Select or drag clothing here.")
		return

	var desc: String = eq_item.description if not eq_item.description.is_empty() else "Equipped clothing."
	_set_detail_display(eq_item.icon, "%s (Equipped)" % eq_item.display_name, desc)


func _connect_slot_signals(slot: Node) -> void:
	if slot.has_signal("slot_clicked"):
		slot.slot_clicked.connect(_on_slot_clicked)
	if slot.has_signal("slot_dropped"):
		slot.slot_dropped.connect(_on_slot_dropped)
	if slot.has_signal("equipment_dropped"):
		slot.equipment_dropped.connect(_on_equipment_dropped_on_slot)


func _apply_slot_selection_highlights() -> void:
	for i: int in range(_slots.size()):
		if _slots[i].has_method("set_selected"):
			_slots[i].set_selected(_selected_source == &"backpack" and i == _selected_index)
	for i: int in range(_hotbar_slots.size()):
		if _hotbar_slots[i].has_method("set_selected"):
			_hotbar_slots[i].set_selected(_selected_source == &"hotbar" and i == _selected_index)
	if _body_equip_slot != null and _body_equip_slot.has_method("set_selected"):
		_body_equip_slot.set_selected(_selected_source == &"equipment")


func _apply_slot_detail_display(slot_data: Dictionary, empty_title: String) -> void:
	var item: ItemData = slot_data.get("item", null) as ItemData
	var qty: int = int(slot_data.get("quantity", 0))
	if item == null or qty <= 0:
		_set_detail_display(null, empty_title, DEFAULT_HINT_DESC)
		return

	var title: String = "%s (%s)" % [item.display_name, item.get_category_name()]
	if qty > 1:
		title = "%s x%d (%s)" % [item.display_name, qty, item.get_category_name()]
	var desc: String = item.description if not item.description.is_empty() else "No description."
	_set_detail_display(item.icon, title, desc)


func _get_selected_container_slot_data() -> Dictionary:
	if _selected_index < 0:
		return {}
	if _selected_source == &"backpack":
		return GameState.get_inventory_slot(_selected_index)
	if _selected_source == &"hotbar":
		return GameState.get_hotbar_slot(_selected_index)
	return {}


func _selected_slot_is_consumable() -> bool:
	if _selected_source != &"backpack" and _selected_source != &"hotbar":
		return false
	var item: ItemData = _get_selected_container_slot_data().get("item", null) as ItemData
	return item != null and item.can_consume()


func _selected_slot_is_equippable() -> bool:
	if _selected_source != &"backpack" or _selected_index < 0:
		return false
	var item: ItemData = GameState.get_inventory_slot(_selected_index).get("item", null) as ItemData
	return item != null and item.can_equip() and GameState.is_equip_slot_functional(item.equip_slot)


func _selected_slot_is_transferable() -> bool:
	if _selected_source != &"backpack" and _selected_source != &"hotbar":
		return false
	var data: Dictionary = _get_selected_container_slot_data()
	var item: ItemData = data.get("item", null) as ItemData
	return item != null and int(data.get("quantity", 0)) > 0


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
	elif _selected_source == &"hotbar" and _selected_index >= 0:
		if _selected_slot_is_consumable():
			GameState.consume_food_in_container(GameState.ContainerType.HOTBAR, _selected_index)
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


func _on_transfer_pressed() -> void:
	if not is_open or _selected_index < 0:
		return
	if _selected_source == &"backpack":
		_quick_transfer(GameState.ContainerType.BACKPACK, _selected_index)
	elif _selected_source == &"hotbar":
		_quick_transfer(GameState.ContainerType.HOTBAR, _selected_index)


func _quick_transfer(from_container: GameState.ContainerType, from_index: int) -> Dictionary:
	var to_container: GameState.ContainerType = (
		GameState.ContainerType.HOTBAR if from_container == GameState.ContainerType.BACKPACK else GameState.ContainerType.BACKPACK
	)
	var src_data: Dictionary = GameState.get_container_slot(from_container, from_index)
	var moved_item: ItemData = src_data.get("item", null) as ItemData
	if moved_item == null or int(src_data.get("quantity", 0)) <= 0:
		return {"ok": false, "reason": "empty_source_slot"}

	var res: Dictionary = GameState.transfer_slot(from_container, from_index, to_container, -1)
	if not bool(res.get("ok", false)):
		var reason: String = String(res.get("reason", ""))
		if reason == "hotbar_full":
			GameState.pickup_feedback.emit("Hotbar Full!", true)
		elif reason == "backpack_full":
			GameState.pickup_feedback.emit("Backpack Full!", true)
		return res

	# Preserve selection on source slot if a remainder stayed, otherwise follow item cleanly into destination.
	var src_after: Dictionary = GameState.get_container_slot(from_container, from_index)
	if not src_after.is_empty():
		if from_container == GameState.ContainerType.BACKPACK:
			select_slot(from_index, true)
		else:
			select_hotbar_slot(from_index, true)
	else:
		var dst_idx: int = _find_slot_with_item(to_container, moved_item)
		if dst_idx >= 0:
			if to_container == GameState.ContainerType.HOTBAR:
				select_hotbar_slot(dst_idx, true)
			else:
				select_slot(dst_idx, true)
		else:
			_clear_selection()
	return res


func _on_outfit_changed(_outfit_id: StringName) -> void:
	_update_character_preview()
	if is_open:
		_refresh_equipment_ui()
		if _selected_source == &"equipment":
			select_equipment_slot(ItemData.EquipSlot.BODY, false)
		else:
			_update_action_buttons()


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


func _on_hotbar_changed() -> void:
	_refresh_hotbar_slots()
	if not is_open:
		return
	if _selected_source == &"hotbar" and _selected_index >= 0:
		var slot_data: Dictionary = GameState.get_hotbar_slot(_selected_index)
		if slot_data.is_empty():
			_clear_selection()
		else:
			select_hotbar_slot(_selected_index, false)


func _on_slot_clicked(container_type: GameState.ContainerType, slot_index: int, button_index: int, shift_pressed: bool) -> void:
	if not is_open:
		return
	if button_index != MOUSE_BUTTON_LEFT:
		return
	if shift_pressed:
		_quick_transfer(container_type, slot_index)
		return
	if container_type == GameState.ContainerType.HOTBAR:
		select_hotbar_slot(slot_index, true)
	else:
		select_slot(slot_index, true)


func _on_slot_dropped(target_container: GameState.ContainerType, target_index: int, payload: Dictionary) -> void:
	if not is_open:
		return
	var src_type: StringName = StringName(payload.get("source_type", &""))
	if src_type != &"backpack" and src_type != &"hotbar":
		return
	var src_container: GameState.ContainerType = int(payload.get("container_type", GameState.ContainerType.BACKPACK)) as GameState.ContainerType
	var src_index: int = int(payload.get("slot_index", -1))
	if src_index < 0:
		return

	var res: Dictionary = GameState.transfer_slot(src_container, src_index, target_container, target_index)
	if bool(res.get("ok", false)):
		if target_container == GameState.ContainerType.HOTBAR:
			select_hotbar_slot(target_index, true)
		else:
			select_slot(target_index, true)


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
	var src_type: StringName = StringName(payload.get("source_type", &""))
	var item: ItemData = payload.get("item", null) as ItemData
	if item == null:
		return false
	if src_type == &"equipment":
		return item.can_equip()
	if src_type == &"hotbar":
		return int(payload.get("slot_index", -1)) >= 0
	return false


func _drop_on_backpack_card(_at_position: Vector2, data: Variant) -> void:
	if not is_open or not _can_drop_on_backpack_card(Vector2.ZERO, data):
		return
	var payload: Dictionary = data as Dictionary
	var src_type: StringName = StringName(payload.get("source_type", &""))
	if src_type == &"hotbar":
		var hb_idx: int = int(payload.get("slot_index", -1))
		if hb_idx >= 0:
			_quick_transfer(GameState.ContainerType.HOTBAR, hb_idx)
		return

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
	var bp_count: int = _slots.size()
	var hb_count: int = _hotbar_slots.size()
	if bp_count <= 0:
		return
	var cols: int = maxi(1, _grid.columns if _grid != null else 4)
	var rows: int = ceili(float(bp_count) / float(cols))

	if _selected_source == &"hotbar" and _selected_index >= 0 and _selected_index < hb_count:
		if dy < 0:
			var target_col: int = mini(_selected_index, cols - 1)
			var target_bp: int = (rows - 1) * cols + target_col
			select_slot(mini(target_bp, bp_count - 1), true)
			return
		if dy > 0:
			var target_col_top: int = mini(_selected_index, cols - 1)
			select_slot(target_col_top, true)
			return
		var next_hb: int = posmod(_selected_index + dx, hb_count)
		select_hotbar_slot(next_hb, true)
		return

	if _selected_source != &"backpack" or _selected_index < 0 or _selected_index >= bp_count:
		select_slot(0, true)
		return

	var col: int = _selected_index % cols
	var row: int = floori(float(_selected_index) / float(cols))
	if dy != 0 and hb_count > 0:
		if row == rows - 1 and dy > 0:
			select_hotbar_slot(mini(col, hb_count - 1), true)
			return
		if row == 0 and dy < 0:
			select_hotbar_slot(mini(col, hb_count - 1), true)
			return

	var next_col: int = posmod(col + dx, cols)
	var next_row: int = posmod(row + dy, rows)
	var next_index: int = mini(next_row * cols + next_col, bp_count - 1)
	select_slot(next_index, true)


func _cycle_focus(step: int) -> void:
	var order: Array[Control] = []
	var selected_slot_ctrl: Control = null
	if _selected_source == &"hotbar" and _selected_index >= 0 and _selected_index < _hotbar_slots.size():
		selected_slot_ctrl = _hotbar_slots[_selected_index] as Control
	elif _selected_index >= 0 and _selected_index < _slots.size():
		selected_slot_ctrl = _slots[_selected_index] as Control
	elif not _slots.is_empty():
		selected_slot_ctrl = _slots[0] as Control

	if selected_slot_ctrl != null:
		order.append(selected_slot_ctrl)
	if _eat_button != null and _eat_button.visible:
		order.append(_eat_button)
	if _transfer_button != null and _transfer_button.visible:
		order.append(_transfer_button)
	if _body_equip_slot != null:
		order.append(_body_equip_slot as Control)
	if _close_button != null:
		order.append(_close_button)

	if order.is_empty():
		return
	var current_focus: Control = get_viewport().gui_get_focus_owner()
	var idx: int = order.find(current_focus)
	var next_idx: int = 0 if idx < 0 else posmod(idx + (1 if step >= 0 else -1), order.size())
	var next_ctrl: Control = order[next_idx]
	next_ctrl.grab_focus()
	if next_ctrl == _body_equip_slot:
		select_equipment_slot(ItemData.EquipSlot.BODY, false)
	elif next_ctrl in _hotbar_slots:
		select_hotbar_slot(_hotbar_slots.find(next_ctrl), false)
	elif next_ctrl in _slots:
		select_slot(_slots.find(next_ctrl), false)


func _focus_selected_control() -> void:
	if _selected_source == &"equipment" and _body_equip_slot != null:
		if _body_equip_slot.is_inside_tree() and _body_equip_slot.focus_mode != Control.FOCUS_NONE:
			_body_equip_slot.grab_focus()
		return
	if _selected_source == &"hotbar" and _selected_index >= 0 and _selected_index < _hotbar_slots.size():
		var hctrl: Control = _hotbar_slots[_selected_index] as Control
		if hctrl != null and hctrl.is_inside_tree() and hctrl.focus_mode != Control.FOCUS_NONE:
			hctrl.grab_focus()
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
			if _transfer_button != null and _transfer_button.has_focus():
				_transfer_button.release_focus()
			if _close_button != null and _close_button.has_focus():
				_close_button.release_focus()
			_focus_selected_control()


func _on_pickup_feedback(message: String, is_warning: bool) -> void:
	if _pickup_toast == null or _toast_label == null:
		return
	_update_toast_position()
	_toast_label.text = message
	_toast_label.add_theme_color_override("font_color", TOAST_WARNING_COLOR if is_warning else TOAST_NORMAL_COLOR)
	_pickup_toast.visible = true
	if _toast_timer != null:
		_toast_timer.start()


func _on_toast_timer_timeout() -> void:
	if _pickup_toast != null:
		_pickup_toast.visible = false


func _update_toast_position() -> void:
	if _pickup_toast == null:
		return
	if is_open:
		# Place cleanly along top-right header gap beside tabs without covering controls.
		_pickup_toast.anchor_left = 0.5
		_pickup_toast.anchor_right = 0.5
		_pickup_toast.anchor_top = 0.0
		_pickup_toast.anchor_bottom = 0.0
		_pickup_toast.offset_left = 74.0
		_pickup_toast.offset_right = 152.0
		_pickup_toast.offset_top = 6.0
		_pickup_toast.offset_bottom = 21.0
	else:
		# Sit cleanly above the 28px bottom HotbarHud during gameplay.
		_pickup_toast.anchor_left = 0.5
		_pickup_toast.anchor_right = 0.5
		_pickup_toast.anchor_top = 1.0
		_pickup_toast.anchor_bottom = 1.0
		_pickup_toast.offset_left = -72.0
		_pickup_toast.offset_right = 72.0
		_pickup_toast.offset_top = -54.0
		_pickup_toast.offset_bottom = -37.0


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


func _refresh_hotbar_slots() -> void:
	var hb_data: Array[Dictionary] = GameState.get_hotbar_slots()
	for i: int in range(mini(hb_data.size(), _hotbar_slots.size())):
		if _hotbar_slots[i].has_method("update_slot"):
			_hotbar_slots[i].update_slot(hb_data[i])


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
	var hb_data: Array[Dictionary] = GameState.get_hotbar_slots()
	for i: int in range(hb_data.size()):
		if not hb_data[i].is_empty():
			select_hotbar_slot(i, true)
			return
	if GameState.get_equipped_item(ItemData.EquipSlot.BODY) != null:
		select_equipment_slot(ItemData.EquipSlot.BODY, true)
		return
	_clear_selection()


func _clear_selection() -> void:
	_selected_source = &""
	_selected_index = -1
	_apply_slot_selection_highlights()
	_set_detail_display(null, DEFAULT_HINT_TITLE, DEFAULT_HINT_DESC)
	_update_action_buttons()


func _update_action_buttons() -> void:
	if _eat_button != null:
		if not is_open:
			if _eat_button.has_focus():
				_eat_button.release_focus()
			_eat_button.visible = false
		elif _selected_slot_is_consumable():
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

	if _transfer_button != null:
		if not is_open or not _selected_slot_is_transferable():
			if _transfer_button.has_focus():
				_transfer_button.release_focus()
			_transfer_button.visible = false
		elif _selected_source == &"backpack":
			_transfer_button.visible = true
			_transfer_button.text = "To Hotbar"
		else:
			_transfer_button.visible = true
			_transfer_button.text = "To Backpack"


func _set_detail_display(icon_tex: Texture2D, title_text: String, desc_text: String) -> void:
	if _detail_icon != null:
		_detail_icon.texture = icon_tex
		_detail_icon.visible = icon_tex != null
	if _item_name_label != null:
		_item_name_label.text = title_text
	if _item_desc_label != null:
		_item_desc_label.text = desc_text


func _find_slot_with_item(container: GameState.ContainerType, item: ItemData) -> int:
	if item == null:
		return -1
	var slots_data: Array[Dictionary] = GameState.get_container_slots(container)
	for i: int in range(slots_data.size()):
		if slots_data[i].get("item", null) == item:
			return i
	return -1


func _find_backpack_slot_with_item(item: ItemData) -> int:
	return _find_slot_with_item(GameState.ContainerType.BACKPACK, item)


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
	var hotbar_hud: CanvasLayer = GameState.get_hotbar_hud()
	if hotbar_hud != null and is_instance_valid(hotbar_hud):
		candidates.append(hotbar_hud)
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


func set_active_tab(tab_mode: TabMode) -> void:
	_active_tab = tab_mode
	var inv_vis: bool = _active_tab == TabMode.INVENTORY
	for ctrl: Control in [_character_pane, _backpack_card, _detail_panel, _hotbar_card]:
		if ctrl != null:
			ctrl.visible = inv_vis
	if _pertemanan_pane != null:
		_pertemanan_pane.visible = _active_tab == TabMode.PERTEMANAN
	if _hadiah_pane != null:
		_hadiah_pane.visible = _active_tab == TabMode.HADIAH

	if _inventory_tab_btn != null:
		_inventory_tab_btn.button_pressed = _active_tab == TabMode.INVENTORY
	if _pertemanan_tab_btn != null:
		_pertemanan_tab_btn.button_pressed = _active_tab == TabMode.PERTEMANAN
	if _hadiah_tab_btn != null:
		_hadiah_tab_btn.button_pressed = _active_tab == TabMode.HADIAH

	if _active_tab == TabMode.PERTEMANAN:
		_rebuild_pertemanan_pane()
	elif _active_tab == TabMode.HADIAH:
		_rebuild_hadiah_pane()
	else:
		_update_action_buttons()


func get_active_tab() -> TabMode:
	return _active_tab


func open_hadiah_for_npc(npc_id: StringName) -> void:
	_hadiah_selected_npc_id = npc_id
	_hadiah_detail_open = not npc_id.is_empty()
	set_active_tab(TabMode.HADIAH)


func get_hadiah_selected_npc_id() -> StringName:
	return _hadiah_selected_npc_id


func is_hadiah_detail_open() -> bool:
	return _hadiah_detail_open


func _on_relationship_changed(_npc_id: StringName, _state: Dictionary) -> void:
	if not is_open:
		return
	if _active_tab == TabMode.PERTEMANAN:
		_rebuild_pertemanan_pane()
	elif _active_tab == TabMode.HADIAH:
		_rebuild_hadiah_pane()


func _on_gift_delivered(_npc_id: StringName, _result: Dictionary) -> void:
	if not is_open:
		return
	if _active_tab == TabMode.PERTEMANAN:
		_rebuild_pertemanan_pane()
	elif _active_tab == TabMode.HADIAH:
		_rebuild_hadiah_pane()


func _get_sorted_living_profiles() -> Array[NpcProfile]:
	var profiles: Array[NpcProfile] = NpcManager.get_registered_profiles()
	profiles.sort_custom(func(a: NpcProfile, b: NpcProfile) -> bool:
		return a.display_name < b.display_name
	)
	return profiles


func _get_portrait_texture(profile: NpcProfile) -> Texture2D:
	if profile == null or profile.sprite_frames == null:
		return null
	if _portrait_cache.has(profile.npc_id):
		return _portrait_cache[profile.npc_id] as Texture2D
	var anim_name: StringName = &"idle f" if profile.sprite_frames.has_animation(&"idle f") else &"default"
	if not profile.sprite_frames.has_animation(anim_name) or profile.sprite_frames.get_frame_count(anim_name) <= 0:
		return null
	var full_tex: Texture2D = profile.sprite_frames.get_frame_texture(anim_name, 0)
	if full_tex == null:
		return null
	var atlas := AtlasTexture.new()
	atlas.atlas = full_tex
	atlas.region = Rect2(31, 20, 30, 36)
	_portrait_cache[profile.npc_id] = atlas
	return atlas


func _clear_children(container: Node) -> void:
	for child: Node in container.get_children():
		container.remove_child(child)
		child.queue_free()


func _rebuild_pertemanan_pane() -> void:
	if _pertemanan_pane == null:
		return
	_clear_children(_pertemanan_pane)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_pertemanan_pane.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.custom_minimum_size = Vector2(288, 0)
	vbox.add_theme_constant_override(&"separation", 4)
	scroll.add_child(vbox)

	for prof: NpcProfile in _get_sorted_living_profiles():
		var rel: Dictionary = GameState.get_relationship(prof.npc_id)
		var tier_name: String = String(rel.get("tier_name", "Stranger"))
		var points: int = int(rel.get("points", 0))
		var threshold: int = int(rel.get("tier_threshold", 25))
		var is_max: bool = bool(rel.get("is_max", false))

		var row_panel := ColorRect.new()
		row_panel.name = "RosterRow_%s" % String(prof.npc_id)
		row_panel.custom_minimum_size = Vector2(288, 46)
		row_panel.color = Color(0.84, 0.80, 0.74, 0.94)
		vbox.add_child(row_panel)

		var row_btn := Button.new()
		row_btn.name = "SelectNpc_%s" % String(prof.npc_id)
		row_btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row_btn.flat = true
		row_btn.pressed.connect(func() -> void: open_hadiah_for_npc(prof.npc_id))
		row_panel.add_child(row_btn)

		var port := TextureRect.new()
		port.position = Vector2(5, 5)
		port.size = Vector2(28, 36)
		port.mouse_filter = Control.MOUSE_FILTER_IGNORE
		port.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		port.texture = _get_portrait_texture(prof)
		row_panel.add_child(port)

		var name_lbl := Label.new()
		name_lbl.position = Vector2(39, 4)
		name_lbl.size = Vector2(180, 12)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.add_theme_font_size_override(&"font_size", 7)
		name_lbl.add_theme_color_override(&"font_color", Color(0.10, 0.12, 0.15, 1.0))
		name_lbl.text = "%s — %s" % [prof.display_name, tier_name]
		row_panel.add_child(name_lbl)

		var prog_bg := ColorRect.new()
		prog_bg.position = Vector2(39, 19)
		prog_bg.size = Vector2(168, 6)
		prog_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prog_bg.color = Color(0.62, 0.58, 0.52, 1.0)
		row_panel.add_child(prog_bg)

		var denom: int = maxi(1, threshold)
		var fill_ratio: float = 1.0 if is_max else clampf(float(points) / float(denom), 0.0, 1.0)
		var prog_fill := ColorRect.new()
		prog_fill.position = Vector2(1, 1)
		prog_fill.size = Vector2(roundf(166.0 * fill_ratio), 4.0)
		prog_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prog_fill.color = Color(0.84, 0.34, 0.44, 1.0) if int(rel.get("tier", 0)) >= GameState.RelationshipTier.DATING else Color(0.32, 0.68, 0.42, 1.0)
		prog_bg.add_child(prog_fill)

		var pts_lbl := Label.new()
		pts_lbl.position = Vector2(39, 28)
		pts_lbl.size = Vector2(190, 12)
		pts_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		pts_lbl.add_theme_font_size_override(&"font_size", 5)
		pts_lbl.add_theme_color_override(&"font_color", Color(0.24, 0.27, 0.30, 1.0))
		pts_lbl.text = "Friendship: MAX" if is_max else "Friendship: %d / %d" % [points, threshold]
		row_panel.add_child(pts_lbl)

		var thread: TextureRect = ThreadIndicatorScript.new() as TextureRect
		thread.position = Vector2(248, 12)
		thread.size = Vector2(32, 22)
		row_panel.add_child(thread)
		thread.call("apply_relationship", rel, false)


func _rebuild_hadiah_pane() -> void:
	if _hadiah_pane == null:
		return
	_clear_children(_hadiah_pane)

	if _hadiah_detail_open and not _hadiah_selected_npc_id.is_empty():
		_build_hadiah_detail_view(_hadiah_selected_npc_id)
		return
	_build_hadiah_character_list()


func _build_hadiah_character_list() -> void:
	var header := Label.new()
	header.position = Vector2(4, 2)
	header.size = Vector2(288, 12)
	header.add_theme_font_size_override(&"font_size", 6)
	header.add_theme_color_override(&"font_color", Color(0.16, 0.18, 0.21, 1.0))
	header.text = "Hadiah — Pilih Warga"
	_hadiah_pane.add_child(header)

	var hbox := HBoxContainer.new()
	hbox.name = "HadiahCharacterGrid"
	hbox.position = Vector2(6, 18)
	hbox.size = Vector2(284, 126)
	hbox.add_theme_constant_override(&"separation", 8)
	hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	_hadiah_pane.add_child(hbox)

	for prof: NpcProfile in _get_sorted_living_profiles():
		var card := ColorRect.new()
		card.custom_minimum_size = Vector2(86, 114)
		card.color = Color(0.84, 0.80, 0.74, 0.94)
		hbox.add_child(card)

		var btn := Button.new()
		btn.name = "HadiahNpc_%s" % String(prof.npc_id)
		btn.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		btn.flat = true
		btn.pressed.connect(func() -> void:
			_hadiah_selected_npc_id = prof.npc_id
			_hadiah_detail_open = true
			_rebuild_hadiah_pane()
		)
		card.add_child(btn)

		var port := TextureRect.new()
		port.position = Vector2(15, 10)
		port.size = Vector2(56, 72)
		port.mouse_filter = Control.MOUSE_FILTER_IGNORE
		port.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		port.texture = _get_portrait_texture(prof)
		card.add_child(port)

		var name_lbl := Label.new()
		name_lbl.position = Vector2(4, 88)
		name_lbl.size = Vector2(78, 18)
		name_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		name_lbl.add_theme_font_size_override(&"font_size", 7)
		name_lbl.add_theme_color_override(&"font_color", Color(0.10, 0.12, 0.15, 1.0))
		name_lbl.text = prof.display_name
		card.add_child(name_lbl)


func _build_hadiah_detail_view(npc_id: StringName) -> void:
	var target_prof: NpcProfile = null
	for prof: NpcProfile in _get_sorted_living_profiles():
		if prof.npc_id == npc_id:
			target_prof = prof
			break
	if target_prof == null:
		_hadiah_detail_open = false
		_build_hadiah_character_list()
		return

	var back_btn := Button.new()
	back_btn.name = "HadiahBackButton"
	back_btn.position = Vector2(4, 2)
	back_btn.size = Vector2(48, 15)
	back_btn.add_theme_font_size_override(&"font_size", 6)
	back_btn.text = "< Back"
	back_btn.pressed.connect(func() -> void:
		_hadiah_detail_open = false
		_rebuild_hadiah_pane()
	)
	_hadiah_pane.add_child(back_btn)

	var mini_port := TextureRect.new()
	mini_port.position = Vector2(58, 1)
	mini_port.size = Vector2(14, 17)
	mini_port.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mini_port.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mini_port.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mini_port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mini_port.texture = _get_portrait_texture(target_prof)
	_hadiah_pane.add_child(mini_port)

	var title_lbl := Label.new()
	title_lbl.position = Vector2(76, 3)
	title_lbl.size = Vector2(216, 13)
	title_lbl.add_theme_font_size_override(&"font_size", 7)
	title_lbl.add_theme_color_override(&"font_color", Color(0.10, 0.12, 0.15, 1.0))
	title_lbl.text = "Kesukaan Hadiah: %s" % target_prof.display_name
	_hadiah_pane.add_child(title_lbl)

	var scroll := ScrollContainer.new()
	scroll.position = Vector2(4, 21)
	scroll.size = Vector2(288, 128)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_hadiah_pane.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.name = "HadiahPreferenceList"
	vbox.custom_minimum_size = Vector2(284, 0)
	vbox.add_theme_constant_override(&"separation", 3)
	scroll.add_child(vbox)

	var discovered: Dictionary = GameState.get_discovered_gift_reactions(npc_id)
	for gift_item: ItemData in GameState.get_ordinary_gift_catalog_items():
		var row := ColorRect.new()
		row.name = "GiftPrefRow_%s" % String(gift_item.id)
		row.custom_minimum_size = Vector2(284, 18)
		row.color = Color(0.84, 0.80, 0.74, 0.94)
		vbox.add_child(row)

		var icon_rect := TextureRect.new()
		icon_rect.position = Vector2(4, 2)
		icon_rect.size = Vector2(14, 14)
		icon_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon_rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon_rect.texture = gift_item.icon
		row.add_child(icon_rect)

		var item_lbl := Label.new()
		item_lbl.position = Vector2(22, 3)
		item_lbl.size = Vector2(148, 12)
		item_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		item_lbl.add_theme_font_size_override(&"font_size", 6)
		item_lbl.add_theme_color_override(&"font_color", Color(0.10, 0.12, 0.15, 1.0))
		item_lbl.text = gift_item.display_name
		row.add_child(item_lbl)

		var reaction_key: StringName = StringName(discovered.get(gift_item.id, &""))
		var react_lbl := Label.new()
		react_lbl.position = Vector2(174, 3)
		react_lbl.size = Vector2(104, 12)
		react_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		react_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		react_lbl.add_theme_font_size_override(&"font_size", 6)
		react_lbl.add_theme_color_override(&"font_color", Color(0.18, 0.20, 0.25, 1.0))
		react_lbl.text = GameState.format_reaction_label(reaction_key)
		row.add_child(react_lbl)
