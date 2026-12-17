class_name ServiceDiscoveryEngine
extends RefCounted
## Centralized Jasa Warga discovery, visit/cooldown tracking, daily cap, NPC availability, and Weather engine (Milestone A).
## Pure backend engine: owns JSON-compatible runtime primitives and never opens UI or implements GOAL 22 Save/Load.

signal request_discovered(record: Dictionary)
signal discovery_evaluated(result: Dictionary)
signal service_daily_reset(day_index: int)
signal service_state_changed()
signal request_accepted(record: Dictionary)
signal request_rejected(record: Dictionary)
signal request_cancelled(record: Dictionary)
signal request_expired(record: Dictionary)
signal request_ready(record: Dictionary)
signal request_completed(record: Dictionary, claim_result: Dictionary)
signal special_offer_accepted(record: Dictionary)
signal special_offer_declined(npc_id: StringName, request_id: StringName)

enum CooldownPolicy {
	TRIGGER_ONLY,
	REGIONAL_ONLY,
	HYBRID,
}

enum CrossSceneDiscoveryPolicy {
	REQUIRE_CURRENT_REGION,
	REQUIRE_SCHEDULED_IN_REGION_TODAY,
	ALLOW_AUTHORED_LINKED_REGION,
}

const CategoryDef := preload("res://scripts/service_app/service_request_category.gd")
const RngDef := preload("res://scripts/service_app/service_rng_provider.gd")
const WeatherDef := preload("res://scripts/service_app/service_weather_adapter.gd")
const RegionDef := preload("res://scripts/service_app/service_region_data.gd")
const RequestDef := preload("res://scripts/service_app/service_request_data.gd")
const RewardDef := preload("res://scripts/service_app/service_reward_data.gd")
const PhoneTierDef := preload("res://scripts/service_app/phone_tier_data.gd")

const DEFAULT_HARD_PROBABILITY_CAP: float = 0.95
const DEFAULT_EXIT_HYSTERESIS_MSEC: int = 250
const MINUTES_PER_DAY: int = 1440
const NPC_SCHEDULE_AT_DESTINATION: int = 0
const NPC_SCHEDULE_MOVING_TO_EXIT: int = 2
const NPC_SCHEDULE_UNAVAILABLE_FALLBACK: int = 3

const STATE_DISCOVERED: String = "discovered"
const STATE_ACCEPTED: String = "accepted"
const STATE_READY_TO_CLAIM: String = "ready_to_claim"
const STATE_COMPLETED: String = "completed"
const STATE_REJECTED: String = "rejected"
const STATE_CANCELLED: String = "cancelled"
const STATE_EXPIRED: String = "expired"
const MAX_DAILY_SPECIAL_REQUESTS: int = 1
const DEFAULT_SPECIAL_EXPIRATION_DAYS: int = 2
const MAX_DAILY_SPECIAL_COMMISSIONS: int = 1
const DEFAULT_SPECIAL_COMMISSION_EXPIRATION_DAYS: int = 3
const COMMISSION_MIN_PHONE_TIER_LEVEL: int = 2

## Configurable policies reflecting unresolved design decisions (not hardcoded final gameplay rules).
var cooldown_policy: CooldownPolicy = CooldownPolicy.TRIGGER_ONLY
var regional_spacing_cooldown_minutes: int = 0
var cross_scene_policy: CrossSceneDiscoveryPolicy = CrossSceneDiscoveryPolicy.REQUIRE_CURRENT_REGION
var hard_probability_cap: float = DEFAULT_HARD_PROBABILITY_CAP
var exit_hysteresis_msec: int = DEFAULT_EXIT_HYSTERESIS_MSEC

var _rng_provider: RngDef = RngDef.create_random()
var _weather_adapter: WeatherDef = WeatherDef.new()
var _clock_provider: Callable = Callable()
var _npc_availability_provider: Callable = Callable()
var _global_lock_provider: Callable = Callable()
var _time_msec_provider: Callable = Callable()
var _item_count_provider: Callable = Callable()
var _item_consume_provider: Callable = Callable()

var _regions: Dictionary = {} # StringName -> ServiceRegionData
var _phone_tiers: Dictionary = {} # StringName -> PhoneTierData
var _request_templates: Dictionary = {} # StringName -> ServiceRequestData
var _special_offer_templates: Dictionary = {} # StringName -> ServiceRequestData

## Persistent JSON-compatible runtime state (ready for future GOAL 22 serialization without Save/Load code here).
var _has_phone: bool = false
var _equipped_phone_tier_id: String = ""
var _owned_phone_tier_ids: Array[String] = []
var _last_reset_day_index: int = -1
var _region_daily_discovered_counts: Dictionary = {} # String -> int
var _npc_daily_generated_ids: Dictionary = {} # String -> Array[String]
var _npc_daily_declined_special_ids: Dictionary = {} # String -> Array[String]
var _daily_special_requests_count: int = 0
var _daily_special_commissions_count: int = 0
var _trigger_cooldowns: Dictionary = {} # String -> Dictionary {"until_total_minutes": int}
var _region_cooldowns: Dictionary = {} # String -> int (until_total_minutes)
var _discovered_requests: Array[Dictionary] = []
var _next_instance_seq: int = 1
var _next_accepted_seq: int = 1

## Ephemeral per-scene visit & exit hysteresis tracking (cleared on scene change, never clears persistent daily caps).
var _trigger_sessions: Dictionary = {} # String -> Dictionary
## Ephemeral debug-only preview state; never persisted in get_state_snapshot() and never overwrites production state.
var _debug_preview_active: bool = false
var _debug_preview_tier_id: StringName = &""


func _init() -> void:
	_last_reset_day_index = _query_calendar_day_index()


func set_rng_provider(provider: RngDef) -> void:
	_rng_provider = provider if provider != null else RngDef.create_random()


func get_rng_provider() -> RngDef:
	return _rng_provider


func set_weather_adapter(adapter: WeatherDef) -> void:
	_weather_adapter = adapter if adapter != null else WeatherDef.new()


func get_weather_adapter() -> WeatherDef:
	return _weather_adapter


func set_clock_provider(provider: Callable) -> void:
	_clock_provider = provider


func set_npc_availability_provider(provider: Callable) -> void:
	_npc_availability_provider = provider


func set_global_lock_provider(provider: Callable) -> void:
	_global_lock_provider = provider


func set_time_msec_provider(provider: Callable) -> void:
	_time_msec_provider = provider


func set_item_count_provider(provider: Callable) -> void:
	_item_count_provider = provider


func set_item_consume_provider(provider: Callable) -> void:
	_item_consume_provider = provider


func register_phone_tier(tier: PhoneTierDef) -> bool:
	if tier == null or not bool(tier.validate_data().get("valid", false)):
		return false
	_phone_tiers[tier.tier_id] = tier
	return true


func clear_phone_tiers() -> void:
	_phone_tiers.clear()


func has_phone_tier(tier_id: StringName) -> bool:
	return not tier_id.is_empty() and _phone_tiers.has(tier_id)


func register_region(region: RegionDef) -> bool:
	if region == null or not bool(region.validate_data().get("valid", false)):
		return false
	_regions[region.region_id] = region
	for req: RequestDef in region.get_valid_requests():
		_request_templates[req.request_id] = req
	return true


func register_request_template(req: RequestDef) -> bool:
	if req == null or not bool(req.validate_data().get("valid", false)):
		return false
	_request_templates[req.request_id] = req
	return true


func register_special_request_offer(req: RequestDef) -> bool:
	if req == null or not bool(req.validate_data().get("valid", false)):
		return false
	if not CategoryDef.is_special_category(int(req.category)):
		return false
	_request_templates[req.request_id] = req
	_special_offer_templates[req.request_id] = req
	return true


func register_special_commission_offer(req: RequestDef) -> bool:
	if req == null or int(req.category) != CategoryDef.Category.SPECIAL_COMMISSION:
		return false
	return register_special_request_offer(req)


func clear_regions() -> void:
	_regions.clear()
	_request_templates.clear()
	_special_offer_templates.clear()


func get_region(region_id: StringName) -> RegionDef:
	return _regions.get(region_id, null) as RegionDef


func get_registered_regions() -> Array[RegionDef]:
	var out: Array[RegionDef] = []
	for key: Variant in _regions.keys():
		var reg: RegionDef = _regions.get(key, null) as RegionDef
		if reg != null:
			out.append(reg)
	out.sort_custom(func(a: RegionDef, b: RegionDef) -> bool:
		return String(a.region_id) < String(b.region_id)
	)
	return out


func get_region_by_scene_path(scene_path: String) -> RegionDef:
	var clean_path: String = scene_path.strip_edges()
	if clean_path.is_empty():
		return null
	for reg: RegionDef in get_registered_regions():
		if reg.scene_path == clean_path:
			return reg
	return null


