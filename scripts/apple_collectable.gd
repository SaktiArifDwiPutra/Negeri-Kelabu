extends StaticBody2D

@export var item_data: ItemData = preload("res://inventory/items/apple.tres")
@export var amount: int = 1

var _is_consumed: bool = false
var _pickup_interactable: Interactable = null


func _ready() -> void:
	fallfromtree()


func fallfromtree() -> void:
	$AnimationPlayer.play("fallingfromtree")
	await get_tree().create_timer(3).timeout
	await attempt_collect()


func attempt_collect() -> bool:
	if _is_consumed:
		return false

	var target_item: Variant = item_data
	if target_item == null:
		target_item = &"apple"
	var outcome: Dictionary = GameState.try_collect_world_item(target_item, amount)
	var collected: bool = bool(outcome.get("collected", false))
	var retained: bool = bool(outcome.get("retained", false))

	if retained:
		amount = maxi(1, int(outcome.get("remaining", amount)))
		_enable_retained_pickup()
		return false

	_is_consumed = true
	if _pickup_interactable != null:
		_pickup_interactable.enabled = false
	$AnimationPlayer.play("fade")
	await get_tree().create_timer(3).timeout
	queue_free()
	return collected


func _enable_retained_pickup() -> void:
	if _pickup_interactable != null:
		_pickup_interactable.enabled = true
		return

	var interactable: Interactable = Interactable.new()
	interactable.name = "RetainedPickupArea"
	interactable.position = Vector2(0, 18)
	var item_label: String = item_data.display_name if item_data != null and not item_data.display_name.is_empty() else "Item"
	interactable.prompt_text = "Pick %s" % item_label
	interactable.prompt_offset = Vector2(0, -18)

	var shape_node: CollisionShape2D = CollisionShape2D.new()
	var circle: CircleShape2D = CircleShape2D.new()
	circle.radius = 16.0
	shape_node.shape = circle
	interactable.add_child(shape_node)

	interactable.interacted.connect(_on_retained_interacted)
	add_child(interactable)
	_pickup_interactable = interactable


func _on_retained_interacted(_actor: Node2D) -> void:
	attempt_collect()
