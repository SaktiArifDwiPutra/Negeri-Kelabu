class_name PhoneTierData
extends Resource
## Optional mobile phone capability tier definition (Milestone A data contract).
## Unresolved prices, modifiers, and capacity bonuses default to 0 / TBD.

const CategoryDef := preload("res://scripts/service_app/service_request_category.gd")

@export var tier_id: StringName = &""
@export_range(0, 99, 1) var tier_level: int = 0
@export var display_name: String = ""
@export var is_starter: bool = false
@export_range(0, 9999999, 1) var buy_price: int = 0
@export_range(0.0, 0.99, 0.01) var discovery_chance_modifier: float = 0.0
@export_range(0, 50, 1) var bonus_daily_capacity: int = 0
@export_range(0, 99, 1) var max_quality_tier: int = 0
@export var unlocked_categories: Array[CategoryDef.Category] = []
@export_multiline var description: String = ""


func allows_category(category: int) -> bool:
	if not CategoryDef.is_valid_category(category):
		return false
	if unlocked_categories.is_empty():
		return not CategoryDef.is_special_category(category)
	return category in unlocked_categories


func validate_data() -> Dictionary:
	var errors: Array[String] = []
	if tier_id.is_empty():
		errors.append("PhoneTierData requires a non-empty tier_id.")
	if tier_level < 0:
		errors.append("PhoneTierData tier_level cannot be negative.")
	if buy_price < 0:
		errors.append("PhoneTierData buy_price cannot be negative.")
	if is_nan(discovery_chance_modifier) or is_inf(discovery_chance_modifier) or discovery_chance_modifier < 0.0 or discovery_chance_modifier >= 1.0:
		errors.append("PhoneTierData discovery_chance_modifier must be in [0.0, 1.0).")
	if bonus_daily_capacity < 0:
		errors.append("PhoneTierData bonus_daily_capacity cannot be negative.")
	if max_quality_tier < 0:
		errors.append("PhoneTierData max_quality_tier cannot be negative.")
	return {
		"valid": errors.is_empty(),
		"errors": errors,
	}