func set_phone_unlocked(unlocked: bool, tier_id: StringName = &"") -> bool:
	if not unlocked:
		_has_phone = false
		_equipped_phone_tier_id = ""
		service_state_changed.emit()
		return true

	if not tier_id.is_empty():
		var tier: PhoneTierDef = _phone_tiers.get(tier_id, null) as PhoneTierDef
		if tier == null:
			return false
		var tid_str: String = String(tier_id)
		if not (tid_str in _owned_phone_tier_ids):
			_owned_phone_tier_ids.append(tid_str)
		_equipped_phone_tier_id = tid_str
	elif _equipped_phone_tier_id.is_empty():
		return false

	_has_phone = true
	service_state_changed.emit()
	return true


func equip_phone_tier(tier_id: StringName) -> bool:
	return bool(switch_owned_phone_tier(tier_id).get("ok", false))


func has_real_phone() -> bool:
	return _has_phone


func is_phone_tier_owned(tier_id: StringName) -> bool:
	if not _has_phone or tier_id.is_empty():
		return false
	return String(tier_id) in _owned_phone_tier_ids


func get_owned_phone_tier_ids() -> Array[StringName]:
	var out: Array[StringName] = []
	if not _has_phone:
		return out
	for tid: String in _owned_phone_tier_ids:
		if not tid.is_empty():
			out.append(StringName(tid))
	return out


func get_registered_phone_tiers() -> Array[PhoneTierDef]:
	var out: Array[PhoneTierDef] = []
	for key: Variant in _phone_tiers.keys():
		var tier: PhoneTierDef = _phone_tiers.get(key, null) as PhoneTierDef
		if tier != null:
			out.append(tier)
	out.sort_custom(func(a: PhoneTierDef, b: PhoneTierDef) -> bool:
		if a.tier_level != b.tier_level:
			return a.tier_level < b.tier_level
		return String(a.tier_id) < String(b.tier_id)
	)
	return out


func switch_owned_phone_tier(tier_id: StringName) -> Dictionary:
	if not _has_phone:
		return {"ok": false, "reason": "no_real_phone"}
	if tier_id.is_empty() or not _phone_tiers.has(tier_id):
		return {"ok": false, "reason": "tier_not_registered"}
	var tid_str: String = String(tier_id)
	if not (tid_str in _owned_phone_tier_ids):
		return {"ok": false, "reason": "tier_not_owned"}
	_equipped_phone_tier_id = tid_str
	service_state_changed.emit()
	return {
		"ok": true,
		"reason": "ok",
		"tier_id": tid_str,
		"equipped_tier_id": _equipped_phone_tier_id,
	}


func can_purchase_phone_tier(tier_id: StringName, current_money: int) -> Dictionary:
	if not _has_phone:
		return {"ok": false, "reason": "no_real_phone"}
	if tier_id.is_empty() or not _phone_tiers.has(tier_id):
		return {"ok": false, "reason": "tier_not_registered"}
	var tier: PhoneTierDef = _phone_tiers.get(tier_id, null) as PhoneTierDef
	if tier == null or not bool(tier.validate_data().get("valid", false)):
		return {"ok": false, "reason": "invalid_tier_data"}
	if tier.is_starter or tier.tier_level <= 0:
		return {"ok": false, "reason": "cannot_purchase_starter_tier"}
	var tid_str: String = String(tier_id)
	if tid_str in _owned_phone_tier_ids:
		return {"ok": false, "reason": "already_owned"}

	var required_prev_level: int = tier.tier_level - 1
	var has_prerequisite: bool = false
	for owned_id: String in _owned_phone_tier_ids:
		var owned_tier: PhoneTierDef = _phone_tiers.get(StringName(owned_id), null) as PhoneTierDef
		if owned_tier != null and owned_tier.tier_level == required_prev_level:
			has_prerequisite = true
			break
	if not has_prerequisite:
		return {
			"ok": false,
			"reason": "prerequisite_tier_missing",
			"required_tier_level": required_prev_level,
		}

	if current_money < tier.buy_price:
		return {
			"ok": false,
			"reason": "insufficient_funds",
			"price": tier.buy_price,
		}
	return {
		"ok": true,
		"reason": "ok",
		"tier_id": tid_str,
		"tier_level": tier.tier_level,
		"price": tier.buy_price,
	}


func commit_phone_tier_purchase(tier_id: StringName, simulate_failure_for_test: bool = false) -> bool:
	var tier: PhoneTierDef = _phone_tiers.get(tier_id, null) as PhoneTierDef
	var check_price: int = tier.buy_price if tier != null else 0
	var check: Dictionary = can_purchase_phone_tier(tier_id, maxi(0, check_price))
	if not bool(check.get("ok", false)):
		return false
	if simulate_failure_for_test:
		return false
	var tid_str: String = String(tier_id)
	if not (tid_str in _owned_phone_tier_ids):
		_owned_phone_tier_ids.append(tid_str)
	_equipped_phone_tier_id = tid_str
	service_state_changed.emit()
	return true


func has_phone() -> bool:
	return _has_phone or (_debug_preview_active and OS.is_debug_build())


func is_debug_phone_preview_active() -> bool:
	return _debug_preview_active and OS.is_debug_build()


func set_debug_phone_preview(enabled: bool, tier_id: StringName = &"starter_used") -> bool:
	if not OS.is_debug_build():
		return false
	if enabled:
		if tier_id.is_empty() or not _phone_tiers.has(tier_id):
			return false
		_debug_preview_active = true
		_debug_preview_tier_id = tier_id
	else:
		_debug_preview_active = false
		_debug_preview_tier_id = &""
	service_state_changed.emit()
	return true


func get_equipped_phone_tier() -> PhoneTierDef:
	if _has_phone and not _equipped_phone_tier_id.is_empty():
		return _phone_tiers.get(StringName(_equipped_phone_tier_id), null) as PhoneTierDef
	if _debug_preview_active and OS.is_debug_build() and not _debug_preview_tier_id.is_empty():
		return _phone_tiers.get(_debug_preview_tier_id, null) as PhoneTierDef
	return null


func _get_real_equipped_phone_tier() -> PhoneTierDef:
	if _has_phone and not _equipped_phone_tier_id.is_empty():
		return _phone_tiers.get(StringName(_equipped_phone_tier_id), null) as PhoneTierDef
	return null


func get_daily_special_requests_remaining() -> int:
	sync_daily_reset()
	return maxi(0, MAX_DAILY_SPECIAL_REQUESTS - _daily_special_requests_count)


func is_special_quota_available() -> bool:
	return get_daily_special_requests_remaining() > 0


func get_daily_special_commissions_remaining() -> int:
	sync_daily_reset()
	return maxi(0, MAX_DAILY_SPECIAL_COMMISSIONS - _daily_special_commissions_count)


func is_commission_quota_available() -> bool:
	return get_daily_special_commissions_remaining() > 0


func has_npc_declined_special_today(npc_id: StringName, request_id: StringName) -> bool:
	sync_daily_reset()
	var ids: Array = _npc_daily_declined_special_ids.get(String(npc_id), [])
	return String(request_id) in ids


func reset_state(clear_registrations: bool = false) -> void:
	_has_phone = false
	_equipped_phone_tier_id = ""
	_owned_phone_tier_ids.clear()
	_debug_preview_active = false
	_debug_preview_tier_id = &""
	_region_daily_discovered_counts.clear()
	_npc_daily_generated_ids.clear()
	_npc_daily_declined_special_ids.clear()
	_daily_special_requests_count = 0
	_daily_special_commissions_count = 0
	_trigger_cooldowns.clear()
	_region_cooldowns.clear()
	_discovered_requests.clear()
	_trigger_sessions.clear()
	_next_instance_seq = 1
	_next_accepted_seq = 1
	_last_reset_day_index = _query_calendar_day_index()
	if clear_registrations:
		_regions.clear()
		_phone_tiers.clear()
		_request_templates.clear()
		_special_offer_templates.clear()
		cooldown_policy = CooldownPolicy.TRIGGER_ONLY
		regional_spacing_cooldown_minutes = 0
		cross_scene_policy = CrossSceneDiscoveryPolicy.REQUIRE_CURRENT_REGION
	service_state_changed.emit()


func sync_daily_reset(day_index_override: int = -1) -> bool:
	var current_day: int = day_index_override if day_index_override >= 1 else _query_calendar_day_index()
	if _last_reset_day_index < 0:
		_last_reset_day_index = current_day
		return false
	if current_day <= _last_reset_day_index:
		return false

	_last_reset_day_index = current_day
	_region_daily_discovered_counts.clear()
	_npc_daily_generated_ids.clear()
	_npc_daily_declined_special_ids.clear()
	_daily_special_requests_count = 0
	_daily_special_commissions_count = 0
	expire_overdue_requests(current_day)
	service_daily_reset.emit(current_day)
	service_state_changed.emit()
	return true


func expire_overdue_requests(day_index_override: int = -1) -> Array[Dictionary]:
	var current_day: int = day_index_override if day_index_override >= 1 else _query_calendar_day_index()
	var expired_records: Array[Dictionary] = []
	var any_changed: bool = false
	for i: int in range(_discovered_requests.size()):
		var rec: Dictionary = _discovered_requests[i]
		var st: String = String(rec.get("state", ""))
		if st != STATE_DISCOVERED and st != STATE_ACCEPTED:
			continue
		var exp_day: int = int(rec.get("expires_day_index", -1))
		if exp_day > 0 and current_day > exp_day:
			rec["state"] = STATE_EXPIRED
			rec["expired_day_index"] = current_day
			_discovered_requests[i] = rec
			var copy: Dictionary = rec.duplicate(true)
			expired_records.append(copy)
			request_expired.emit(copy.duplicate(true))
			any_changed = true
	if any_changed:
		service_state_changed.emit()
	return expired_records


