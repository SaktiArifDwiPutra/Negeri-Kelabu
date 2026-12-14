extends Panel
## Single equipment slot cell (e.g. Pakaian / BODY) inside InvUI with drag-and-drop support.

signal equip_slot_selected(equip_slot: ItemData.EquipSlot)
signal backpack_item_dropped(backpack_slot_index: int, target_equip_slot: ItemData.EquipSlot)

@export var equip_slot: ItemData.EquipSlot = ItemData.EquipSlot.BODY

var _current_item: ItemData = null

@onready var _slot_frame: NinePatchRect = $SlotFrame
@onready var _item_icon: TextureRect = $ItemIcon
@onready var _empty_hint: Label = $EmptyHint
@onready var _select_highlight: ColorRect = $SelectHighlight


func _ready() -> void:
	focus_mode = Control.FOCUS_ALL
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _slot_frame != null:
		_slot_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _item_icon != null:
		_item_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _empty_hint != null:
		_empty_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _select_highlight != null:
		_select_highlight.mouse_filter = Control.MOUSE_FILTER_IGNORE


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			grab_focus()
			equip_slot_selected.emit(equip_slot)
			accept_event()


func _get_drag_data(_at_position: Vector2) -> Variant:
	if _current_item == null:
		return null
	if not GameState.is_equip_slot_functional(equip_slot):
		return null
	if _current_item.icon != null:
		set_drag_preview(_create_drag_preview(_current_item.icon))
	return {
		"source_type": &"equipment",
		"equip_slot": equip_slot,
		"item": _current_item,
	}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	var payload: Dictionary = data as Dictionary
	if StringName(payload.get("source_type", &"")) != &"backpack":
		return false
	var slot_idx: int = int(payload.get("slot_index", -1))
	if slot_idx < 0:
		return false
	var item: ItemData = payload.get("item", null) as ItemData
	if item == null or not item.can_equip():
		return false
	return item.equip_slot == equip_slot and GameState.is_equip_slot_functional(equip_slot)


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(Vector2.ZERO, data):
		return
	var payload: Dictionary = data as Dictionary
	var slot_idx: int = int(payload.get("slot_index", -1))
	backpack_item_dropped.emit(slot_idx, equip_slot)


func update_equipped(item: ItemData) -> void:
	_current_item = item
	if _current_item == null:
		if _item_icon != null:
			_item_icon.texture = null
			_item_icon.visible = false
		if _empty_hint != null:
			_empty_hint.visible = true
		return

	if _item_icon != null:
		_item_icon.texture = _current_item.icon
		_item_icon.visible = _current_item.icon != null
	if _empty_hint != null:
		_empty_hint.visible = false


func set_selected(selected: bool) -> void:
	if _select_highlight != null:
		_select_highlight.visible = selected


func _create_drag_preview(icon: Texture2D) -> Control:
	var preview := TextureRect.new()
	preview.texture = icon
	preview.custom_minimum_size = Vector2(16, 16)
	preview.size = Vector2(16, 16)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return preview

