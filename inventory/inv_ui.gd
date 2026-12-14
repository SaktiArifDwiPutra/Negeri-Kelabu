extends Control
## Persistent centered 4x3 backpack HUD and world-pickup toast overlay (GOAL 10).

const TOAST_NORMAL_COLOR: Color = Color(0.12, 0.14, 0.16, 1.0)
const TOAST_WARNING_COLOR: Color = Color(0.78, 0.12, 0.12, 1.0)
const DEFAULT_HINT_TITLE: String = "Backpack"
const DEFAULT_HINT_DESC: String = "Select an item to inspect details."

var is_open: bool = false
var _owns_tree_pause: bool = false
var _selected_index: int = -1
var _slots: Array[Node] = []

@onready var _backdrop_root: Control = $BackpackRoot
@onready var _grid: GridContainer = $BackpackRoot/Panel/GridContainer
@onready var _item_name_label: Label = $BackpackRoot/Panel/DetailPanel/DetailVBox/ItemNameLabel
@onready var _item_desc_label: Label = $BackpackRoot/Panel/DetailPanel/DetailVBox/ItemDescLabel
@onready var _pickup_toast: NinePatchRect = $PickupToast
@onready var _toast_label: Label = $PickupToast/ToastLabel
@onready var _toast_timer: Timer = $ToastTimer
@onready var _eat_button: Button = $BackpackRoot/Panel/DetailPanel/EatButton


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

	if _eat_button != null:
		_eat_button.pressed.connect(_on_eat_pressed)
		_eat_button.visible = false
	if _toast_timer != null:
		_toast_timer.timeout.connect(_on_toast_timer_timeout)
	if _pickup_toast != null:
		_pickup_toast.visible = false

	GameState.inventory_changed.connect(_on_inventory_changed)
	GameState.pickup_feedback.connect(_on_pickup_feedback)
	GameState.outfit_changed.connect(_on_outfit_changed)

	is_open = false
	_owns_tree_pause = false
	if _backdrop_root != null:
		_backdrop_root.visible = false
	_refresh_slots()
	_clear_selection()


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("inventory"):
		if is_open:
			close()
		else:
			open()
		get_viewport().set_input_as_handled()
	elif is_open and event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()
	elif is_open and (event.is_action_pressed("interact") or event.is_action_pressed("ui_accept")):
		if _selected_slot_can_act():
			_on_eat_pressed()
		get_viewport().set_input_as_handled()


func open() -> void:
	if is_open:
		return
	if SceneTransition.is_transitioning():
		return
	# Never stack over active NPC dialogue, WarungShopUI, ClinicDoctorUI, or another SceneTree pause owner.
	if get_tree().paused or GameState.is_modal_open():
		return

	_owns_tree_pause = true
	get_tree().paused = true
	is_open = true
	if _backdrop_root != null:
		_backdrop_root.visible = true
	_refresh_slots()
	_select_first_occupied_or_clear()


func close() -> void:
	if not is_open:
		if _backdrop_root != null:
			_backdrop_root.visible = false
		return

	is_open = false
	if _backdrop_root != null:
		_backdrop_root.visible = false
	_clear_selection()
	if _owns_tree_pause:
		_owns_tree_pause = false
		get_tree().paused = false


func select_slot(index: int) -> void:
	if index < 0 or index >= _slots.size():
		_clear_selection()
		return

	_selected_index = index
	for i: int in range(_slots.size()):
		if _slots[i].has_method("set_selected"):
			_slots[i].set_selected(i == index)
	_update_eat_button()

	var slot_data: Dictionary = GameState.get_inventory_slot(index)
	var item: ItemData = slot_data.get("item", null) as ItemData
	var qty: int = int(slot_data.get("quantity", 0))
	if item == null or qty <= 0:
		_set_detail_text("Empty Slot", DEFAULT_HINT_DESC)
		return

	var title: String = "%s (%s)" % [item.display_name, item.get_category_name()]
	if qty > 1:
		title = "%s x%d (%s)" % [item.display_name, qty, item.get_category_name()]
	var desc: String = item.description if not item.description.is_empty() else "No description."
	_set_detail_text(title, desc)


func _selected_slot_is_consumable() -> bool:
	if _selected_index < 0:
		return false
	var item: ItemData = GameState.get_inventory_slot(_selected_index).get("item", null) as ItemData
	return item != null and item.can_consume()


func _selected_slot_is_equippable() -> bool:
	if _selected_index < 0:
		return false
	var item: ItemData = GameState.get_inventory_slot(_selected_index).get("item", null) as ItemData
	return item != null and item.can_equip()


func _selected_slot_can_act() -> bool:
	return _selected_slot_is_consumable() or _selected_slot_is_equippable()


func _on_eat_pressed() -> void:
	if not is_open:
		return
	if _selected_slot_is_consumable():
		GameState.consume_food_at_slot(_selected_index)
	elif _selected_slot_is_equippable():
		GameState.equip_clothing_at_slot(_selected_index)
		_update_eat_button()


func _on_outfit_changed(_outfit_id: StringName) -> void:
	if is_open:
		_update_eat_button()


func _on_inventory_changed() -> void:
	_refresh_slots()
	if is_open and _selected_index >= 0:
		var slot_data: Dictionary = GameState.get_inventory_slot(_selected_index)
		if slot_data.is_empty():
			_clear_selection()
		else:
			select_slot(_selected_index)


func _on_slot_selected(slot_index: int) -> void:
	if not is_open:
		return
	select_slot(slot_index)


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
	for i: int in range(mini(slots_data.size(), _slots.size())):
		if _slots[i].has_method("update_slot"):
			_slots[i].update_slot(slots_data[i])


func _select_first_occupied_or_clear() -> void:
	var slots_data: Array[Dictionary] = GameState.get_inventory_slots()
	for i: int in range(slots_data.size()):
		if not slots_data[i].is_empty():
			select_slot(i)
			return
	_clear_selection()


func _clear_selection() -> void:
	_selected_index = -1
	for slot: Node in _slots:
		if slot.has_method("set_selected"):
			slot.set_selected(false)
	_set_detail_text(DEFAULT_HINT_TITLE, DEFAULT_HINT_DESC)
	_update_eat_button()


func _update_eat_button() -> void:
	if _eat_button == null:
		return
	if not is_open:
		_eat_button.visible = false
		return
	if _selected_slot_is_consumable():
		_eat_button.visible = true
		_eat_button.text = "Eat"
	elif _selected_slot_is_equippable():
		_eat_button.visible = true
		var item: ItemData = GameState.get_inventory_slot(_selected_index).get("item", null) as ItemData
		var is_equipped: bool = item != null and GameState.get_equipped_outfit() == item.outfit_id
		_eat_button.text = "Unequip" if is_equipped else "Equip"
	else:
		_eat_button.visible = false


func _set_detail_text(title_text: String, desc_text: String) -> void:
	if _item_name_label != null:
		_item_name_label.text = title_text
	if _item_desc_label != null:
		_item_desc_label.text = desc_text
