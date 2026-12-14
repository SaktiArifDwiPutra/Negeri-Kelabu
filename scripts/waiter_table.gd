class_name WaiterTable
extends Interactable
## Dining table interactable managing seated customer state, order request, and patience bar (GOAL 15).

signal table_interacted(table: WaiterTable)
signal customer_walked_out(table: WaiterTable)

enum TableState {
	EMPTY,
	WAITING_TO_ORDER,
	ORDER_TAKEN,
}

const GREEN_COLOR: Color = Color(0.24, 0.66, 0.30, 1.0)
const YELLOW_COLOR: Color = Color(0.86, 0.64, 0.14, 1.0)
const RED_COLOR: Color = Color(0.80, 0.20, 0.18, 1.0)
const SHEET_TEXTURE: Texture2D = preload("res://arts/environment/restaurant_interior_sheet.png")

@export var table_id: int = 1
@export var customer_offset: Vector2 = Vector2(-32, -4)
@export var badge_offset: Vector2 = Vector2(0, 12)

var state: TableState = TableState.EMPTY
var requested_dish_id: StringName = &""
var requested_dish_name: String = ""
var patience: float = 0.0
var max_patience: float = 28.0
var has_active_customer: bool = false

var _customer_sprite: Sprite2D = null
var _bubble_bg: ColorRect = null
var _dish_sprite: Sprite2D = null
var _patience_bg: ColorRect = null
var _patience_fill: ColorRect = null
var _table_badge: Label = null


func _ready() -> void:
	super._ready()
	_build_visuals()
	availability_check = _can_interact_table
	interacted.connect(_on_table_interacted)
	clear_table()


func _process(delta: float) -> void:
	if state == TableState.EMPTY or not has_active_customer:
		return
	if get_tree().paused:
		return

	patience = maxf(0.0, patience - delta)
	_update_patience_bar()
	if patience <= 0.0:
		_trigger_walkout()


func seat_customer(dish_id: StringName, dish_name: String, dish_atlas: Vector2i, customer_variant: int, patience_seconds: float) -> void:
	state = TableState.WAITING_TO_ORDER
	has_active_customer = true
	requested_dish_id = dish_id
	requested_dish_name = dish_name
	max_patience = maxf(1.0, patience_seconds)
	patience = max_patience

	if _customer_sprite != null:
		var cust_tex := AtlasTexture.new()
		cust_tex.atlas = SHEET_TEXTURE
		var col: int = 2 if (customer_variant % 2 == 0) else 3
		cust_tex.region = Rect2(col * 32, 2 * 32, 32, 32)
		_customer_sprite.texture = cust_tex
		_customer_sprite.visible = true

	if _dish_sprite != null:
		var dish_tex := AtlasTexture.new()
		dish_tex.atlas = SHEET_TEXTURE
		dish_tex.region = Rect2(dish_atlas.x * 32, dish_atlas.y * 32, 32, 32)
		_dish_sprite.texture = dish_tex

	if _bubble_bg != null:
		_bubble_bg.visible = true
	if _patience_bg != null:
		_patience_bg.visible = true

	_update_patience_bar()
	_refresh_prompt()


func mark_order_taken() -> void:
	if state == TableState.WAITING_TO_ORDER:
		state = TableState.ORDER_TAKEN
		_refresh_prompt()


func reopen_order_waiting() -> void:
	if has_active_customer and state == TableState.ORDER_TAKEN:
		state = TableState.WAITING_TO_ORDER
		_refresh_prompt()


func clear_table() -> void:
	state = TableState.EMPTY
	has_active_customer = false
	requested_dish_id = &""
	requested_dish_name = ""
	patience = 0.0
	if _customer_sprite != null:
		_customer_sprite.visible = false
	if _bubble_bg != null:
		_bubble_bg.visible = false
	if _patience_bg != null:
		_patience_bg.visible = false
	_refresh_prompt()


func get_patience_ratio() -> float:
	if max_patience <= 0.0:
		return 0.0
	return clampf(patience / max_patience, 0.0, 1.0)


func refresh_prompt_for_carry(carried_dish: Dictionary) -> void:
	if not has_active_customer:
		prompt_text = "Table %d" % table_id
		return
	if not carried_dish.is_empty():
		prompt_text = "Serve Table %d" % table_id
	elif state == TableState.WAITING_TO_ORDER:
		prompt_text = "Take Order (T%d)" % table_id
	else:
		prompt_text = "Waiting (T%d)" % table_id


func _can_interact_table() -> bool:
	return has_active_customer and not get_tree().paused


func _on_table_interacted(_actor: Node2D) -> void:
	table_interacted.emit(self)


func _trigger_walkout() -> void:
	clear_table()
	customer_walked_out.emit(self)


func _refresh_prompt() -> void:
	if not has_active_customer:
		prompt_text = "Table %d" % table_id
	elif state == TableState.WAITING_TO_ORDER:
		prompt_text = "Take Order (T%d)" % table_id
	else:
		prompt_text = "Waiting (T%d)" % table_id


func _update_patience_bar() -> void:
	if _patience_fill == null:
		return
	var ratio: float = get_patience_ratio()
	_patience_fill.size.x = 22.0 * ratio
	if ratio > 0.5:
		_patience_fill.color = GREEN_COLOR
	elif ratio > 0.25:
		_patience_fill.color = YELLOW_COLOR
	else:
		_patience_fill.color = RED_COLOR


func _build_visuals() -> void:
	_customer_sprite = Sprite2D.new()
	_customer_sprite.name = "CustomerSprite"
	_customer_sprite.position = customer_offset
	_customer_sprite.z_index = 1
	_customer_sprite.visible = false
	add_child(_customer_sprite)

	_bubble_bg = ColorRect.new()
	_bubble_bg.name = "OrderBubble"
	_bubble_bg.position = customer_offset + Vector2(-9, -29)
	_bubble_bg.size = Vector2(18, 18)
	_bubble_bg.color = Color(0.96, 0.94, 0.88, 0.96)
	_bubble_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bubble_bg.visible = false
	add_child(_bubble_bg)

	_dish_sprite = Sprite2D.new()
	_dish_sprite.name = "DishIcon"
	_dish_sprite.position = Vector2(9, 9)
	_dish_sprite.scale = Vector2(0.5, 0.5)
	_bubble_bg.add_child(_dish_sprite)

	_patience_bg = ColorRect.new()
	_patience_bg.name = "PatienceBarBg"
	_patience_bg.position = customer_offset + Vector2(-11, -34)
	_patience_bg.size = Vector2(22, 4)
	_patience_bg.color = Color(0.14, 0.16, 0.18, 0.92)
	_patience_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_patience_bg.visible = false
	add_child(_patience_bg)

	_patience_fill = ColorRect.new()
	_patience_fill.name = "PatienceFill"
	_patience_fill.position = Vector2(0, 0)
	_patience_fill.size = Vector2(22, 4)
	_patience_fill.color = GREEN_COLOR
	_patience_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_patience_bg.add_child(_patience_fill)

	_table_badge = Label.new()
	_table_badge.name = "TableNumber"
	_table_badge.position = badge_offset + Vector2(-10, -6)
	_table_badge.size = Vector2(20, 12)
	_table_badge.text = str(table_id)
	_table_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_table_badge.add_theme_font_size_override("font_size", 6)
	_table_badge.add_theme_color_override("font_color", Color(0.98, 0.96, 0.90, 1.0))
	_table_badge.add_theme_color_override("font_outline_color", Color(0.10, 0.10, 0.12, 1.0))
	_table_badge.add_theme_constant_override("outline_size", 2)
	add_child(_table_badge)
