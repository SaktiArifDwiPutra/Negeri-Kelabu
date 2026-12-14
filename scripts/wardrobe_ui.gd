extends Control
## Centered Wardrobe UI overlay inside GameState's WardrobeHud CanvasLayer (GOAL 16).

const DEFAULT_STATUS_TEXT: String = "Choose an outfit to wear."
const NORMAL_TEXT_COLOR: Color = Color(0.12, 0.14, 0.16, 1.0)
const EQUIPPED_TEXT_COLOR: Color = Color(0.14, 0.42, 0.22, 1.0)
const SUBTLE_TEXT_COLOR: Color = Color(0.28, 0.30, 0.34, 1.0)
const WARNING_TEXT_COLOR: Color = Color(0.76, 0.12, 0.12, 1.0)
const ROW_BG_COLOR: Color = Color(0.92, 0.88, 0.82, 0.92)

var is_open: bool = false
var _owns_tree_pause: bool = false

@onready var _wardrobe_root: Control = $WardrobeRoot
@onready var _close_button: Button = $WardrobeRoot/Panel/HeaderRow/CloseButton
@onready var _outfit_vbox: VBoxContainer = $WardrobeRoot/Panel/ScrollContainer/OutfitVBox
@onready var _status_label: Label = $WardrobeRoot/Panel/StatusBar/StatusLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _close_button != null:
		_close_button.pressed.connect(close)
	GameState.outfit_changed.connect(_on_outfit_changed)
	GameState.equipment_changed.connect(_on_equipment_changed)
	GameState.inventory_changed.connect(_on_inventory_changed)

	is_open = false
	_owns_tree_pause = false
	if _wardrobe_root != null:
		_wardrobe_root.visible = false
	_set_status(DEFAULT_STATUS_TEXT)


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open_wardrobe() -> bool:
	if is_open:
		return false
	if SceneTransition.is_transitioning():
		return false
	if GameState.is_modal_open() or get_tree().paused:
		return false

	_owns_tree_pause = true
	get_tree().paused = true
	is_open = true
	_rebuild_rows()
	_set_status(DEFAULT_STATUS_TEXT)

	if _wardrobe_root != null:
		_wardrobe_root.visible = true
	return true


func close() -> void:
	if not is_open:
		if _wardrobe_root != null:
			_wardrobe_root.visible = false
		return

	is_open = false
	if _wardrobe_root != null:
		_wardrobe_root.visible = false
	if _owns_tree_pause:
		_owns_tree_pause = false
		get_tree().paused = false


func _on_equip_default_pressed() -> void:
	if not is_open:
		return
	var res: Dictionary = GameState.unequip_outfit()
	if bool(res.get("ok", false)):
		_set_status("Equipped Default Outfit.", false)
	elif String(res.get("reason", "")) == "backpack_full":
		_set_status("Backpack Full! Free a slot to unequip.", true)
	else:
		_set_status("Cannot unequip outfit.", true)
	_rebuild_rows()


func _on_equip_item_pressed(item: ItemData) -> void:
	if not is_open or item == null:
		return
	if GameState.get_equipped_outfit() == item.outfit_id:
		var unequip_res: Dictionary = GameState.unequip_slot(item.equip_slot)
		if bool(unequip_res.get("ok", false)):
			_set_status("Unequipped %s." % item.display_name, false)
		elif String(unequip_res.get("reason", "")) == "backpack_full":
			_set_status("Backpack Full! Free a slot to unequip.", true)
		else:
			_set_status("Cannot unequip %s." % item.display_name, true)
	else:
		var res: Dictionary = GameState.equip_outfit(item.outfit_id)
		if bool(res.get("ok", false)):
			_set_status("Equipped %s." % item.display_name, false)
		else:
			_set_status("Cannot equip %s." % item.display_name, true)
	_rebuild_rows()


func _on_outfit_changed(_outfit_id: StringName) -> void:
	if is_open:
		_rebuild_rows()


func _on_equipment_changed(_equip_slot: ItemData.EquipSlot, _item: ItemData) -> void:
	if is_open:
		_rebuild_rows()


func _on_inventory_changed() -> void:
	if is_open:
		_rebuild_rows()


func _rebuild_rows() -> void:
	if _outfit_vbox == null:
		return
	for child: Node in _outfit_vbox.get_children():
		_outfit_vbox.remove_child(child)
		child.queue_free()

	var current_id: StringName = GameState.get_equipped_outfit()
	_outfit_vbox.add_child(_create_default_row(current_id.is_empty()))

	var owned: Array[ItemData] = GameState.get_owned_outfits()
	for item: ItemData in owned:
		_outfit_vbox.add_child(_create_item_row(item, current_id == item.outfit_id))


func _create_default_row(is_equipped: bool) -> Control:
	var row_bg := ColorRect.new()
	row_bg.custom_minimum_size = Vector2(0, 20)
	row_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_bg.color = ROW_BG_COLOR

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 4
	hbox.offset_top = 2
	hbox.offset_right = -4
	hbox.offset_bottom = -2
	hbox.add_theme_constant_override("separation", 4)
	row_bg.add_child(hbox)

	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text = "Default Outfit"
	label.add_theme_font_size_override("font_size", 6)
	label.add_theme_color_override("font_color", EQUIPPED_TEXT_COLOR if is_equipped else NORMAL_TEXT_COLOR)
	hbox.add_child(label)

	var btn := Button.new()
	btn.name = "Equip_default"
	btn.custom_minimum_size = Vector2(44, 14)
	btn.focus_mode = Control.FOCUS_NONE
	btn.text = "Equipped" if is_equipped else "Wear"
	btn.disabled = is_equipped
	btn.add_theme_font_size_override("font_size", 6)
	btn.pressed.connect(_on_equip_default_pressed)
	hbox.add_child(btn)

	return row_bg


func _create_item_row(item: ItemData, is_equipped: bool) -> Control:
	var row_bg := ColorRect.new()
	row_bg.custom_minimum_size = Vector2(0, 20)
	row_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_bg.color = ROW_BG_COLOR

	var hbox := HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 4
	hbox.offset_top = 2
	hbox.offset_right = -4
	hbox.offset_bottom = -2
	hbox.add_theme_constant_override("separation", 4)
	row_bg.add_child(hbox)

	var icon_rect := TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(14, 14)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture = item.icon
	hbox.add_child(icon_rect)

	var label := Label.new()
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.text = item.display_name
	label.add_theme_font_size_override("font_size", 6)
	label.add_theme_color_override("font_color", EQUIPPED_TEXT_COLOR if is_equipped else NORMAL_TEXT_COLOR)
	hbox.add_child(label)

	var btn := Button.new()
	btn.name = "Equip_%s" % String(item.outfit_id)
	btn.custom_minimum_size = Vector2(44, 14)
	btn.focus_mode = Control.FOCUS_NONE
	btn.text = "Unequip" if is_equipped else "Equip"
	btn.add_theme_font_size_override("font_size", 6)
	btn.pressed.connect(_on_equip_item_pressed.bind(item))
	hbox.add_child(btn)

	return row_bg


func _set_status(message: String, is_warning: bool = false) -> void:
	if _status_label != null:
		_status_label.text = message
		_status_label.add_theme_color_override("font_color", WARNING_TEXT_COLOR if is_warning else NORMAL_TEXT_COLOR)
		_status_label.add_theme_color_override("font_color", SUBTLE_TEXT_COLOR)

