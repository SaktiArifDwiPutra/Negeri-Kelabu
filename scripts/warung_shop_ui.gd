extends Control
## Centered Warung Buy UI overlay running inside GameState's WarungShopHud CanvasLayer (GOAL 12).

const DEFAULT_STATUS_TEXT: String = "Click Buy to purchase 1 item."
const NORMAL_TEXT_COLOR: Color = Color(0.12, 0.14, 0.16, 1.0)
const SUBTLE_TEXT_COLOR: Color = Color(0.28, 0.30, 0.34, 1.0)
const WARNING_TEXT_COLOR: Color = Color(0.76, 0.12, 0.12, 1.0)
const ROW_BG_COLOR: Color = Color(0.92, 0.88, 0.82, 0.92)

var is_open: bool = false
var _owns_tree_pause: bool = false
var _stock_items: Array[ItemData] = []
var _row_entries: Array[Dictionary] = []
var _current_shop_id: StringName = &""

@onready var _shop_root: Control = $ShopRoot
@onready var _title_label: Label = $ShopRoot/Panel/HeaderRow/TitleLabel
@onready var _balance_label: Label = $ShopRoot/Panel/HeaderRow/BalanceLabel
@onready var _close_button: Button = $ShopRoot/Panel/HeaderRow/CloseButton
@onready var _stock_vbox: VBoxContainer = $ShopRoot/Panel/ScrollContainer/StockVBox
@onready var _status_label: Label = $ShopRoot/Panel/StatusBar/StatusLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _close_button != null:
		_close_button.pressed.connect(close)

	is_open = false
	_owns_tree_pause = false
	if _shop_root != null:
		_shop_root.visible = false
	_set_status(DEFAULT_STATUS_TEXT, false)


func _exit_tree() -> void:
	_disconnect_game_state_signals()


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open_shop(stock_items: Array, shop_title: String = "Warung Kelabu", p_shop_id: StringName = &"") -> bool:
	if is_open:
		return false
	if SceneTransition.is_transitioning():
		return false
	if GameState.is_modal_open() or get_tree().paused:
		return false

	_owns_tree_pause = true
	get_tree().paused = true
	is_open = true
	_connect_game_state_signals()
	_current_shop_id = p_shop_id if not p_shop_id.is_empty() else StringName(shop_title.to_lower().replace(" ", "_"))
	_stock_items.clear()
	for entry: Variant in stock_items:
		var item_res: ItemData = entry as ItemData
		if item_res != null:
			_stock_items.append(item_res)

	if _title_label != null:
		_title_label.text = shop_title
	_refresh_balance()
	_rebuild_rows()
	_set_status(DEFAULT_STATUS_TEXT, false)

	if _shop_root != null:
		_shop_root.visible = true
	return true


func close() -> void:
	_disconnect_game_state_signals()
	if not is_open:
		if _shop_root != null:
			_shop_root.visible = false
		return

	is_open = false
	_row_entries.clear()
	if _shop_root != null:
		_shop_root.visible = false
	if _owns_tree_pause:
		_owns_tree_pause = false
		get_tree().paused = false


func _on_buy_pressed(item: ItemData) -> void:
	if not is_open or item == null:
		return
	var result: Dictionary = GameState.purchase_item(item, 1, _current_shop_id)
	var reason: String = String(result.get("reason", ""))
	if bool(result.get("purchased", false)):
		_set_status("Bought 1 %s (-%d %s)" % [item.display_name, int(result.get("cost", 0)), GameState.CURRENCY_SYMBOL], false)
	elif reason == "insufficient_funds":
		_set_status("Not enough %s!" % GameState.CURRENCY_SYMBOL, true)
	elif reason == "backpack_full":
		_set_status("Backpack Full!", true)
	else:
		_set_status("Cannot purchase item.", true)
	_refresh_balance()
	_refresh_prices()


func _on_money_changed(_new_amount: int) -> void:
	if is_open:
		_refresh_balance()
		_refresh_prices()


func _on_service_discounts_changed() -> void:
	if is_open:
		_refresh_prices()


func _connect_game_state_signals() -> void:
	if GameState == null:
		return
	if not GameState.money_changed.is_connected(_on_money_changed):
		GameState.money_changed.connect(_on_money_changed)
	if not GameState.service_discounts_changed.is_connected(_on_service_discounts_changed):
		GameState.service_discounts_changed.connect(_on_service_discounts_changed)


func _disconnect_game_state_signals() -> void:
	if GameState == null:
		return
	if GameState.money_changed.is_connected(_on_money_changed):
		GameState.money_changed.disconnect(_on_money_changed)
	if GameState.service_discounts_changed.is_connected(_on_service_discounts_changed):
		GameState.service_discounts_changed.disconnect(_on_service_discounts_changed)


