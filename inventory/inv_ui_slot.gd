extends Panel
## Single slot cell inside InvUI displaying item icon, stack quantity, and selection highlight.

signal slot_selected(slot_index: int)
signal equipment_dropped(target_slot_index: int, payload: Dictionary)

var slot_index: int = -1
var _current_item: ItemData = null

@onready var _item_visual: Sprite2D = $CenterContainer/Panel/item_display
@onready var _select_highlight: ColorRect = $SelectHighlight
@onready var _count_label: Label = $CountLabel


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			grab_focus()
			slot_selected.emit(slot_index)
			accept_event()


func _get_drag_data(_at_position: Vector2) -> Variant:
	if _current_item == null or slot_index < 0:
		return null
	if _current_item.icon != null:
		var preview := TextureRect.new()
		preview.texture = _current_item.icon
		preview.custom_minimum_size = Vector2(16, 16)
		preview.size = Vector2(16, 16)
		preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
		preview.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		set_drag_preview(preview)
	return {
		"source_type": &"backpack",
		"slot_index": slot_index,
		"item": _current_item,
	}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if not (data is Dictionary):
		return false
	var payload: Dictionary = data as Dictionary
	if StringName(payload.get("source_type", &"")) != &"equipment":
		return false
	var item: ItemData = payload.get("item", null) as ItemData
	return item != null and item.can_equip()


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(Vector2.ZERO, data):
		return
	equipment_dropped.emit(slot_index, data as Dictionary)


func update_slot(slot_data: Dictionary) -> void:
	_current_item = slot_data.get("item", null) as ItemData
	var qty: int = int(slot_data.get("quantity", 0))
	if _current_item == null or qty <= 0:
		_current_item = null
		if _item_visual != null:
			_item_visual.visible = false
			_item_visual.texture = null
		if _count_label != null:
			_count_label.visible = false
			_count_label.text = ""
		return

	if _item_visual != null:
		_item_visual.texture = _current_item.icon
		_item_visual.scale = Vector2.ONE
		if _current_item.icon != null:
			var icon_size: Vector2 = _current_item.icon.get_size()
			var max_dim: float = maxf(icon_size.x, icon_size.y)
			if max_dim > 16.0:
				var fit_scale: float = 16.0 / max_dim
				_item_visual.scale = Vector2(fit_scale, fit_scale)
		_item_visual.visible = true
	if _count_label != null:
		if qty > 1:
			_count_label.text = str(qty)
			_count_label.visible = true
		else:
			_count_label.text = ""
			_count_label.visible = false


func set_selected(selected: bool) -> void:
	if _select_highlight != null:
		_select_highlight.visible = selected
