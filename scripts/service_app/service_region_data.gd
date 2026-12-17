class_name ServiceRegionData
extends Resource
## Regional capacity, cooldown, base discovery probability, and candidate pool config for Jasa Warga (Milestone A).
## All numeric balance fields remain configurable and TBD.

const RequestDef := preload("res://scripts/service_app/service_request_data.gd")
const PhoneTierDef := preload("res://scripts/service_app/phone_tier_data.gd")

@export var region_id: StringName = &""
@export var display_name: String = ""
@export_file("*.tscn") var scene_path: String = ""
@export_range(0, 50, 1) var base_daily_capacity: int = 0
## Hard upper daily cap when >= 0; -1 indicates unconfigured / no extra cap beyond base + bonus.
@export var hard_max_daily_capacity: int = -1
@export var allows_phone_capacity_bonus: bool = true
@export_range(0.0, 0.99, 0.01) var base_discovery_chance: float = 0.0
@export_range(0, 1440, 1) var trigger_cooldown_minutes: int = 0
@export var request_pool: Array[RequestDef] = []


func get_effective_daily_capacity(phone_tier: PhoneTierDef) -> int:
	var cap: int = maxi(0, base_daily_capacity)
	if allows_phone_capacity_bonus and phone_tier != null:
		cap += maxi(0, phone_tier.bonus_daily_capacity)
	if hard_max_daily_capacity >= 0:
		cap = mini(cap, hard_max_daily_capacity)
	return maxi(0, cap)


func get_valid_requests() -> Array[RequestDef]:
	var valid_list: Array[RequestDef] = []
	for req: RequestDef in request_pool:
		if req != null and bool(req.validate_data().get("valid", false)):
			valid_list.append(req)
	return valid_list


func validate_data() -> Dictionary:
	var errors: Array[String] = []
	if region_id.is_empty():
		errors.append("ServiceRegionData requires a non-empty region_id.")
	if base_daily_capacity < 0:
		errors.append("ServiceRegionData base_daily_capacity cannot be negative.")
	if hard_max_daily_capacity < -1:
		errors.append("ServiceRegionData hard_max_daily_capacity must be >= -1.")
	if is_nan(base_discovery_chance) or is_inf(base_discovery_chance) or base_discovery_chance < 0.0 or base_discovery_chance >= 1.0:
		errors.append("ServiceRegionData base_discovery_chance must be in [0.0, 1.0).")
	if trigger_cooldown_minutes < 0:
		errors.append("ServiceRegionData trigger_cooldown_minutes cannot be negative.")

	for i: int in range(request_pool.size()):
		var req: RequestDef = request_pool[i]
		if req == null:
			errors.append("request_pool[%d] is null." % i)
			continue
		var req_val: Dictionary = req.validate_data()
		if not bool(req_val.get("valid", false)):
			for err: String in req_val.get("errors", []):
				errors.append("request_pool[%d]: %s" % [i, err])

	return {
		"valid": errors.is_empty(),
		"errors": errors,
	}