func on_scene_changed() -> void:
	_trigger_sessions.clear()


func on_trigger_exited(trigger_id: StringName, region_id: StringName) -> void:
	var key: String = _make_trigger_key(region_id, trigger_id)
	var now_ms: int = _query_time_msec()
	var sess: Dictionary = _trigger_sessions.get(key, {
		"in_trigger": false,
		"evaluated_in_visit": false,
		"last_exit_msec": -1,
	})
	sess["in_trigger"] = false
	sess["last_exit_msec"] = now_ms
	_trigger_sessions[key] = sess


func get_region_daily_count(region_id: StringName) -> int:
	sync_daily_reset()
	return int(_region_daily_discovered_counts.get(String(region_id), 0))


func get_region_effective_cap(region_id: StringName) -> int:
	var region: RegionDef = get_region(region_id)
	if region == null:
		return 0
	return region.get_effective_daily_capacity(get_equipped_phone_tier())


func get_discovered_requests() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rec: Dictionary in _discovered_requests:
		out.append(rec.duplicate(true))
	return out


func get_requests_by_state(state_filter: String = "") -> Array[Dictionary]:
	sync_daily_reset()
	var out: Array[Dictionary] = []
	for rec: Dictionary in _discovered_requests:
		if state_filter.is_empty() or String(rec.get("state", "")) == state_filter:
			out.append(rec.duplicate(true))
	return out


func get_request_record(instance_id: String) -> Dictionary:
	sync_daily_reset()
	var idx: int = _find_request_index(instance_id)
	if idx < 0:
		return {}
	return (_discovered_requests[idx] as Dictionary).duplicate(true)


func accept_request(instance_id: String) -> Dictionary:
	var current_day: int = _query_calendar_day_index()
	sync_daily_reset(current_day)
	var idx: int = _find_request_index(instance_id)
	if idx < 0:
		return {"ok": false, "reason": "not_found"}
	var rec: Dictionary = _discovered_requests[idx]
	var cur_state: String = String(rec.get("state", ""))
	if cur_state == STATE_EXPIRED:
		return {"ok": false, "reason": "expired", "state": cur_state}
	if cur_state != STATE_DISCOVERED:
		return {"ok": false, "reason": "invalid_state", "state": cur_state}

	rec["state"] = STATE_ACCEPTED
	rec["accepted_day_index"] = current_day
	rec["accepted_order"] = _next_accepted_seq
	_next_accepted_seq += 1
	if not rec.has("progress"):
		rec["progress"] = 0
	_discovered_requests[idx] = rec
	var copy: Dictionary = rec.duplicate(true)
	request_accepted.emit(copy.duplicate(true))
	service_state_changed.emit()
	return {"ok": true, "reason": "ok", "record": copy}


func reject_request(instance_id: String) -> Dictionary:
	var current_day: int = _query_calendar_day_index()
	sync_daily_reset(current_day)
	var idx: int = _find_request_index(instance_id)
	if idx < 0:
		return {"ok": false, "reason": "not_found"}
	var rec: Dictionary = _discovered_requests[idx]
	var cur_state: String = String(rec.get("state", ""))
	if cur_state != STATE_DISCOVERED:
		return {"ok": false, "reason": "invalid_state", "state": cur_state}

	rec["state"] = STATE_REJECTED
	rec["rejected_day_index"] = current_day
	_discovered_requests[idx] = rec
	var copy: Dictionary = rec.duplicate(true)
	request_rejected.emit(copy.duplicate(true))
	service_state_changed.emit()
	return {"ok": true, "reason": "ok", "record": copy}


func cancel_request(instance_id: String) -> Dictionary:
	var current_day: int = _query_calendar_day_index()
	sync_daily_reset(current_day)
	var idx: int = _find_request_index(instance_id)
	if idx < 0:
		return {"ok": false, "reason": "not_found"}
	var rec: Dictionary = _discovered_requests[idx]
	var cur_state: String = String(rec.get("state", ""))
	if cur_state != STATE_ACCEPTED and cur_state != STATE_READY_TO_CLAIM:
		return {"ok": false, "reason": "invalid_state", "state": cur_state}

	rec["state"] = STATE_CANCELLED
	rec["cancelled_day_index"] = current_day
	_discovered_requests[idx] = rec
	var copy: Dictionary = rec.duplicate(true)
	request_cancelled.emit(copy.duplicate(true))
	service_state_changed.emit()
	return {"ok": true, "reason": "ok", "record": copy}


func evaluate_objective(instance_id: String, check_completion_location: bool = false) -> Dictionary:
	var current_day: int = _query_calendar_day_index()
	sync_daily_reset(current_day)
	var idx: int = _find_request_index(instance_id)
	if idx < 0:
		return {"ok": false, "reason": "not_found", "met": false}
	var rec: Dictionary = _discovered_requests[idx]
	var cur_state: String = String(rec.get("state", ""))
	if cur_state == STATE_EXPIRED:
		return {"ok": false, "reason": "expired", "met": false}
	if cur_state != STATE_ACCEPTED and cur_state != STATE_READY_TO_CLAIM:
		return {"ok": false, "reason": "invalid_state", "met": false, "state": cur_state}

	var req_qty: int = maxi(1, int(rec.get("objective_quantity", 1)))
	var obj_type: String = String(rec.get("objective_type", "")).to_lower()
	var target_id: StringName = StringName(rec.get("objective_target_id", ""))
	var tmpl: RequestDef = _request_templates.get(StringName(rec.get("request_id", "")), null) as RequestDef
	var consumes_items: bool = bool(rec.get("consumes_objective_items", tmpl.consumes_objective_items if tmpl != null else false))
	var tracks_shop_purchase: bool = _requires_purchase_tracking(rec)
	var is_item_objective: bool = (not tracks_shop_purchase) and (not target_id.is_empty()) and ((obj_type in ["purchase_goods", "collect_item", "deliver_item"]) or consumes_items)
	var current_progress: int = clampi(int(rec.get("progress", 0)), 0, req_qty)
	var obj_met: bool = false
	if cur_state == STATE_READY_TO_CLAIM:
		obj_met = true
		current_progress = req_qty
	elif tracks_shop_purchase:
		obj_met = current_progress >= req_qty
		if not obj_met:
			return {
				"ok": false,
				"reason": "objective_incomplete",
				"met": false,
				"progress": current_progress,
				"required": req_qty,
			}
		if consumes_items:
			var inv_count: int = _query_item_count(target_id)
			if inv_count < req_qty:
				return {
					"ok": false,
					"reason": "insufficient_objective_items",
					"met": false,
					"progress": current_progress,
					"required": req_qty,
					"inventory_count": inv_count,
				}
	elif is_item_objective:
		current_progress = _query_item_count(target_id)
		obj_met = current_progress >= req_qty
	else:
		obj_met = current_progress >= req_qty

	if not obj_met:
		return {
			"ok": false,
			"reason": "objective_incomplete",
			"met": false,
			"progress": current_progress,
			"required": req_qty,
		}

	if check_completion_location:
		var loc_check: Dictionary = _validate_completion_location(rec)
		if not bool(loc_check.get("ok", false)):
			return {
				"ok": false,
				"reason": String(loc_check.get("reason", "completion_location_invalid")),
				"met": true,
				"progress": current_progress,
				"required": req_qty,
			}

	return {
		"ok": true,
		"reason": "ok",
		"met": true,
		"progress": current_progress,
		"required": req_qty,
		"is_item_objective": is_item_objective,
	}


func update_request_progress(
	instance_id: String,
	new_progress: int,
	auto_mark_ready: bool = true,
	item_consume_cb: Callable = Callable()
) -> Dictionary:
	var current_day: int = _query_calendar_day_index()
	sync_daily_reset(current_day)
	var idx: int = _find_request_index(instance_id)
	if idx < 0:
		return {"ok": false, "reason": "not_found"}
	var rec: Dictionary = _discovered_requests[idx]
	var cur_state: String = String(rec.get("state", ""))
	if cur_state != STATE_ACCEPTED:
		return {"ok": false, "reason": "invalid_state", "state": cur_state}

	var req_qty: int = maxi(1, int(rec.get("objective_quantity", 1)))
	var clamped_progress: int = clampi(new_progress, 0, req_qty)
	var prev_progress: int = int(rec.get("progress", 0))
	var tmpl: RequestDef = _request_templates.get(StringName(rec.get("request_id", "")), null) as RequestDef
	var consumes_items: bool = bool(rec.get("consumes_objective_items", tmpl.consumes_objective_items if tmpl != null else false))

	rec["progress"] = clamped_progress
	_discovered_requests[idx] = rec

	if auto_mark_ready and clamped_progress >= req_qty:
		var ready_res: Dictionary = mark_request_ready_to_claim(instance_id, true, item_consume_cb)
		if not bool(ready_res.get("ok", false)) and consumes_items:
			rec = _discovered_requests[idx]
			rec["progress"] = prev_progress
			_discovered_requests[idx] = rec
		return ready_res

	service_state_changed.emit()
	return {"ok": true, "reason": "ok", "record": rec.duplicate(true)}