func _refresh_balance() -> void:
	if _balance_label != null:
		_balance_label.text = GameState.get_formatted_money()


func _refresh_prices() -> void:
	for entry: Dictionary in _row_entries:
		var item: ItemData = entry.get("item", null) as ItemData
		var price_label: Label = entry.get("price_label", null) as Label
		if item == null or price_label == null or not is_instance_valid(price_label):
			continue
		var price_info: Dictionary = GameState.get_effective_item_price(item, _current_shop_id)
		var effective_price: int = int(price_info.get("final_price", item.buy_price))
		price_label.text = "%d %s" % [effective_price, GameState.CURRENCY_SYMBOL]
		var affordable: bool = GameState.can_afford(effective_price)
		price_label.add_theme_color_override("font_color", NORMAL_TEXT_COLOR if affordable else WARNING_TEXT_COLOR)


func _set_status(message: String, is_warning: bool) -> void:
	if _status_label != null:
		_status_label.text = message
		_status_label.add_theme_color_override("font_color", WARNING_TEXT_COLOR if is_warning else NORMAL_TEXT_COLOR)


func _rebuild_rows() -> void:
	if _stock_vbox == null:
		return
	_row_entries.clear()
	for child: Node in _stock_vbox.get_children():
		_stock_vbox.remove_child(child)
		child.queue_free()

	for item: ItemData in _stock_items:
		if item == null:
			continue
		_stock_vbox.add_child(_create_stock_row(item))


func _create_stock_row(item: ItemData) -> Control:
	var row_bg: ColorRect = ColorRect.new()
	row_bg.custom_minimum_size = Vector2(0, 20)
	row_bg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row_bg.color = ROW_BG_COLOR

	var hbox: HBoxContainer = HBoxContainer.new()
	hbox.set_anchors_preset(Control.PRESET_FULL_RECT)
	hbox.offset_left = 3
	hbox.offset_top = 2
	hbox.offset_right = -3
	hbox.offset_bottom = -2
	hbox.add_theme_constant_override("separation", 3)
	row_bg.add_child(hbox)

	var icon_rect: TextureRect = TextureRect.new()
	icon_rect.custom_minimum_size = Vector2(14, 14)
	icon_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon_rect.texture = item.icon
	hbox.add_child(icon_rect)

	var info_vbox: VBoxContainer = VBoxContainer.new()
	info_vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_vbox.add_theme_constant_override("separation", -2)
	hbox.add_child(info_vbox)

	var name_label: Label = Label.new()
	name_label.text = item.display_name
	name_label.add_theme_font_size_override("font_size", 6)
	name_label.add_theme_color_override("font_color", NORMAL_TEXT_COLOR)
	info_vbox.add_child(name_label)

	var restore_label: Label = Label.new()
	restore_label.text = _format_restore_summary(item)
	restore_label.add_theme_font_size_override("font_size", 5)
	restore_label.add_theme_color_override("font_color", SUBTLE_TEXT_COLOR)
	info_vbox.add_child(restore_label)

	var price_info: Dictionary = GameState.get_effective_item_price(item, _current_shop_id)
	var effective_price: int = int(price_info.get("final_price", item.buy_price))
	var price_label: Label = Label.new()
	price_label.custom_minimum_size = Vector2(34, 0)
	price_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	price_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	price_label.text = "%d %s" % [effective_price, GameState.CURRENCY_SYMBOL]
	price_label.add_theme_font_size_override("font_size", 6)
	var affordable: bool = GameState.can_afford(effective_price)
	price_label.add_theme_color_override("font_color", NORMAL_TEXT_COLOR if affordable else WARNING_TEXT_COLOR)
	hbox.add_child(price_label)
	_row_entries.append({"item": item, "price_label": price_label})

	var buy_btn: Button = Button.new()
	buy_btn.name = "Buy_%s" % String(item.id)
	buy_btn.custom_minimum_size = Vector2(24, 14)
	buy_btn.focus_mode = Control.FOCUS_NONE
	buy_btn.text = "Buy"
	buy_btn.add_theme_font_size_override("font_size", 6)
	buy_btn.pressed.connect(_on_buy_pressed.bind(item))
	hbox.add_child(buy_btn)

	return row_bg


func _format_restore_summary(item: ItemData) -> String:
	var parts: Array[String] = []
	if item.hunger_restore > 0.0:
		parts.append("+%d HNG" % roundi(item.hunger_restore))
	if item.stamina_restore > 0.0:
		parts.append("+%d STM" % roundi(item.stamina_restore))
	if parts.is_empty():
		return item.get_category_name()
	return " ".join(parts)
