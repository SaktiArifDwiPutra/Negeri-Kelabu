class_name ServiceRequestData
extends Resource
## Data-driven template for a Jasa Warga neighborhood service request (Milestone A).
## Unresolved economic, expiration, and probability weight values remain configurable/TBD.

const CategoryDef := preload("res://scripts/service_app/service_request_category.gd")
const WeatherDef := preload("res://scripts/service_app/service_weather_adapter.gd")
const RewardDef := preload("res://scripts/service_app/service_reward_data.gd")

enum RequestScope {
	LOCATION_BOUND,
	CROSS_SCENE_NPC_LINKED,
}

enum CompletionLocationMode {
	DESIGNATED_LOCATION,
	ANY_NPC_SCENE,
}

enum DiscoveryTimeWindow {
	ANY,
	DAY,
	NIGHT,
	CUSTOM_HOURS,
}

@export var request_id: StringName = &""
@export var title: String = ""
@export_multiline var description: String = ""
@export var category: CategoryDef.Category = CategoryDef.Category.PERSONAL_ERRAND
@export var requester_npc_id: StringName = &""
@export_range(0, 99, 1) var min_phone_tier_level: int = 0
@export_range(0, 99, 1) var quality_tier: int = 0
@export var request_scope: RequestScope = RequestScope.LOCATION_BOUND
@export var completion_location_mode: CompletionLocationMode = CompletionLocationMode.DESIGNATED_LOCATION
@export var requires_npc_physical_presence: bool = true
@export var allow_when_off_scene: bool = false
@export var allowed_regions: Array[StringName] = []
@export var allowed_trigger_tags: Array[StringName] = []
@export var time_window: DiscoveryTimeWindow = DiscoveryTimeWindow.ANY
@export_range(0, 23, 1) var start_hour: int = 6
@export_range(0, 23, 1) var end_hour: int = 21
@export var weather_requirement: WeatherDef.WeatherRequirement = WeatherDef.WeatherRequirement.ANY
@export_range(0.0, 100.0, 0.01) var selection_weight: float = 1.0
@export var objective_type: StringName = &""
@export var objective_target_id: StringName = &""
@export_range(1, 999, 1) var objective_quantity: int = 1
@export var consumes_objective_items: bool = false
@export var required_shop_id: StringName = &""
@export var require_shop_purchase: bool = false
@export_range(0, 365, 1) var expiration_days: int = 0
@export var rewards: Array[RewardDef] = []


func requires_shop_purchase() -> bool:
	return require_shop_purchase or not required_shop_id.is_empty()


func matches_region_and_trigger(region_id: StringName, trigger_tags: Array[StringName]) -> bool:
	if region_id.is_empty():
		return false
	if not allowed_regions.is_empty() and not (region_id in allowed_regions):
		return false
	if not allowed_trigger_tags.is_empty():
		var matched_tag: bool = false
		for req_tag: StringName in allowed_trigger_tags:
			if req_tag in trigger_tags:
				matched_tag = true
				break
		if not matched_tag:
			return false
	return true


func matches_time(hour: int, day_phase: int) -> bool:
	match time_window:
		DiscoveryTimeWindow.ANY:
			return true
		DiscoveryTimeWindow.DAY:
			# Matches GameClock.DayPhase PAGI(0), SIANG(1), SORE(2)
			return day_phase == 0 or day_phase == 1 or day_phase == 2
		DiscoveryTimeWindow.NIGHT:
			# Matches GameClock.DayPhase MALAM(3), TENGAH_MALAM(4)
			return day_phase == 3 or day_phase == 4
		DiscoveryTimeWindow.CUSTOM_HOURS:
			var clamped_hour: int = clampi(hour, 0, 23)
			if start_hour <= end_hour:
				return clamped_hour >= start_hour and clamped_hour <= end_hour
			return clamped_hour >= start_hour or clamped_hour <= end_hour
		_:
			return false


func validate_data() -> Dictionary:
	var errors: Array[String] = []
	if request_id.is_empty():
		errors.append("ServiceRequestData requires a non-empty request_id.")
	if requester_npc_id.is_empty():
		errors.append("ServiceRequestData requires a non-empty requester_npc_id.")
	if not CategoryDef.is_valid_category(int(category)):
		errors.append("ServiceRequestData has an invalid category.")
	if min_phone_tier_level < 0 or quality_tier < 0:
		errors.append("ServiceRequestData phone/quality tier levels cannot be negative.")
	if is_nan(selection_weight) or is_inf(selection_weight) or selection_weight <= 0.0:
		errors.append("ServiceRequestData selection_weight must be > 0.0.")
	if objective_quantity <= 0:
		errors.append("ServiceRequestData objective_quantity must be >= 1.")
	if expiration_days < 0:
		errors.append("ServiceRequestData expiration_days cannot be negative.")
	if request_scope == RequestScope.LOCATION_BOUND and allowed_regions.is_empty():
		errors.append("LOCATION_BOUND requests must define at least one region in allowed_regions.")
	if requires_shop_purchase():
		if int(category) != CategoryDef.Category.PURCHASE_GOODS:
			errors.append("Only PURCHASE_GOODS requests may require shop purchase tracking.")
		if objective_target_id.is_empty():
			errors.append("Shop purchase requests must specify objective_target_id.")

	for i: int in range(rewards.size()):
		var reward: RewardDef = rewards[i]
		if reward == null:
			errors.append("ServiceRequestData rewards[%d] is null." % i)
			continue
		var r_val: Dictionary = reward.validate_data()
		if not bool(r_val.get("valid", false)):
			for err: String in r_val.get("errors", []):
				errors.append("rewards[%d]: %s" % [i, err])

	return {
		"valid": errors.is_empty(),
		"errors": errors,
	}