func mark_request_ready_to_claim(
	instance_id: String,
	check_completion_location: bool = true,
	item_consume_cb: Callable = Callable()
) -> Dictionary:
	var current_day: int = _query_calendar_day_index()
	sync_daily_reset(current_day)
	var idx: int = _find_request_index(instance_id)
	if idx < 0:
		return {"ok": false, "reason": "not_found"}
	var rec: Dictionary = _discovered_requests[idx]
	var cur_state: String = String(rec.get("state", ""))
	if cur_state == STATE_READY_TO_CLAIM:
		return {"ok": true, "reason": "already_ready", "record": rec.duplicate(true)}
	if cur_state != STATE_ACCEPTED:
		return {"ok": false, "reason": "invalid_state", "state": cur_state}

	# 1. Validate objective completion and completion location BEFORE any item consumption.
	var eval_res: Dictionary = evaluate_objective(instance_id, check_completion_location)
	if not bool(eval_res.get("ok", false)):
		return eval_res

	var tmpl: RequestDef = _request_templates.get(StringName(rec.get("request_id", "")), null) as RequestDef
	var consumes_items: bool = bool(rec.get("consumes_objective_items", tmpl.consumes_objective_items if tmpl != null else false))
	var target_id: StringName = StringName(rec.get("objective_target_id", ""))
	var req_qty: int = maxi(1, int(rec.get("objective_quantity", 1)))

	# 2. Validate item consumption requirement and callback validity strictly before consuming.
	if consumes_items:
		if target_id.is_empty():
			return {"ok": false, "reason": "invalid_consume_target", "state": cur_state}
		if _query_item_count(target_id) < req_qty:
			return {"ok": false, "reason": "insufficient_objective_items", "state": cur_state}
		var effective_consume_cb: Callable = _resolve_item_consume_cb(item_consume_cb)
		if not effective_consume_cb.is_valid():
			return {"ok": false, "reason": "missing_item_consume_callback", "state": cur_state}
		var consumed_res: Variant = effective_consume_cb.call(target_id, req_qty)
		if not _is_consume_success(consumed_res):
			return {"ok": false, "reason": "item_consume_failed", "state": cur_state}

	# 3. Transition state strictly AFTER all objective, location, and item-consumption steps succeed.
	rec["progress"] = req_qty
	rec["state"] = STATE_READY_TO_CLAIM
	rec["ready_day_index"] = current_day
	_discovered_requests[idx] = rec
	var copy: Dictionary = rec.duplicate(true)
	request_ready.emit(copy.duplicate(true))
	service_state_changed.emit()
	return {"ok": true, "reason": "ok", "record": copy}


func claim_request_rewards(
	instance_id: String,
	bundle_executor: Callable = Callable(),
	simulate_failure_after_items: bool = false
) -> Dictionary:
	var current_day: int = _query_calendar_day_index()
	sync_daily_reset(current_day)
	var idx: int = _find_request_index(instance_id)
	if idx < 0:
		return {"ok": false, "reason": "not_found"}
	var rec: Dictionary = _discovered_requests[idx]
	var cur_state: String = String(rec.get("state", ""))
	if cur_state == STATE_COMPLETED:
		return {"ok": false, "reason": "already_completed"}
	if cur_state != STATE_READY_TO_CLAIM:
		return {"ok": false, "reason": "not_ready", "state": cur_state}

	var money_total: int = 0
	var item_bundle: Array[Dictionary] = []
	var vouchers: Array[Dictionary] = []
	var access_vouchers: Array[Dictionary] = []
	var rewards_arr: Array = rec.get("rewards", [])

	for entry: Variant in rewards_arr:
		if not (entry is Dictionary):
			return {"ok": false, "reason": "invalid_reward_entry"}
		var r: Dictionary = entry as Dictionary
		var r_type: int = int(r.get("reward_type", -1))
		match r_type:
			RewardDef.RewardType.MONEY:
				var amt: int = int(r.get("amount", 0))
				if amt < 0:
					return {"ok": false, "reason": "invalid_money_reward"}
				money_total += amt
			RewardDef.RewardType.ITEM, RewardDef.RewardType.FOOD:
				var item_id: String = String(r.get("item_id", ""))
				var qty: int = int(r.get("item_quantity", 0))
				if item_id.is_empty() or qty <= 0:
					return {"ok": false, "reason": "invalid_item_reward"}
				item_bundle.append({"item_id": StringName(item_id), "quantity": qty})
			RewardDef.RewardType.SHOP_DISCOUNT:
				var shop_id: String = String(r.get("discount_target_shop_id", ""))
				var pct: float = float(r.get("discount_percent", 0.0))
				var uses: int = int(r.get("discount_uses", 0))
				var unlimited_uses: bool = bool(r.get("discount_unlimited_uses", false))
				var v_days: int = int(r.get("discount_valid_days", 0))
				var target_cat: int = int(r.get("discount_target_category", -1))
				var disc_val: Dictionary = RewardDef.validate_discount_params(StringName(shop_id), pct, uses, v_days, unlimited_uses, target_cat)
				if not bool(disc_val.get("valid", false)):
					return {"ok": false, "reason": "invalid_discount_reward"}
				vouchers.append({
					"shop_id": StringName(shop_id),
					"discount_percent": pct,
					"uses": uses,
					"unlimited_uses": unlimited_uses,
					"valid_days": v_days,
					"target_category": target_cat,
				})
			RewardDef.RewardType.ACCESS_VOUCHER:
				var av_id: StringName = StringName(r.get("access_voucher_id", ""))
				var av_target: StringName = StringName(r.get("access_target_id", ""))
				var av_days: int = int(r.get("access_valid_days", 7))
				var av_val: Dictionary = RewardDef.validate_access_voucher_params(av_id, av_target, av_days)
				if not bool(av_val.get("valid", false)):
					return {"ok": false, "reason": "invalid_access_voucher_reward"}
				access_vouchers.append({
					"access_voucher_id": av_id,
					"target_id": av_target,
					"valid_days": av_days,
				})
			RewardDef.RewardType.OTHER:
				pass
			_:
				return {"ok": false, "reason": "unknown_reward_type"}

	if not bundle_executor.is_valid():
		return {"ok": false, "reason": "missing_reward_executor"}

	var exec_res: Variant
	if access_vouchers.is_empty():
		exec_res = bundle_executor.call(
			money_total,
			item_bundle,
			vouchers,
			current_day,
			instance_id,
			simulate_failure_after_items
		)
	else:
		exec_res = bundle_executor.call(
			money_total,
			item_bundle,
			vouchers,
			current_day,
			instance_id,
			simulate_failure_after_items,
			access_vouchers
		)
	if not (exec_res is Dictionary) or not bool((exec_res as Dictionary).get("ok", false)):
		var fail_reason: String = String((exec_res as Dictionary).get("reason", "transaction_failed")) if exec_res is Dictionary else "transaction_failed"
		return {
			"ok": false,
			"reason": fail_reason,
			"rolled_back": bool((exec_res as Dictionary).get("rolled_back", false)) if exec_res is Dictionary else false,
			"state": STATE_READY_TO_CLAIM,
		}

	# Commit COMPLETED state ONLY AFTER all reward components succeeded cleanly.
	rec["state"] = STATE_COMPLETED
	rec["completed_day_index"] = current_day
	_discovered_requests[idx] = rec
	var completed_copy: Dictionary = rec.duplicate(true)
	var claim_copy: Dictionary = (exec_res as Dictionary).duplicate(true)
	request_completed.emit(completed_copy.duplicate(true), claim_copy.duplicate(true))
	service_state_changed.emit()
	return {
		"ok": true,
		"reason": "ok",
		"record": completed_copy,
		"rewards_granted": claim_copy,
	}


func has_npc_generated_request_today(npc_id: StringName, request_id: StringName) -> bool:
	sync_daily_reset()
	var ids: Array = _npc_daily_generated_ids.get(String(npc_id), [])
	return String(request_id) in ids


## Read-only snapshot using strictly JSON-compatible primitives for validation and future GOAL 22 compatibility.
func get_state_snapshot() -> Dictionary:
	return {
		"schema_version": 1,
		"has_phone": _has_phone,
		"equipped_phone_tier_id": _equipped_phone_tier_id,
		"owned_phone_tier_ids": _owned_phone_tier_ids.duplicate(),
		"last_reset_day_index": _last_reset_day_index,
		"region_daily_discovered_counts": _region_daily_discovered_counts.duplicate(true),
		"npc_daily_generated_ids": _npc_daily_generated_ids.duplicate(true),
		"npc_daily_declined_special_ids": _npc_daily_declined_special_ids.duplicate(true),
		"daily_special_requests_count": _daily_special_requests_count,
		"daily_special_commissions_count": _daily_special_commissions_count,
		"trigger_cooldowns": _trigger_cooldowns.duplicate(true),
		"region_cooldowns": _region_cooldowns.duplicate(true),
		"next_instance_seq": _next_instance_seq,
		"next_accepted_seq": _next_accepted_seq,
		"requests": get_discovered_requests(),
	}


