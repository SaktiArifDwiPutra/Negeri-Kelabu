extends Panel
## Single slot cell displaying item icon, stack quantity, optional key hint, and drag-and-drop support.

signal slot_selected(slot_index: int)
signal slot_clicked(container_type: GameState.ContainerType, slot_index: int, button_index: int, shift_pressed: bool)
signal slot_dropped(target_container: GameState.ContainerType, target_index: int, payload: Dictionary)
signal equipment_dropped(target_slot_index: int, payload: Dictionary)

@export var container_type: GameState.ContainerType = GameState.ContainerType.BACKPACK

var slot_index: int = -1
var _current_item: ItemData = null

@onready var _item_visual: Sprite2D = $CenterContainer/Panel/item_display
@onready var _select_highlight: ColorRect = $SelectHighlight
@onready var _count_label: Label = $CountLabel
@onready var _key_hint_label: Label = get_node_or_null("KeyHintLabel") as Label


func _ready() -> void:
	if _key_hint_label != null:
		_key_hint_label.add_theme_font_size_override(&"font_size", 5)
		_key_hint_label.add_theme_color_override(&"font_color", Color.WHITE)
		_key_hint_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
		_key_hint_label.add_theme_constant_override(&"outline_size", 2)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if not mb.pressed:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT:
			grab_focus()
			slot_selected.emit(slot_index)
			slot_clicked.emit(container_type, slot_index, MOUSE_BUTTON_LEFT, mb.shift_pressed)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_RIGHT:
			slot_clicked.emit(container_type, slot_index, MOUSE_BUTTON_RIGHT, mb.shift_pressed)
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
	var src_type: StringName = &"hotbar" if container_type == GameState.ContainerType.HOTBAR else &"backpack"
	return {
		"source_type": src_type,
		"container_type": container_type,
		"slot_index": slot_index,
		"item": _current_item,
	}


func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	if slot_index < 0 or not (data is Dictionary):
		return false
	var payload: Dictionary = data as Dictionary
	var src_type: StringName = StringName(payload.get("source_type", &""))
	var item: ItemData = payload.get("item", null) as ItemData
	if item == null:
		return false
	if src_type == &"equipment":
		return container_type == GameState.ContainerType.BACKPACK and item.can_equip()
	if src_type == &"backpack" or src_type == &"hotbar":
		return int(payload.get("slot_index", -1)) >= 0
	return false


func _drop_data(_at_position: Vector2, data: Variant) -> void:
	if not _can_drop_data(Vector2.ZERO, data):
		return
	var payload: Dictionary = data as Dictionary
	var src_type: StringName = StringName(payload.get("source_type", &""))
	if src_type == &"equipment":
		equipment_dropped.emit(slot_index, payload)
		return
	slot_dropped.emit(container_type, slot_index, payload)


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


func set_key_hint(text: String) -> void:
	if _key_hint_label == null:
		return
	_key_hint_label.text = text
	_key_hint_label.visible = not text.is_empty()
