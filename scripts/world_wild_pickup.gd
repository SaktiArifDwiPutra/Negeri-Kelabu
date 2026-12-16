class_name WorldWildPickup
extends Node2D
## Daily-respawning outdoor wild exploration pickup for GOAL 20C (Mainan / Kue Stroberi).

@export var pickup_id: StringName = &""
@export var item_data: ItemData = null
@export var amount: int = 1

var _sprite: Sprite2D = null
var _interactable: Interactable = null
var _bob_phase: float = 0.0


func _ready() -> void:
	_setup_visual_and_interactable()
	if GameClock != null and GameClock.has_signal("date_changed") and not GameClock.date_changed.is_connected(_on_date_changed):
		GameClock.date_changed.connect(_on_date_changed)
	_refresh_availability()


func _process(delta: float) -> void:
	if _sprite == null or not visible:
		return
	_bob_phase += delta * 2.4
	_sprite.position.y = sin(_bob_phase) * 1.2


func _setup_visual_and_interactable() -> void:
	if _sprite == null:
		_sprite = Sprite2D.new()
		_sprite.name = "ItemIcon"
		_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_sprite.scale = Vector2(0.85, 0.85)
		add_child(_sprite)
	if item_data != null and item_data.icon != null:
		_sprite.texture = item_data.icon

	if _interactable == null:
		_interactable = Interactable.new()
		_interactable.name = "PickupInteractable"
		_interactable.collision_layer = 32
		_interactable.collision_mask = 0
		var label: String = item_data.display_name if item_data != null and not item_data.display_name.is_empty() else "Item"
		_interactable.prompt_text = "Pick %s" % label
		_interactable.prompt_offset = Vector2(0, -16)
		_interactable.availability_check = _can_collect
		var shape_node := CollisionShape2D.new()
		var circle := CircleShape2D.new()
		circle.radius = 14.0
		shape_node.shape = circle
		_interactable.add_child(shape_node)
		_interactable.interacted.connect(_on_interacted)
		add_child(_interactable)


func _can_collect() -> bool:
	if not visible or item_data == null:
		return false
	if GameState.is_wild_pickup_collected_today(pickup_id):
		return false
	if GameState.is_modal_open() or get_tree().paused:
		return false
	return true


func _refresh_availability() -> void:
	var already_taken: bool = GameState.is_wild_pickup_collected_today(pickup_id)
	visible = not already_taken
	if _interactable != null:
		_interactable.enabled = not already_taken


func _on_date_changed(_day: int, _month: int, _year: int) -> void:
	_refresh_availability()


func _on_interacted(_actor: Node2D) -> void:
	attempt_collect()


func attempt_collect() -> bool:
	if not _can_collect():
		return false
	var outcome: Dictionary = GameState.try_collect_world_item(item_data, amount)
	var collected: bool = bool(outcome.get("collected", false))
	var retained: bool = bool(outcome.get("retained", false))
	if retained:
		amount = maxi(1, int(outcome.get("remaining", amount)))
		return false
	GameState.mark_wild_pickup_collected_today(pickup_id)
	_refresh_availability()
	return collected