func get_effective_discovery_chance(
	region: RegionDef,
	phone_tier: PhoneTierDef,
	local_chance_multiplier: float = 1.0
) -> float:
	if region == null:
		return 0.0
	var base: float = clampf(region.base_discovery_chance, 0.0, 0.99) if not is_nan(region.base_discovery_chance) else 0.0
	var mult: float = maxf(0.0, local_chance_multiplier) if (not is_nan(local_chance_multiplier) and not is_inf(local_chance_multiplier)) else 0.0
	var bonus: float = 0.0
	if phone_tier != null and not is_nan(phone_tier.discovery_chance_modifier) and not is_inf(phone_tier.discovery_chance_modifier):
		bonus = maxf(0.0, phone_tier.discovery_chance_modifier)
	var cap: float = clampf(hard_probability_cap, 0.01, 0.99) if (not is_nan(hard_probability_cap) and not is_inf(hard_probability_cap)) else DEFAULT_HARD_PROBABILITY_CAP
	return clampf(base * mult + bonus, 0.0, cap)


## Evaluates trigger entry at most once per qualifying visit. Never refunds consumed capacity.
func evaluate_trigger(
	trigger_id: StringName,
	region_id: StringName,
	trigger_tags: Array[StringName] = [],
	local_chance_multiplier: float = 1.0,
	cooldown_override_minutes: int = -1,
	bypass_visit_session_for_test: bool = false
) -> Dictionary:
	var clock_state: Dictionary = _query_clock_state()
	var current_day: int = int(clock_state.get("day_index", 1))
	sync_daily_reset(current_day)

	if not has_phone():
		return _emit_eval(false, false, "no_phone", region_id, trigger_id)

	var phone_tier: PhoneTierDef = get_equipped_phone_tier()
	if phone_tier == null or not bool(phone_tier.validate_data().get("valid", false)):
		return _emit_eval(false, false, "invalid_phone_tier", region_id, trigger_id)

	if trigger_id.is_empty():
		return _emit_eval(false, false, "invalid_trigger", region_id, trigger_id)

	var region: RegionDef = get_region(region_id)
	if region == null or not bool(region.validate_data().get("valid", false)):
		return _emit_eval(false, false, "invalid_region", region_id, trigger_id)

	if _is_globally_blocked():
		return _emit_eval(false, false, "global_lock_active", region_id, trigger_id)

	var key: String = _make_trigger_key(region_id, trigger_id)
	var now_ms: int = _query_time_msec()
	if not bypass_visit_session_for_test:
		var sess: Dictionary = _trigger_sessions.get(key, {
			"in_trigger": false,
			"evaluated_in_visit": false,
			"last_exit_msec": -1,
		})
		if bool(sess.get("evaluated_in_visit", false)):
			var last_exit: int = int(sess.get("last_exit_msec", -1))
			if bool(sess.get("in_trigger", false)) or last_exit < 0 or (now_ms - last_exit) < maxi(0, exit_hysteresis_msec):
				return _emit_eval(false, false, "same_visit_blocked", region_id, trigger_id)
			sess["evaluated_in_visit"] = false
		sess["in_trigger"] = true
		sess["evaluated_in_visit"] = true
		_trigger_sessions[key] = sess

	var current_total_mins: int = (current_day - 1) * MINUTES_PER_DAY + int(clock_state.get("hour", 6)) * 60 + int(clock_state.get("minute", 0))
	if _is_on_cooldown(key, String(region_id), current_total_mins):
		return _emit_eval(false, false, "cooldown_active", region_id, trigger_id)

	var effective_cap: int = region.get_effective_daily_capacity(phone_tier)
	var used_count: int = int(_region_daily_discovered_counts.get(String(region_id), 0))
	var normal_cap_reached: bool = used_count >= effective_cap

	var candidates: Array[RequestDef] = _collect_eligible_candidates(
		region,
		trigger_tags,
		phone_tier,
		int(clock_state.get("hour", 6)),
		int(clock_state.get("day_phase", GameClock.DayPhase.PAGI)),
		not normal_cap_reached
	)
	if candidates.is_empty():
		if normal_cap_reached:
			return _emit_eval(false, false, "daily_capacity_reached", region_id, trigger_id)
		return _emit_eval(false, false, "no_eligible_requests", region_id, trigger_id)

	var chance: float = get_effective_discovery_chance(region, phone_tier, local_chance_multiplier)
	var roll: float = _rng_provider.roll_unit_float()
	var cooldown_mins: int = cooldown_override_minutes if cooldown_override_minutes >= 0 else region.trigger_cooldown_minutes
	var succeeded: bool = chance > 0.0 and roll < chance

	_apply_cooldown_after_attempt(key, String(region_id), current_total_mins, cooldown_mins, succeeded)

	if not succeeded:
		return _emit_eval(false, true, "probability_failed", region_id, trigger_id, chance, roll)

	var chosen: RequestDef = _pick_weighted_candidate(candidates)
	if chosen == null:
		return _emit_eval(false, true, "no_eligible_requests", region_id, trigger_id, chance, roll)

	var record: Dictionary = _register_discovered_request(chosen, region_id, trigger_id, current_day)
	var out: Dictionary = _emit_eval(true, true, "discovered", region_id, trigger_id, chance, roll)
	out["record"] = record.duplicate(true)
	request_discovered.emit(record.duplicate(true))
	service_state_changed.emit()
	return out


func is_npc_eligible_for_request(req: RequestDef, region: RegionDef) -> Dictionary:
	if req == null or region == null:
		return {"eligible": false, "reason": "invalid_args"}
	if req.requester_npc_id.is_empty():
		return {"eligible": false, "reason": "empty_npc_id"}

	var avail: Dictionary = _query_npc_availability(req.requester_npc_id, region.scene_path)
	if not bool(avail.get("registered", false)):
		return {"eligible": false, "reason": "npc_not_registered"}
	if not bool(avail.get("valid_identity", false)):
		return {"eligible": false, "reason": "npc_invalid_identity"}
	if not bool(avail.get("has_active_entry", false)):
		return {"eligible": false, "reason": "npc_no_active_schedule"}
	if not bool(avail.get("story_available", true)):
		return {"eligible": false, "reason": "npc_story_unavailable"}

	var sched_state: int = int(avail.get("schedule_state", NPC_SCHEDULE_AT_DESTINATION))
	if sched_state == NPC_SCHEDULE_UNAVAILABLE_FALLBACK:
		return {"eligible": false, "reason": "npc_unavailable_fallback"}

	var npc_scene: String = String(avail.get("current_scene_path", ""))
	var in_target_scene: bool = bool(avail.get("in_target_scene", false))
	var is_off_scene: bool = npc_scene.is_empty()

	if req.request_scope == RequestDef.RequestScope.LOCATION_BOUND:
		if is_off_scene or not in_target_scene or region.scene_path.is_empty():
			return {"eligible": false, "reason": "npc_not_in_location"}
		if sched_state == NPC_SCHEDULE_MOVING_TO_EXIT:
			return {"eligible": false, "reason": "npc_leaving_scene"}
		if req.requires_npc_physical_presence and bool(avail.get("scene_is_loaded", false)):
			if not bool(avail.get("has_live_actor", false)) or not bool(avail.get("actor_available", false)):
				return {"eligible": false, "reason": "npc_actor_unavailable_or_busy"}
	else:
		# CROSS_SCENE_NPC_LINKED: respects configurable unresolved policy, never assuming future slots automatically qualify.
		if is_off_scene and not req.allow_when_off_scene:
			return {"eligible": false, "reason": "npc_off_scene"}
		match cross_scene_policy:
			CrossSceneDiscoveryPolicy.REQUIRE_CURRENT_REGION:
				if not in_target_scene:
					return {"eligible": false, "reason": "cross_scene_requires_current_region"}
			CrossSceneDiscoveryPolicy.REQUIRE_SCHEDULED_IN_REGION_TODAY:
				if not in_target_scene and not bool(avail.get("scheduled_in_target_scene_today", false)):
					return {"eligible": false, "reason": "npc_not_scheduled_in_region"}
			CrossSceneDiscoveryPolicy.ALLOW_AUTHORED_LINKED_REGION:
				if not bool(avail.get("has_live_actor", true)) or (bool(avail.get("has_live_actor", false)) and not bool(avail.get("actor_available", false))):
					return {"eligible": false, "reason": "npc_actor_busy"}
		if in_target_scene and bool(avail.get("scene_is_loaded", false)) and not bool(avail.get("actor_available", false)):
			return {"eligible": false, "reason": "npc_actor_busy"}

	if not bool(avail.get("global_locks_clear", true)):
		return {"eligible": false, "reason": "npc_interaction_locked"}

	return {"eligible": true, "reason": "ok"}


func _is_quota_available_for_category(cat_val: int) -> bool:
	if cat_val == CategoryDef.Category.SPECIAL_REQUEST:
		return is_special_quota_available()
	if cat_val == CategoryDef.Category.SPECIAL_COMMISSION:
		return is_commission_quota_available()
	return true


