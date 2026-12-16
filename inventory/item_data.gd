class_name ItemData
extends Resource
## Metadata and stacking definition for backpack items across Negeri Kelabu (GOAL 10).

enum Category {
	FOOD,
	GIFT,
	CLOTHING,
	KEY,
	MATERIAL,
}

enum EquipSlot {
	NONE,
	HEAD,
	BODY,
	LEGS,
	FOOTWEAR,
}

const DEFAULT_MAX_STACK: int = 10

@export var id: StringName = &""
@export var display_name: String = ""
@export var icon: Texture2D
@export var category: Category = Category.MATERIAL
@export var equip_slot: EquipSlot = EquipSlot.NONE
@export var stackable: bool = true
@export_range(1, 99, 1) var max_stack: int = DEFAULT_MAX_STACK
@export var retain_in_world_if_inventory_full: bool = false
@export var is_story_or_quest_protected: bool = false
@export var is_dating_unlock_flower: bool = false
@export var hunger_restore: float = 0.0
@export var stamina_restore: float = 0.0
@export_range(0, 999999, 1) var buy_price: int = 0
## Explicit sell price when >= 0; -1 derives a conservative fallback (50% of buy_price) when sellable.
@export_range(-1, 999999, 1) var sell_price: int = -1
@export var outfit_id: StringName = &""
@export_multiline var description: String = ""


func can_consume() -> bool:
	return category == Category.FOOD and (hunger_restore > 0.0 or stamina_restore > 0.0)


func can_equip() -> bool:
	return category == Category.CLOTHING and not outfit_id.is_empty() and equip_slot != EquipSlot.NONE


func get_equip_slot_name() -> String:
	match equip_slot:
		EquipSlot.HEAD:
			return "Head"
		EquipSlot.BODY:
			return "Body"
		EquipSlot.LEGS:
			return "Legs"
		EquipSlot.FOOTWEAR:
			return "Footwear"
		_:
			return "None"


func get_effective_sell_price() -> int:
	if is_story_or_quest_protected:
		return 0
	if sell_price >= 0:
		return sell_price
	if buy_price > 0:
		return maxi(1, floori(float(buy_price) * 0.5))
	return 0


func get_effective_max_stack() -> int:
	if not stackable:
		return 1
	return maxi(1, max_stack)


func get_category_name() -> String:
	match category:
		Category.FOOD:
			return "Food"
		Category.GIFT:
			return "Gift"
		Category.CLOTHING:
			return "Clothing"
		Category.KEY:
			return "Key Item"
		_:
			return "Material"

