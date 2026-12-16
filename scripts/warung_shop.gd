class_name WarungShopInteractable
extends Interactable
## Starter neighborhood warung counter Interactable opening WarungShopUI (GOAL 12).

@export var shop_id: StringName = &""
@export var shop_title: String = "Warung Kelabu"
@export var stock_items: Array[ItemData] = [
	preload("res://inventory/items/air_mineral.tres"),
	preload("res://inventory/items/apple.tres"),
	preload("res://inventory/items/kopi_hitam.tres"),
	preload("res://inventory/items/mie_instan.tres"),
	preload("res://inventory/items/nasi_bungkus.tres"),
	preload("res://inventory/items/cokelat.tres"),
	preload("res://inventory/items/bunga_mawar.tres"),
]


func _ready() -> void:
	super._ready()
	if prompt_text == "Interact":
		prompt_text = "Buy Warung"
	availability_check = _can_open_shop
	interacted.connect(_on_shop_interacted)


func _can_open_shop() -> bool:
	return (
		not stock_items.is_empty()
		and not SceneTransition.is_transitioning()
		and not GameState.is_modal_open()
		and not get_tree().paused
	)


func _on_shop_interacted(_actor: Node2D) -> void:
	if not _can_open_shop():
		return
	var effective_shop_id: StringName = shop_id
	if effective_shop_id.is_empty():
		effective_shop_id = StringName(shop_title.to_lower().replace(" ", "_"))
	GameState.open_shop(stock_items, shop_title, effective_shop_id)