func _validate_special_category_tier(req: RequestDef, real_tier: PhoneTierDef) -> Dictionary:
	var cat_val: int = int(req.category)
	if not CategoryDef.is_special_category(cat_val):
		return {"ok": true, "reason": "ok"}
	# Both SPECIAL_REQUEST (Tier 1+) and SPECIAL_COMMISSION (Tier 2+) require a legitimate real phone.
	if not _has_phone or real_tier == null:
		return {"ok": false, "reason": "no_real_phone"}
	if cat_val == CategoryDef.Category.SPECIAL_COMMISSION and real_tier.tier_level < COMMISSION_MIN_PHONE_TIER_LEVEL:
		return {"ok": false, "reason": "phone_tier_insufficient"}
	if not real_tier.allows_category(cat_val):
		return {"ok": false, "reason": "category_not_allowed"}
	if real_tier.tier_level < req.min_phone_tier_level or req.quality_tier > real_tier.max_quality_tier:
		return {"ok": false, "reason": "phone_tier_insufficient"}
	return {"ok": true, "reason": "ok"}


func _collect_eligible_candidates(
	region: RegionDef,
	trigger_tags: Array[StringName],
	phone_tier: PhoneTierDef,
	hour: int,
	day_phase: int,
	allow_normal: bool = true
) -> Array[RequestDef]:
	var eligible: Array[RequestDef] = []
	var real_tier: PhoneTierDef = _get_real_equipped_phone_tier()
	for req: RequestDef in region.get_valid_requests():
		var cat_val: int = int(req.category)
		var is_special: bool = CategoryDef.is_special_category(cat_val)
		if not is_special and not allow_normal:
			continue
		if not req.matches_region_and_trigger(region.region_id, trigger_tags):
			continue
		var eval_tier: PhoneTierDef = real_tier if is_special else phone_tier
		if is_special:
			var sp_tier_chk: Dictionary = _validate_special_category_tier(req, eval_tier)
			if not bool(sp_tier_chk.get("ok", false)):
				continue
			if not _is_quota_available_for_category(cat_val):
				continue
			if has_npc_declined_special_today(req.requester_npc_id, req.request_id):
				continue
		else:
			if eval_tier == null or eval_tier.tier_level < req.min_phone_tier_level:
				continue
			if not eval_tier.allows_category(cat_val):
				continue
			if req.quality_tier > eval_tier.max_quality_tier:
				continue
		if not req.matches_time(hour, day_phase):
			continue
		if not _weather_adapter.does_request_match_weather(req.weather_requirement):
			continue
		if has_npc_generated_request_today(req.requester_npc_id, req.request_id):
			continue
		if _has_active_request(req.requester_npc_id, req.request_id):
			continue
		var npc_eval: Dictionary = is_npc_eligible_for_request(req, region)
		if not bool(npc_eval.get("eligible", false)):
			continue
		eligible.append(req)
	return eligible


func get_available_special_offer_for_npc(npc_id: StringName) -> Dictionary:
	sync_daily_reset()
	if npc_id.is_empty():
		return {}
	# Real owned phone required (F9 debug preview must never grant Special Requests or Special Commissions).
	var real_tier: PhoneTierDef = _get_real_equipped_phone_tier()
	if not _has_phone or real_tier == null:
		return {}
	var can_sp_req: bool = real_tier.allows_category(CategoryDef.Category.SPECIAL_REQUEST) and is_special_quota_available()
	var can_sp_comm: bool = real_tier.tier_level >= COMMISSION_MIN_PHONE_TIER_LEVEL and real_tier.allows_category(CategoryDef.Category.SPECIAL_COMMISSION) and is_commission_quota_available()
	if not can_sp_req and not can_sp_comm:
		return {}
	if _is_globally_blocked():
		return {}

	var avail: Dictionary = _query_npc_availability(npc_id, "")
	if not _is_npc_avail_valid_for_direct_offer(avail):
		return {}

	var clock_state: Dictionary = _query_clock_state()
	var hour: int = int(clock_state.get("hour", 6))
	var day_phase: int = int(clock_state.get("day_phase", 0))

	var matching_reqs: Array[RequestDef] = []
	for key: Variant in _special_offer_templates.keys():
		var req: RequestDef = _special_offer_templates.get(key, null) as RequestDef
		if req == null or not bool(req.validate_data().get("valid", false)):
			continue
		if req.requester_npc_id != npc_id:
			continue
		var cat_val: int = int(req.category)
		if not CategoryDef.is_special_category(cat_val):
			continue
		if not bool(_validate_special_category_tier(req, real_tier).get("ok", false)):
			continue
		if not _is_quota_available_for_category(cat_val):
			continue
		if not req.matches_time(hour, day_phase):
			continue
		if not _weather_adapter.does_request_match_weather(req.weather_requirement):
			continue
		if has_npc_generated_request_today(npc_id, req.request_id):
			continue
		if has_npc_declined_special_today(npc_id, req.request_id):
			continue
		if _has_active_request(npc_id, req.request_id):
			continue
		matching_reqs.append(req)

	if matching_reqs.is_empty():
		return {}
	matching_reqs.sort_custom(func(a: RequestDef, b: RequestDef) -> bool:
		if int(a.category) != int(b.category):
			return int(a.category) < int(b.category)
		return String(a.request_id) < String(b.request_id)
	)
	var chosen: RequestDef = matching_reqs[0]
	var reward_summaries: Array[Dictionary] = []
	for rw: RewardDef in chosen.rewards:
		if rw != null:
			reward_summaries.append(rw.to_summary_dict())
	var default_exp: int = DEFAULT_SPECIAL_COMMISSION_EXPIRATION_DAYS if int(chosen.category) == CategoryDef.Category.SPECIAL_COMMISSION else DEFAULT_SPECIAL_EXPIRATION_DAYS
	var exp_days: int = chosen.expiration_days if chosen.expiration_days > 0 else default_exp
	return {
		"request_id": String(chosen.request_id),
		"title": chosen.title,
		"description": chosen.description,
		"category": int(chosen.category),
		"requester_npc_id": String(chosen.requester_npc_id),
		"region_id": String(_resolve_default_region_for_request(chosen)),
		"expiration_days": exp_days,
		"objective_quantity": chosen.objective_quantity,
		"objective_target_id": String(chosen.objective_target_id),
		"rewards": reward_summaries,
	}


func decline_special_offer(npc_id: StringName, request_id: StringName) -> Dictionary:
	sync_daily_reset()
	if npc_id.is_empty() or request_id.is_empty():
		return {"ok": false, "reason": "invalid_args"}
	var npc_key: String = String(npc_id)
	var req_key: String = String(request_id)
	var declined_list: Array = _npc_daily_declined_special_ids.get(npc_key, [])
	if not (req_key in declined_list):
		declined_list.append(req_key)
	_npc_daily_declined_special_ids[npc_key] = declined_list
	special_offer_declined.emit(npc_id, request_id)
	service_state_changed.emit()
	return {"ok": true, "reason": "declined_for_today"}


func accept_special_offer(
	npc_id: StringName,
	request_id: StringName,
	region_id_override: StringName = &"",
	from_active_dialogue: bool = false
) -> Dictionary:
	var current_day: int = _query_calendar_day_index()
	sync_daily_reset(current_day)
	if npc_id.is_empty() or request_id.is_empty():
		return {"ok": false, "reason": "invalid_args"}

	var real_tier: PhoneTierDef = _get_real_equipped_phone_tier()
	if not _has_phone or real_tier == null:
		return {"ok": false, "reason": "no_real_phone"}

	var req: RequestDef = _special_offer_templates.get(request_id, _request_templates.get(request_id, null)) as RequestDef
	if req == null or req.requester_npc_id != npc_id or not CategoryDef.is_special_category(int(req.category)):
		return {"ok": false, "reason": "offer_not_found"}

	var cat_val: int = int(req.category)
	var tier_chk: Dictionary = _validate_special_category_tier(req, real_tier)
	if not bool(tier_chk.get("ok", false)):
		return {"ok": false, "reason": String(tier_chk.get("reason", "phone_tier_insufficient"))}
	if _is_globally_blocked(from_active_dialogue):
		return {"ok": false, "reason": "global_lock_active"}
	if not _is_quota_available_for_category(cat_val):
		return {"ok": false, "reason": "daily_commission_quota_reached" if cat_val == CategoryDef.Category.SPECIAL_COMMISSION else "daily_special_quota_reached"}
	if has_npc_generated_request_today(npc_id, request_id) or _has_active_request(npc_id, request_id):
		return {"ok": false, "reason": "already_offered_or_active"}

	var avail: Dictionary = _query_npc_availability(npc_id, "")
	if not _is_npc_avail_valid_for_direct_offer(avail, from_active_dialogue):
		return {"ok": false, "reason": "npc_unavailable"}

	var eff_region_id: StringName = region_id_override if not region_id_override.is_empty() else _resolve_default_region_for_request(req)
	var record: Dictionary = _register_discovered_request(req, eff_region_id, &"npc_direct_offer", current_day, true)
	var idx: int = _discovered_requests.size() - 1
	record["state"] = STATE_ACCEPTED
	record["accepted_day_index"] = current_day
	record["accepted_order"] = _next_accepted_seq
	_next_accepted_seq += 1
	_discovered_requests[idx] = record

	var copy: Dictionary = record.duplicate(true)
	request_accepted.emit(copy.duplicate(true))
	special_offer_accepted.emit(copy.duplicate(true))
	service_state_changed.emit()
	return {"ok": true, "reason": "ok", "record": copy}


func _is_npc_avail_valid_for_direct_offer(avail: Dictionary, from_active_dialogue: bool = false) -> bool:
	if not bool(avail.get("registered", false)) or not bool(avail.get("valid_identity", false)):
		return false
	if not bool(avail.get("has_active_entry", false)) or not bool(avail.get("story_available", true)):
		return false
	if int(avail.get("schedule_state", NPC_SCHEDULE_AT_DESTINATION)) == NPC_SCHEDULE_UNAVAILABLE_FALLBACK:
		return false
	if String(avail.get("current_scene_path", "")).is_empty():
		return false
	if from_active_dialogue:
		if Engine.get_main_loop() is SceneTree:
			var gs: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("GameState")
			if gs != null and gs.has_method("is_only_dialogue_modal_pausing") and bool(gs.call("is_only_dialogue_modal_pausing")):
				return true
	if not bool(avail.get("actor_available", true)) or not bool(avail.get("global_locks_clear", true)):
		return false
	return true


func _resolve_default_region_for_request(req: RequestDef) -> StringName:
	if req != null and not req.allowed_regions.is_empty():
		for reg_id: StringName in req.allowed_regions:
			if not reg_id.is_empty():
				return reg_id
	return &"starter_street"


func _pick_weighted_candidate(candidates: Array[RequestDef]) -> RequestDef:
	if candidates.is_empty():
		return null
	if candidates.size() == 1:
		return candidates[0]
	var total_weight: float = 0.0
	for c: RequestDef in candidates:
		total_weight += maxf(0.0, c.selection_weight)
	if total_weight <= 0.0:
		return candidates[0]
	var threshold: float = _rng_provider.roll_unit_float() * total_weight
	var running: float = 0.0
	for c: RequestDef in candidates:
		running += maxf(0.0, c.selection_weight)
		if threshold < running:
			return c
	return candidates[-1]


func _register_discovered_request(
	req: RequestDef,
	region_id: StringName,
	trigger_id: StringName,
	current_day: int,
	is_direct_offer: bool = false
) -> Dictionary:
	var reg_key: String = String(region_id)
	var cat_val: int = int(req.category)
	var is_special: bool = CategoryDef.is_special_category(cat_val)
	var is_commission: bool = cat_val == CategoryDef.Category.SPECIAL_COMMISSION
	if is_commission:
		# Special Commissions use their own 1/day Tier 2 quota, independent of Special Requests & regional caps.
		_daily_special_commissions_count += 1
	elif cat_val == CategoryDef.Category.SPECIAL_REQUEST:
		# Special Requests share their own 1/day quota and never consume normal regional capacity.
		_daily_special_requests_count += 1
	else:
		_region_daily_discovered_counts[reg_key] = int(_region_daily_discovered_counts.get(reg_key, 0)) + 1

	var npc_key: String = String(req.requester_npc_id)
	var req_key: String = String(req.request_id)
	var daily_list: Array = _npc_daily_generated_ids.get(npc_key, [])
	if not (req_key in daily_list):
		daily_list.append(req_key)
	_npc_daily_generated_ids[npc_key] = daily_list

	var reward_summaries: Array[Dictionary] = []
	for reward: RewardDef in req.rewards:
		if reward != null:
			reward_summaries.append(reward.to_summary_dict())

	var eff_exp_days: int = req.expiration_days
	if is_commission and eff_exp_days <= 0:
		eff_exp_days = DEFAULT_SPECIAL_COMMISSION_EXPIRATION_DAYS
	elif cat_val == CategoryDef.Category.SPECIAL_REQUEST and eff_exp_days <= 0:
		eff_exp_days = DEFAULT_SPECIAL_EXPIRATION_DAYS
	var expires_day: int = (current_day + eff_exp_days) if eff_exp_days > 0 else -1
	var seq: int = _next_instance_seq
	var instance_id: String = "srv_%d_%d" % [current_day, seq]
	_next_instance_seq += 1

	var record: Dictionary = {
		"instance_id": instance_id,
		"created_seq": seq,
		"request_id": req_key,
		"title": req.title,
		"description": req.description,
		"category": cat_val,
		"requester_npc_id": npc_key,
		"region_id": reg_key,
		"trigger_id": String(trigger_id),
		"origin": "npc_offer" if is_direct_offer else "regional_discovery",
		"is_special": is_special,
		"is_commission": is_commission,
		"request_scope": int(req.request_scope),
		"completion_location_mode": int(req.completion_location_mode),
		"state": "discovered",
		"discovered_day_index": current_day,
		"expires_day_index": expires_day,
		"objective_type": String(req.objective_type),
		"objective_target_id": String(req.objective_target_id),
		"objective_quantity": req.objective_quantity,
		"consumes_objective_items": req.consumes_objective_items,
		"required_shop_id": String(req.required_shop_id),
		"require_shop_purchase": req.require_shop_purchase,
		"progress": 0,
		"rewards": reward_summaries,
	}
	_discovered_requests.append(record)
	return record


func record_shop_purchase(item_id: StringName, quantity: int, shop_id: StringName = &"") -> Array[Dictionary]:
	var updated: Array[Dictionary] = []
	if item_id.is_empty() or quantity <= 0:
		return updated
	var current_day: int = _query_calendar_day_index()
	sync_daily_reset(current_day)

	var matching_indices: Array[int] = []
	for i: int in range(_discovered_requests.size()):
		var rec: Dictionary = _discovered_requests[i]
		if String(rec.get("state", "")) != STATE_ACCEPTED:
			continue
		if not _requires_purchase_tracking(rec):
			continue
		if StringName(rec.get("objective_target_id", "")) != item_id:
			continue
		var req_shop: StringName = StringName(rec.get("required_shop_id", ""))
		if not req_shop.is_empty() and req_shop != shop_id:
			continue
		var req_qty: int = maxi(1, int(rec.get("objective_quantity", 1)))
		var cur_prog: int = clampi(int(rec.get("progress", 0)), 0, req_qty)
		if cur_prog >= req_qty:
			continue
		matching_indices.append(i)

	if matching_indices.is_empty():
		return updated

	matching_indices.sort_custom(func(a_idx: int, b_idx: int) -> bool:
		return _is_record_earlier_priority(_discovered_requests[a_idx], _discovered_requests[b_idx])
	)

	var remaining_units: int = quantity
	for idx: int in matching_indices:
		if remaining_units <= 0:
			break
		var rec: Dictionary = _discovered_requests[idx]
		var req_qty: int = maxi(1, int(rec.get("objective_quantity", 1)))
		var cur_prog: int = clampi(int(rec.get("progress", 0)), 0, req_qty)
		var needed: int = req_qty - cur_prog
		if needed <= 0:
			continue
		var take: int = mini(remaining_units, needed)
		rec["progress"] = cur_prog + take
		_discovered_requests[idx] = rec
		remaining_units -= take
		updated.append(rec.duplicate(true))

	if not updated.is_empty():
		service_state_changed.emit()
	return updated


## Non-mutating lookup returning the oldest eligible ACCEPTED request ready for NPC turn-in.
func get_ready_turn_in_candidate(npc_id: StringName, required_item_id: StringName = &"") -> Dictionary:
	if npc_id.is_empty():
		return {}
	sync_daily_reset()
	var npc_str: String = String(npc_id)
	var item_str: String = String(required_item_id)
	var candidates: Array[Dictionary] = []
	for rec: Dictionary in _discovered_requests:
		if String(rec.get("state", "")) != STATE_ACCEPTED:
			continue
		if String(rec.get("requester_npc_id", "")) != npc_str:
			continue
		if not item_str.is_empty():
			if String(rec.get("objective_target_id", "")) != item_str:
				continue
			var obj_type: String = String(rec.get("objective_type", "")).to_lower()
			var consumes_items: bool = bool(rec.get("consumes_objective_items", false))
			if not consumes_items and not (obj_type in ["purchase_goods", "collect_item", "deliver_item"]):
				continue
		candidates.append(rec)

	if candidates.is_empty():
		return {}

	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _is_record_earlier_priority(a, b)
	)

	for rec: Dictionary in candidates:
		var inst_id: String = String(rec.get("instance_id", ""))
		var eval_res: Dictionary = evaluate_objective(inst_id, true)
		if bool(eval_res.get("ok", false)):
			return rec.duplicate(true)
	return {}


## Single authoritative turn-in transaction processing strictly one oldest eligible request per NPC interaction.
func turn_in_next_request_for_npc(
	npc_id: StringName,
	item_consume_cb: Callable = Callable(),
	required_item_id: StringName = &""
) -> Dictionary:
	var candidate: Dictionary = get_ready_turn_in_candidate(npc_id, required_item_id)
	if candidate.is_empty():
		return {"ok": false, "reason": "no_ready_turn_in"}
	var inst_id: String = String(candidate.get("instance_id", ""))
	return mark_request_ready_to_claim(inst_id, true, item_consume_cb)


func _requires_purchase_tracking(rec: Dictionary) -> bool:
	var cat_val: int = int(rec.get("category", -1))
	if cat_val != CategoryDef.Category.PURCHASE_GOODS:
		return false
	return bool(rec.get("require_shop_purchase", false)) or not String(rec.get("required_shop_id", "")).is_empty()


func _is_record_earlier_priority(a: Dictionary, b: Dictionary) -> bool:
	var a_acc: int = int(a.get("accepted_order", 999999999))
	var b_acc: int = int(b.get("accepted_order", 999999999))
	if a_acc != b_acc:
		return a_acc < b_acc
	var a_day: int = int(a.get("discovered_day_index", 999999999))
	var b_day: int = int(b.get("discovered_day_index", 999999999))
	if a_day != b_day:
		return a_day < b_day
	var a_seq: int = int(a.get("created_seq", 999999999))
	var b_seq: int = int(b.get("created_seq", 999999999))
	if a_seq != b_seq:
		return a_seq < b_seq
	return String(a.get("instance_id", "")) < String(b.get("instance_id", ""))


func _find_request_index(instance_id: String) -> int:
	if instance_id.is_empty():
		return -1
	for i: int in range(_discovered_requests.size()):
		if String(_discovered_requests[i].get("instance_id", "")) == instance_id:
			return i
	return -1


func _validate_completion_location(rec: Dictionary) -> Dictionary:
	var npc_id: StringName = StringName(rec.get("requester_npc_id", ""))
	if npc_id.is_empty():
		return {"ok": false, "reason": "empty_npc_id"}
	var reg: RegionDef = get_region(StringName(rec.get("region_id", "")))
	var required_scene: String = reg.scene_path if reg != null else ""
	var comp_mode: int = int(rec.get("completion_location_mode", RequestDef.CompletionLocationMode.DESIGNATED_LOCATION))
	var avail: Dictionary = _query_npc_availability(npc_id, required_scene)
	if not bool(avail.get("registered", false)):
		return {"ok": false, "reason": "npc_not_registered"}
	if int(avail.get("schedule_state", NPC_SCHEDULE_AT_DESTINATION)) == NPC_SCHEDULE_UNAVAILABLE_FALLBACK:
		return {"ok": false, "reason": "npc_unavailable"}

	if comp_mode == RequestDef.CompletionLocationMode.DESIGNATED_LOCATION:
		if required_scene.is_empty():
			return {"ok": false, "reason": "designated_location_unconfigured"}
		if not bool(avail.get("in_target_scene", false)):
			return {"ok": false, "reason": "npc_not_in_designated_location"}
	else:
		if String(avail.get("current_scene_path", "")).is_empty():
			return {"ok": false, "reason": "npc_off_scene"}

	if not bool(avail.get("actor_available", true)) or not bool(avail.get("global_locks_clear", true)):
		return {"ok": false, "reason": "npc_interaction_locked"}
	return {"ok": true, "reason": "ok"}


func _query_item_count(item_id: StringName) -> int:
	if _item_count_provider.is_valid():
		return int(_item_count_provider.call(item_id))
	if Engine.get_main_loop() is SceneTree:
		var gs: Node = (Engine.get_main_loop() as SceneTree).root.get_node_or_null("GameState")
		if gs != null and gs.has_method("get_item_count"):
			return int(gs.call("get_item_count", item_id))
	return 0


func _resolve_item_consume_cb(explicit_cb: Callable) -> Callable:
	if explicit_cb.is_valid():
		return explicit_cb
	if _item_consume_provider.is_valid():
		return _item_consume_provider
	return Callable()


func _is_consume_success(consumed_res: Variant) -> bool:
	if consumed_res is bool:
		return bool(consumed_res)
	if consumed_res is int:
		return int(consumed_res) == 0
	if consumed_res is Dictionary:
		return bool((consumed_res as Dictionary).get("ok", false))
	return false


func _has_active_request(npc_id: StringName, request_id: StringName) -> bool:
	var npc_str: String = String(npc_id)
	var req_str: String = String(request_id)
	for rec: Dictionary in _discovered_requests:
		if String(rec.get("requester_npc_id", "")) == npc_str and String(rec.get("request_id", "")) == req_str:
			var st: String = String(rec.get("state", ""))
			if st in ["discovered", "accepted", "ready_to_claim"]:
				return true
	return false


func _is_on_cooldown(trigger_key: String, region_key: String, current_total_mins: int) -> bool:
	if cooldown_policy == CooldownPolicy.TRIGGER_ONLY or cooldown_policy == CooldownPolicy.HYBRID:
		var t_cd: Dictionary = _trigger_cooldowns.get(trigger_key, {})
		if current_total_mins < int(t_cd.get("until_total_minutes", -1)):
			return true
	if cooldown_policy == CooldownPolicy.REGIONAL_ONLY or cooldown_policy == CooldownPolicy.HYBRID:
		if current_total_mins < int(_region_cooldowns.get(region_key, -1)):
			return true
	return false


func _apply_cooldown_after_attempt(
	trigger_key: String,
	region_key: String,
	current_total_mins: int,
	trigger_cooldown_mins: int,
	succeeded: bool
) -> void:
	var cd: int = maxi(0, trigger_cooldown_mins)
	if cooldown_policy == CooldownPolicy.TRIGGER_ONLY and cd > 0:
		_trigger_cooldowns[trigger_key] = {"until_total_minutes": current_total_mins + cd}
	elif cooldown_policy == CooldownPolicy.REGIONAL_ONLY and cd > 0:
		_region_cooldowns[region_key] = current_total_mins + cd
	elif cooldown_policy == CooldownPolicy.HYBRID:
		if cd > 0:
			_trigger_cooldowns[trigger_key] = {"until_total_minutes": current_total_mins + cd}
		if succeeded and regional_spacing_cooldown_minutes > 0:
			_region_cooldowns[region_key] = current_total_mins + regional_spacing_cooldown_minutes


func _make_trigger_key(region_id: StringName, trigger_id: StringName) -> String:
	return "%s::%s" % [String(region_id), String(trigger_id)]


func _emit_eval(
	discovered: bool,
	checked: bool,
	reason: String,
	region_id: StringName,
	trigger_id: StringName,
	chance: float = 0.0,
	roll: float = -1.0
) -> Dictionary:
	var res: Dictionary = {
		"discovered": discovered,
		"checked": checked,
		"reason": reason,
		"region_id": String(region_id),
		"trigger_id": String(trigger_id),
		"chance": chance,
		"roll": roll,
	}
	discovery_evaluated.emit(res.duplicate(true))
	return res


func _query_calendar_day_index() -> int:
	return int(_query_clock_state().get("day_index", 1))


func _query_clock_state() -> Dictionary:
	if _clock_provider.is_valid():
		var res: Variant = _clock_provider.call()
		if res is Dictionary:
			return res as Dictionary
	if Engine.get_main_loop() is SceneTree:
		var root: Window = (Engine.get_main_loop() as SceneTree).root
		var gc: Node = root.get_node_or_null("GameClock")
		if gc != null:
			return {
				"day_index": int(gc.call("get_calendar_day_index")),
				"hour": int(gc.call("get_hour")),
				"minute": int(gc.call("get_minute")),
				"day_phase": int(gc.call("get_day_phase")),
			}
	return {"day_index": 1, "hour": 6, "minute": 0, "day_phase": 0}


func _query_npc_availability(npc_id: StringName, required_scene_path: String) -> Dictionary:
	if _npc_availability_provider.is_valid():
		var res: Variant = _npc_availability_provider.call(npc_id, required_scene_path)
		if res is Dictionary:
			return res as Dictionary
	if Engine.get_main_loop() is SceneTree:
		var root: Window = (Engine.get_main_loop() as SceneTree).root
		var nm: Node = root.get_node_or_null("NpcManager")
		if nm != null and nm.has_method("get_npc_availability"):
			return nm.call("get_npc_availability", npc_id, required_scene_path) as Dictionary
	return {"registered": false}


func _is_globally_blocked(allow_active_dialogue: bool = false) -> bool:
	if _global_lock_provider.is_valid():
		return bool(_global_lock_provider.call())
	if Engine.get_main_loop() is SceneTree:
		var tree: SceneTree = Engine.get_main_loop() as SceneTree
		var root: Window = tree.root
		var gs: Node = root.get_node_or_null("GameState")
		var st: Node = root.get_node_or_null("SceneTransition")
		if st != null and bool(st.call("is_transitioning")):
			return true
		if allow_active_dialogue and gs != null and gs.has_method("is_only_dialogue_modal_pausing") and bool(gs.call("is_only_dialogue_modal_pausing")):
			return false
		if tree.paused:
			return true
		if gs != null and (bool(gs.call("is_modal_open")) or bool(gs.call("is_waiter_minigame_active"))):
			return true
	return false


func _query_time_msec() -> int:
	if _time_msec_provider.is_valid():
		return int(_time_msec_provider.call())
	return Time.get_ticks_msec()
