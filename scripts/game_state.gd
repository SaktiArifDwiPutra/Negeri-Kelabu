extends Node
## Persistent player survival stats, independent survival timer, and modular sleep/faint recovery (GOAL 09).

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal hunger_changed(current: float, maximum: float)
signal stats_changed()
signal health_depleted()
signal inventory_changed()
signal hotbar_changed()
signal hotbar_selection_changed(selected_index: int)
signal container_changed(container: ContainerType)
signal item_added(item: ItemData, amount: int)
signal item_removed(item: ItemData, amount: int)
signal pickup_feedback(message: String, is_warning: bool)
signal money_changed(new_amount: int)
signal debt_changed(total_debt: int)
signal debt_added(record: Dictionary)
signal debt_cleared(debt_id: StringName, source: StringName)
signal job_hired(job_id: StringName)
signal job_state_changed(job_id: StringName)
signal shift_started(job_id: StringName)
signal shift_completed(result: Dictionary)
signal outfit_changed(outfit_id: StringName)
signal equipment_changed(equip_slot: ItemData.EquipSlot, item: ItemData)
signal relationship_changed(npc_id: StringName, state: Dictionary)
signal gift_delivered(npc_id: StringName, result: Dictionary)
signal service_request_discovered(record: Dictionary)
signal service_discovery_evaluated(result: Dictionary)
signal service_daily_reset(day_index: int)
signal service_state_changed()
signal service_request_accepted(record: Dictionary)
signal service_request_rejected(record: Dictionary)
signal service_request_cancelled(record: Dictionary)
signal service_request_expired(record: Dictionary)
signal service_request_ready(record: Dictionary)
signal service_request_completed(record: Dictionary, claim_result: Dictionary)
signal service_discounts_changed()
signal service_access_vouchers_changed()

enum ShiftOutcome {
	FULL_PAY,
	REDUCED_PAY,
	NO_PAY,
	WARNING,
	FIRED,
}

enum RecoveryReason {
	NORMAL_SLEEP,
	LATE_FAINT,
	HEALTH_FAINT,
}

enum ContainerType {
	BACKPACK,
	HOTBAR,
}

enum RelationshipTier {
	STRANGER,
	ACQUAINTANCE,
	CLOSE,
	FRIEND,
	BESTFRIEND,
	BESTFRIEND_MAX,
	DATING,
	LOVERS,
	LOVERS_MAX,
	MARRIED,
	SOULMATE,
	SOULMATE_MAX,
}

enum GiftReaction {
	HATE,
	DISLIKE,
	NEUTRAL,
	LIKE,
	FAVORITE,
}

const ServiceEngineDef := preload("res://scripts/service_app/service_discovery_engine.gd")
const ServiceRegionDef := preload("res://scripts/service_app/service_region_data.gd")
const ServiceRewardDef := preload("res://scripts/service_app/service_reward_data.gd")
const ServicePhoneTierDef := preload("res://scripts/service_app/phone_tier_data.gd")

const DEFAULT_MAX_STAT: float = 100.0
const SURVIVAL_MINUTES_PER_STEP: int = 10
const SURVIVAL_SECONDS_PER_STEP: float = 7.0
const HUNGER_DRAIN_PER_10_MIN: float = 1.0
const STARVATION_HP_DRAIN_PER_10_MIN: float = 2.0
const SLEEP_HUNGER_DRAIN_MULTIPLIER: float = 0.25

const NORMAL_SLEEP_HP_RECOVERY: float = 20.0
const LATE_FAINT_HP_PENALTY: float = 10.0
const LATE_FAINT_STAMINA: float = 50.0
const HEALTH_FAINT_HP_RECOVERY: float = 30.0
const HEALTH_FAINT_STAMINA: float = 50.0
const EMERGENCY_SAFEGUARD_HP: float = 30.0

const DEFAULT_RECOVERY_SCENE: String = "res://scenes/kos_mc_room.tscn"
const DEFAULT_RECOVERY_MARKER: String = "McRoomSpawn"
const DEFAULT_RECOVERY_FACING: String = "f"
const CLINIC_INTERIOR_SCENE: String = "res://scenes/clinic_interior.tscn"
const CLINIC_RECOVERY_MARKER: String = "ClinicRecoverySpawn"
const CLINIC_RECOVERY_FACING: String = "f"
const CLINIC_EMERGENCY_FEE: int = 25
const MEDICAL_DEBT_SOURCE: StringName = &"clinic_emergency"
const MEDICAL_DEBT_LABEL: String = "Clinic Emergency Fee"
const MEDICAL_DEBT_GRACE_DAYS: int = 5
const CLINIC_MANUAL_HEAL_RATE: float = 0.25
const CLINIC_MANUAL_HEAL_MIN_FEE: int = 5

const SURVIVAL_HUD_PATH: String = "res://scenes/survival_hud.tscn"
const HOTBAR_HUD_PATH: String = "res://scenes/hotbar_hud.tscn"
const INV_UI_PATH: String = "res://inventory/inv_ui.tscn"
const WARUNG_SHOP_UI_PATH: String = "res://scenes/warung_shop_ui.tscn"
const CLINIC_UI_PATH: String = "res://scenes/clinic_doctor_ui.tscn"
const JOB_UI_PATH: String = "res://scenes/job_application_ui.tscn"
const WARDROBE_UI_PATH: String = "res://scenes/wardrobe_ui.tscn"
const PHONE_HUD_PATH: String = "res://scenes/phone_hud.tscn"
const PHONE_APP_UI_PATH: String = "res://scenes/phone_app_ui.tscn"
const PHONE_COUNTER_UI_PATH: String = "res://scenes/phone_counter_ui.tscn"
const INVENTORY_SIZE: int = 12
const HOTBAR_SIZE: int = 6
const FUNCTIONAL_EQUIP_SLOTS: Array[ItemData.EquipSlot] = [
	ItemData.EquipSlot.BODY,
]
const STARTING_MONEY: int = 150
const MAX_SAFE_WALLET: int = 2000000000
const CURRENCY_NAME: String = "Receh"
const CURRENCY_SYMBOL: String = "RCH"
const ITEM_RESOURCE_PATHS: Array[String] = [
	"res://inventory/items/apple.tres",
	"res://inventory/items/wood.tres",
	"res://inventory/items/air_mineral.tres",
	"res://inventory/items/kopi_hitam.tres",
	"res://inventory/items/mie_instan.tres",
	"res://inventory/items/nasi_bungkus.tres",
	"res://inventory/items/waiter_uniform.tres",
	"res://inventory/items/dark_jacket.tres",
	"res://inventory/items/cokelat.tres",
	"res://inventory/items/mainan.tres",
	"res://inventory/items/kue_stroberi.tres",
	"res://inventory/items/bunga_mawar.tres",
	"res://inventory/items/lencana_kelabu.tres",
	"res://inventory/items/piagam_kelabu.tres",
	"res://inventory/items/jam_saku_kelabu.tres",
]
const ORDINARY_STARTER_GIFT_IDS: Array[StringName] = [
	&"nasi_bungkus",
	&"mainan",
	&"kopi_hitam",
	&"apple",
	&"cokelat",
	&"kue_stroberi",
]
const FRIENDSHIP_DEMOTION_PENALTY: int = 10
const FLOWER_PENALTY_BELOW_BESTFRIEND: int = -15
const GIFT_REACTION_DELTAS: Dictionary = {
	&"favorite": 10,
	&"like": 5,
	&"neutral": 2,
	&"dislike": -5,
	&"hate": -10,
}
const RELATIONSHIP_TIER_THRESHOLDS: Dictionary = {
	RelationshipTier.STRANGER: 25,
	RelationshipTier.ACQUAINTANCE: 50,
	RelationshipTier.CLOSE: 100,
	RelationshipTier.FRIEND: 150,
	RelationshipTier.BESTFRIEND: 200,
	RelationshipTier.DATING: 150,
	RelationshipTier.LOVERS: 200,
	RelationshipTier.MARRIED: 200,
	RelationshipTier.SOULMATE: 200,
}
const RELATIONSHIP_NEXT_TIER: Dictionary = {
	RelationshipTier.STRANGER: RelationshipTier.ACQUAINTANCE,
	RelationshipTier.ACQUAINTANCE: RelationshipTier.CLOSE,
	RelationshipTier.CLOSE: RelationshipTier.FRIEND,
	RelationshipTier.FRIEND: RelationshipTier.BESTFRIEND,
	RelationshipTier.BESTFRIEND: RelationshipTier.BESTFRIEND_MAX,
	RelationshipTier.DATING: RelationshipTier.LOVERS,
	RelationshipTier.LOVERS: RelationshipTier.LOVERS_MAX,
	RelationshipTier.MARRIED: RelationshipTier.SOULMATE,
	RelationshipTier.SOULMATE: RelationshipTier.SOULMATE_MAX,
}
const RELATIONSHIP_PREV_TIER: Dictionary = {
	RelationshipTier.ACQUAINTANCE: RelationshipTier.STRANGER,
	RelationshipTier.CLOSE: RelationshipTier.ACQUAINTANCE,
	RelationshipTier.FRIEND: RelationshipTier.CLOSE,
	RelationshipTier.BESTFRIEND: RelationshipTier.FRIEND,
	RelationshipTier.LOVERS: RelationshipTier.DATING,
	RelationshipTier.SOULMATE: RelationshipTier.MARRIED,
}
const RELATIONSHIP_PROTECTED_FLOORS: Array[RelationshipTier] = [
	RelationshipTier.STRANGER,
	RelationshipTier.DATING,
	RelationshipTier.MARRIED,
]
const RELATIONSHIP_MAX_TIERS: Array[RelationshipTier] = [
	RelationshipTier.BESTFRIEND_MAX,
	RelationshipTier.LOVERS_MAX,
	RelationshipTier.SOULMATE_MAX,
]

var max_health: float = DEFAULT_MAX_STAT
var max_stamina: float = DEFAULT_MAX_STAT
var max_hunger: float = DEFAULT_MAX_STAT

var _health: float = DEFAULT_MAX_STAT
var _stamina: float = DEFAULT_MAX_STAT
var _hunger: float = DEFAULT_MAX_STAT

var _survival_accumulator: float = 0.0
var _pause_sources: Dictionary = {}
var _hud: CanvasLayer = null
var _inv_hud_layer: CanvasLayer = null
var _inv_ui: Control = null
var _shop_hud_layer: CanvasLayer = null
var _shop_ui: Control = null
var _clinic_hud_layer: CanvasLayer = null
var _clinic_ui: Control = null
var _job_hud_layer: CanvasLayer = null
var _job_ui: Control = null
var _wardrobe_hud_layer: CanvasLayer = null
var _wardrobe_ui: Control = null
var _phone_hud_layer: CanvasLayer = null
var _phone_app_hud_layer: CanvasLayer = null
var _phone_app_ui: Control = null
var _phone_counter_hud_layer: CanvasLayer = null
var _phone_counter_ui: Control = null
var _active_dialogue: Node = null
var _money: int = STARTING_MONEY
var _debts: Array[Dictionary] = []
var _employment_records: Dictionary = {}
var _last_shift_day_index: int = -1
var _active_shift: Dictionary = {}
var equipped_outfit_id: StringName = &""
var _health_recovery_pending: bool = false
var _suppress_depletion_signal: bool = false
var _inventory_slots: Array[Dictionary] = []
var _hotbar_slots: Array[Dictionary] = []
var _selected_hotbar_index: int = 0
var _hotbar_hud_layer: CanvasLayer = null
var _equipment_slots: Dictionary = {
	ItemData.EquipSlot.HEAD: null,
	ItemData.EquipSlot.BODY: null,
	ItemData.EquipSlot.LEGS: null,
	ItemData.EquipSlot.FOOTWEAR: null,
}
var _item_catalog: Dictionary = {}
var _relationships: Dictionary = {}
var _wild_pickup_collected_days: Dictionary = {}
var _service_engine: ServiceEngineDef = null
var _service_shop_discounts: Array[Dictionary] = []
var _next_service_voucher_seq: int = 1
var _service_access_vouchers: Array[Dictionary] = []
var _next_access_voucher_seq: int = 1
var _exclusive_access_offers: Dictionary = {} # StringName (target_id) -> Dictionary

const ACCESS_VOUCHER_VENDOR_ID: StringName = &"bang_hendra"
const MAX_EXCLUSIVE_ACCESS_OFFERS: int = 3
const LENCANA_KELABU_REDEEM_PRICE: int = 120
const PIAGAM_KELABU_REDEEM_PRICE: int = 180
const JAM_SAKU_KELABU_REDEEM_PRICE: int = 260

## Modular recovery definitions keyed by RecoveryReason.
## Kept data-driven so GOAL 13 can redirect HEALTH_FAINT to a hospital with a fee.
var _recovery_profiles: Dictionary = {
	RecoveryReason.NORMAL_SLEEP: {
		"reason": RecoveryReason.NORMAL_SLEEP,
		"target_scene": DEFAULT_RECOVERY_SCENE,
		"spawn_marker": DEFAULT_RECOVERY_MARKER,
		"facing": DEFAULT_RECOVERY_FACING,
		"wake_hour": GameClock.NORMAL_WAKE_HOUR,
		"wake_minute": GameClock.NORMAL_WAKE_MINUTE,
		"fade_out_duration": 0.28,
		"recovery_cost": 0,
		"stamina_set": DEFAULT_MAX_STAT,
		"health_delta": NORMAL_SLEEP_HP_RECOVERY,
	},
	RecoveryReason.LATE_FAINT: {
		"reason": RecoveryReason.LATE_FAINT,
		"target_scene": DEFAULT_RECOVERY_SCENE,
		"spawn_marker": DEFAULT_RECOVERY_MARKER,
		"facing": DEFAULT_RECOVERY_FACING,
		"wake_hour": GameClock.FAINT_WAKE_HOUR,
		"wake_minute": GameClock.FAINT_WAKE_MINUTE,
		"fade_out_duration": 0.45,
		"recovery_cost": 0,
		"stamina_set": LATE_FAINT_STAMINA,
		"health_delta": -LATE_FAINT_HP_PENALTY,
		"health_min_safeguard": EMERGENCY_SAFEGUARD_HP,
	},
	RecoveryReason.HEALTH_FAINT: {
		"reason": RecoveryReason.HEALTH_FAINT,
		"target_scene": CLINIC_INTERIOR_SCENE,
		"spawn_marker": CLINIC_RECOVERY_MARKER,
		"facing": CLINIC_RECOVERY_FACING,
		"wake_hour": GameClock.FAINT_WAKE_HOUR,
		"wake_minute": GameClock.FAINT_WAKE_MINUTE,
		"fade_out_duration": 0.45,
		"recovery_cost": CLINIC_EMERGENCY_FEE,
		"stamina_set": HEALTH_FAINT_STAMINA,
		"health_set": HEALTH_FAINT_HP_RECOVERY,
	},
}


func _ready() -> void:
	# Pausable so SceneTree pause (dialogue, menus) stops survival depletion automatically.
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_init_inventory_slots()
	_load_item_catalog()
	_mount_hud()
	_mount_hotbar_hud()
	_mount_inv_ui()
	_mount_shop_ui()
	_mount_clinic_ui()
	_mount_job_ui()
	_mount_wardrobe_ui()
	_mount_phone_hud()
	_mount_phone_app_ui()
	_mount_phone_counter_ui()
	_init_service_engine()


func _process(delta: float) -> void:
	if not _pause_sources.is_empty():
		return

	_survival_accumulator += delta
	while _survival_accumulator >= SURVIVAL_SECONDS_PER_STEP:
		_survival_accumulator -= SURVIVAL_SECONDS_PER_STEP
		advance_survival_minutes(SURVIVAL_MINUTES_PER_STEP)


func get_health() -> float:
	return _health


func get_stamina() -> float:
	return _stamina


func get_hunger() -> float:
	return _hunger


func get_survival_accumulator() -> float:
	return _survival_accumulator


func is_health_recovery_pending() -> bool:
	return _health_recovery_pending


func set_pause_source(source: String, paused: bool) -> void:
	if source.is_empty():
		return
	if paused:
		_pause_sources[source] = true
	else:
		_pause_sources.erase(source)


func is_survival_paused() -> bool:
	return get_tree().paused or not _pause_sources.is_empty()


func modify_health(delta: float) -> float:
	var next_health: float = clampf(_health + delta, 0.0, max_health)
	var changed: bool = not is_equal_approx(next_health, _health)
	_health = next_health
	if changed:
		health_changed.emit(_health, max_health)
		stats_changed.emit()

	if _health <= 0.0 and not _health_recovery_pending and not _suppress_depletion_signal:
		_health_recovery_pending = true
		health_depleted.emit()

	return _health


func modify_stamina(delta: float) -> float:
	var next_stamina: float = clampf(_stamina + delta, 0.0, max_stamina)
	var changed: bool = not is_equal_approx(next_stamina, _stamina)
	_stamina = next_stamina
	if changed:
		stamina_changed.emit(_stamina, max_stamina)
		stats_changed.emit()
	return _stamina


func modify_hunger(delta: float) -> float:
	var next_hunger: float = clampf(_hunger + delta, 0.0, max_hunger)
	var changed: bool = not is_equal_approx(next_hunger, _hunger)
	_hunger = next_hunger
	if changed:
		hunger_changed.emit(_hunger, max_hunger)
		stats_changed.emit()
	return _hunger


func consume_stamina(amount: float) -> bool:
	if amount <= 0.0:
		return true

	if _stamina >= amount:
		modify_stamina(-amount)
		return true

	var shortage: float = amount - _stamina
	if _stamina > 0.0:
		modify_stamina(-_stamina)
	modify_health(-shortage)
	return false


func advance_survival_minutes(delta_minutes: int) -> void:
	if delta_minutes <= 0:
		return

	var remaining: int = delta_minutes
	while remaining > 0:
		if _health_recovery_pending:
			break
		var chunk: int = mini(remaining, SURVIVAL_MINUTES_PER_STEP)
		remaining -= chunk
		var step_ratio: float = float(chunk) / float(SURVIVAL_MINUTES_PER_STEP)
		if _hunger > 0.0:
			modify_hunger(-HUNGER_DRAIN_PER_10_MIN * step_ratio)
		else:
			modify_health(-STARVATION_HP_DRAIN_PER_10_MIN * step_ratio)


func compute_sleep_duration_minutes(start_hour: int, start_minute: int, wake_hour: int, wake_minute: int) -> int:
	var start_total: int = clampi(start_hour, 0, 23) * 60 + clampi(start_minute, 0, 59)
	var wake_total: int = clampi(wake_hour, 0, 23) * 60 + clampi(wake_minute, 0, 59)
	var diff: int = (wake_total - start_total + GameClock.MINUTES_PER_DAY) % GameClock.MINUTES_PER_DAY
	if diff <= 0:
		return GameClock.MINUTES_PER_DAY
	return diff


func compute_sleep_hunger_loss(sleep_minutes: int) -> float:
	if sleep_minutes <= 0:
		return 0.0
	var steps: float = float(sleep_minutes) / float(SURVIVAL_MINUTES_PER_STEP)
	return steps * HUNGER_DRAIN_PER_10_MIN * SLEEP_HUNGER_DRAIN_MULTIPLIER


func get_recovery_profile(reason: RecoveryReason) -> Dictionary:
	return (_recovery_profiles.get(reason, _recovery_profiles[RecoveryReason.NORMAL_SLEEP]) as Dictionary).duplicate()


func set_recovery_destination(
	reason: RecoveryReason,
	target_scene: String,
	spawn_marker: String,
	facing: String = DEFAULT_RECOVERY_FACING,
	recovery_cost: int = 0
) -> void:
	if not _recovery_profiles.has(reason):
		return
	var profile: Dictionary = _recovery_profiles[reason]
	profile["target_scene"] = target_scene
	profile["spawn_marker"] = spawn_marker
	profile["facing"] = facing
	profile["recovery_cost"] = maxi(0, recovery_cost)


func apply_sleep_recovery(reason: RecoveryReason, sleep_minutes: int, effective_day_index: int = -1) -> void:
	var profile: Dictionary = get_recovery_profile(reason)
	_survival_accumulator = 0.0
	_suppress_depletion_signal = true

	var sleep_hunger_loss: float = compute_sleep_hunger_loss(sleep_minutes)
	if sleep_hunger_loss > 0.0:
		modify_hunger(-sleep_hunger_loss)

	if profile.has("stamina_set"):
		_set_stamina_exact(float(profile["stamina_set"]))

	if profile.has("health_set"):
		_set_health_exact(float(profile["health_set"]))
	elif profile.has("health_delta"):
		var delta: float = float(profile["health_delta"])
		var target_hp: float = _health + delta
		if target_hp <= 0.0 and profile.has("health_min_safeguard"):
			target_hp = float(profile["health_min_safeguard"])
		_set_health_exact(target_hp)

	var recovery_cost: int = int(profile.get("recovery_cost", 0))
	if recovery_cost > 0:
		var paid: int = mini(_money, recovery_cost)
		var unpaid: int = recovery_cost - paid
		if paid > 0:
			spend(paid)
		if unpaid > 0 and reason == RecoveryReason.HEALTH_FAINT:
			var debt_day: int = effective_day_index if effective_day_index >= 1 else get_current_day_index()
			add_debt(
				MEDICAL_DEBT_SOURCE,
				MEDICAL_DEBT_LABEL,
				unpaid,
				MEDICAL_DEBT_GRACE_DAYS,
				debt_day,
				true,
				1.0
			)

	_health_recovery_pending = false
	_suppress_depletion_signal = false


func reset_stats() -> void:
	_survival_accumulator = 0.0
	_health_recovery_pending = false
	_suppress_depletion_signal = true
	_set_health_exact(max_health)
	_set_stamina_exact(max_stamina)
	_set_hunger_exact(max_hunger)
	_suppress_depletion_signal = false


func _set_health_exact(value: float) -> void:
	var clamped: float = clampf(value, 0.0, max_health)
	var changed: bool = not is_equal_approx(clamped, _health)
	_health = clamped
	if changed:
		health_changed.emit(_health, max_health)
		stats_changed.emit()


func _set_stamina_exact(value: float) -> void:
	var clamped: float = clampf(value, 0.0, max_stamina)
	var changed: bool = not is_equal_approx(clamped, _stamina)
	_stamina = clamped
	if changed:
		stamina_changed.emit(_stamina, max_stamina)
		stats_changed.emit()


func _set_hunger_exact(value: float) -> void:
	var clamped: float = clampf(value, 0.0, max_hunger)
	var changed: bool = not is_equal_approx(clamped, _hunger)
	_hunger = clamped
	if changed:
		hunger_changed.emit(_hunger, max_hunger)
		stats_changed.emit()


func get_survival_hud() -> CanvasLayer:
	return _hud


func _mount_hud() -> void:
	if _hud != null and is_instance_valid(_hud):
		return
	if not ResourceLoader.exists(SURVIVAL_HUD_PATH):
		return
	var packed: PackedScene = load(SURVIVAL_HUD_PATH) as PackedScene
	if packed == null:
		return
	_hud = packed.instantiate() as CanvasLayer
	if _hud != null:
		add_child(_hud)


func register_item(item: ItemData) -> void:
	if item == null or item.id.is_empty():
		return
	_item_catalog[item.id] = item


func resolve_item(item_or_id: Variant) -> ItemData:
	if item_or_id is ItemData:
		var item_res: ItemData = item_or_id as ItemData
		register_item(item_res)
		return item_res
	if item_or_id is StringName or item_or_id is String:
		var key: StringName = StringName(item_or_id)
		return _item_catalog.get(key, null) as ItemData
	return null


func get_container_size(container: ContainerType) -> int:
	return _get_container_slots_ref(container).size()


func get_container_slots(container: ContainerType) -> Array[Dictionary]:
	var slots_ref: Array[Dictionary] = _get_container_slots_ref(container)
	var copy: Array[Dictionary] = []
	for slot: Dictionary in slots_ref:
		copy.append(slot.duplicate())
	return copy


func get_container_slot(container: ContainerType, index: int) -> Dictionary:
	var slots_ref: Array[Dictionary] = _get_container_slots_ref(container)
	if index < 0 or index >= slots_ref.size():
		return {}
	return slots_ref[index].duplicate()


func get_inventory_slots() -> Array[Dictionary]:
	return get_container_slots(ContainerType.BACKPACK)


func get_inventory_slot(index: int) -> Dictionary:
	return get_container_slot(ContainerType.BACKPACK, index)


func get_hotbar_slots() -> Array[Dictionary]:
	return get_container_slots(ContainerType.HOTBAR)


func get_hotbar_slot(index: int) -> Dictionary:
	return get_container_slot(ContainerType.HOTBAR, index)


func get_hotbar_hud() -> CanvasLayer:
	return _hotbar_hud_layer


func get_selected_hotbar_index() -> int:
	return _selected_hotbar_index


func set_selected_hotbar_index(index: int) -> void:
	var clamped: int = clampi(index, 0, HOTBAR_SIZE - 1)
	if clamped == _selected_hotbar_index:
		return
	_selected_hotbar_index = clamped
	hotbar_selection_changed.emit(_selected_hotbar_index)


func cycle_hotbar_selection(delta: int) -> int:
	if HOTBAR_SIZE <= 0:
		return 0
	var next_idx: int = posmod(_selected_hotbar_index + delta, HOTBAR_SIZE)
	set_selected_hotbar_index(next_idx)
	return _selected_hotbar_index


## Consumes a FOOD item in the specified (or currently selected) Hotbar slot.
## Explicitly restricts quick-use to FOOD items; CLOTHING/MATERIAL/KEY remain non-usable from Hotbar.
func use_hotbar_slot(index: int = -1) -> Dictionary:
	var target_idx: int = _selected_hotbar_index if index < 0 else index
	if target_idx < 0 or target_idx >= HOTBAR_SIZE:
		return {"consumed": false, "reason": "invalid_slot"}
	var slot_data: Dictionary = get_hotbar_slot(target_idx)
	if slot_data.is_empty():
		return {"consumed": false, "reason": "empty_slot"}
	var item: ItemData = slot_data.get("item", null) as ItemData
	if item == null or not item.can_consume():
		return {"consumed": false, "reason": "not_consumable"}
	return consume_food_in_container(ContainerType.HOTBAR, target_idx)


func add_item_to_container(container: ContainerType, item_or_id: Variant, amount: int = 1) -> int:
	if amount <= 0:
		return 0
	var item: ItemData = resolve_item(item_or_id)
	if item == null or item.id.is_empty():
		push_warning("GameState: attempted to add invalid item '%s'." % [str(item_or_id)])
		return amount

	var slots_ref: Array[Dictionary] = _get_container_slots_ref(container)
	var remaining: int = _merge_and_fill_slots(slots_ref, item, amount)
	var added: int = amount - remaining
	if added > 0:
		item_added.emit(item, added)
		_emit_container_changed(container)

	return remaining


func add_item(item_or_id: Variant, amount: int = 1) -> int:
	if amount <= 0:
		return 0
	var item: ItemData = resolve_item(item_or_id)
	if item == null or item.id.is_empty():
		push_warning("GameState: attempted to add invalid item '%s'." % [str(item_or_id)])
		return amount

	var after_hotbar: int = _merge_and_fill_slots(_hotbar_slots, item, amount)
	var added_hotbar: int = amount - after_hotbar
	var remaining: int = after_hotbar
	var added_backpack: int = 0

	if remaining > 0:
		remaining = _merge_and_fill_slots(_inventory_slots, item, remaining)
		added_backpack = after_hotbar - remaining

	var total_added: int = added_hotbar + added_backpack
	if total_added > 0:
		item_added.emit(item, total_added)
	if added_hotbar > 0:
		_emit_container_changed(ContainerType.HOTBAR)
	if added_backpack > 0:
		_emit_container_changed(ContainerType.BACKPACK)

	return remaining


func collect_item(item_or_id: Variant, amount: int = 1) -> bool:
	return bool(try_collect_world_item(item_or_id, amount).get("collected", false))


func try_collect_world_item(item_or_id: Variant, amount: int = 1) -> Dictionary:
	if amount <= 0:
		return {"collected": true, "retained": false, "remaining": 0}
	var item: ItemData = resolve_item(item_or_id)
	if item == null:
		return {"collected": false, "retained": false, "remaining": amount}

	var remaining: int = add_item(item, amount)
	var added: int = amount - remaining
	var item_label: String = item.display_name if not item.display_name.is_empty() else String(item.id)

	if added > 0 and remaining == 0:
		pickup_feedback.emit("+%d %s" % [added, item_label], false)
		return {"collected": true, "retained": false, "remaining": 0}
	if added > 0 and remaining > 0:
		pickup_feedback.emit("+%d %s (Backpack Full!)" % [added, item_label], true)
	else:
		pickup_feedback.emit("Backpack Full!", true)

	return {
		"collected": false,
		"retained": item.retain_in_world_if_inventory_full,
		"remaining": remaining,
	}


func remove_item_from_slot(container: ContainerType, slot_index: int, amount: int = 1) -> Dictionary:
	if amount <= 0:
		return {"ok": false, "reason": "invalid_amount", "removed": 0, "remaining_in_slot": 0}
	var slots_ref: Array[Dictionary] = _get_container_slots_ref(container)
	if slot_index < 0 or slot_index >= slots_ref.size():
		return {"ok": false, "reason": "invalid_slot", "removed": 0, "remaining_in_slot": 0}
	var slot: Dictionary = slots_ref[slot_index]
	if slot.is_empty():
		return {"ok": false, "reason": "empty_slot", "removed": 0, "remaining_in_slot": 0}

	var item: ItemData = slot.get("item", null) as ItemData
	var qty: int = int(slot.get("quantity", 0))
	if item == null or item.id.is_empty() or qty <= 0:
		return {"ok": false, "reason": "invalid_slot_item", "removed": 0, "remaining_in_slot": 0}
	if amount > qty:
		return {"ok": false, "reason": "insufficient_quantity", "removed": 0, "remaining_in_slot": qty}

	var next_qty: int = qty - amount
	if next_qty <= 0:
		slots_ref[slot_index] = {}
		next_qty = 0
	else:
		slot["quantity"] = next_qty
		slots_ref[slot_index] = slot

	item_removed.emit(item, amount)
	_emit_container_changed(container)
	return {
		"ok": true,
		"reason": "ok",
		"item": item,
		"removed": amount,
		"remaining_in_slot": next_qty,
	}


## Atomically transfers or swaps items between Backpack and Hotbar (or within a container).
## Pass `to_index = -1` for auto-merge/first-empty placement, and `amount = -1` for the full stack.
func transfer_slot(
	from_container: ContainerType,
	from_index: int,
	to_container: ContainerType,
	to_index: int = -1,
	amount: int = -1
) -> Dictionary:
	var src_ref: Array[Dictionary] = _get_container_slots_ref(from_container)
	var dst_ref: Array[Dictionary] = _get_container_slots_ref(to_container)
	if from_index < 0 or from_index >= src_ref.size():
		return {"ok": false, "reason": "invalid_source_slot", "action": "none", "moved": 0}

	var src_slot: Dictionary = src_ref[from_index]
	if src_slot.is_empty():
		return {"ok": false, "reason": "empty_source_slot", "action": "none", "moved": 0}

	var src_item: ItemData = src_slot.get("item", null) as ItemData
	var src_qty: int = int(src_slot.get("quantity", 0))
	if src_item == null or src_item.id.is_empty() or src_qty <= 0:
		return {"ok": false, "reason": "invalid_source_item", "action": "none", "moved": 0}

	var move_qty: int = src_qty if amount < 0 else amount
	if move_qty <= 0 or move_qty > src_qty:
		return {"ok": false, "reason": "invalid_amount", "action": "none", "moved": 0}

	var max_stack: int = src_item.get_effective_max_stack()
	var is_full_stack: bool = move_qty == src_qty

	if to_index >= 0:
		if to_index >= dst_ref.size():
			return {"ok": false, "reason": "invalid_target_slot", "action": "none", "moved": 0}
		if from_container == to_container and from_index == to_index:
			return {"ok": true, "reason": "ok", "action": "noop", "moved": 0, "remaining": src_qty}

		var dst_slot: Dictionary = dst_ref[to_index]
		if dst_slot.is_empty():
			dst_ref[to_index] = {"item": src_item, "quantity": move_qty}
			var rem: int = src_qty - move_qty
			if rem <= 0:
				src_ref[from_index] = {}
			else:
				src_slot["quantity"] = rem
				src_ref[from_index] = src_slot
			_emit_transfer_signals(from_container, to_container)
			return {"ok": true, "reason": "ok", "action": "moved", "moved": move_qty, "remaining": rem}

		var dst_item: ItemData = dst_slot.get("item", null) as ItemData
		var dst_qty: int = int(dst_slot.get("quantity", 0))
		var can_merge: bool = (
			dst_item != null
			and dst_item.id == src_item.id
			and src_item.stackable
			and max_stack > 1
			and dst_qty < max_stack
		)
		if can_merge:
			var merge_qty: int = mini(move_qty, max_stack - dst_qty)
			dst_slot["quantity"] = dst_qty + merge_qty
			dst_ref[to_index] = dst_slot
			var rem_merge: int = src_qty - merge_qty
			if rem_merge <= 0:
				src_ref[from_index] = {}
			else:
				src_slot["quantity"] = rem_merge
				src_ref[from_index] = src_slot
			_emit_transfer_signals(from_container, to_container)
			return {
				"ok": true,
				"reason": "ok",
				"action": "merged" if merge_qty == move_qty else "partial_merged",
				"moved": merge_qty,
				"remaining": rem_merge,
			}

		# Incompatible item, non-stackable item, or destination stack already full: swap only whole stacks cleanly.
		if not is_full_stack:
			return {"ok": false, "reason": "destination_occupied", "action": "none", "moved": 0}

		src_ref[from_index] = dst_slot.duplicate()
		dst_ref[to_index] = src_slot.duplicate()
		_emit_transfer_signals(from_container, to_container)
		return {"ok": true, "reason": "ok", "action": "swapped", "moved": move_qty, "remaining": 0}

	# Auto-placement (`to_index < 0`) into target container
	if from_container == to_container:
		return {"ok": false, "reason": "same_container", "action": "none", "moved": 0}

	var available_space: int = _get_available_space_in_slots(dst_ref, src_item, move_qty)
	if available_space <= 0:
		var full_reason: String = "hotbar_full" if to_container == ContainerType.HOTBAR else "backpack_full"
		return {"ok": false, "reason": full_reason, "action": "none", "moved": 0}

	var transferred: int = mini(move_qty, available_space)
	var unplaced: int = _merge_and_fill_slots(dst_ref, src_item, transferred)
	var actually_moved: int = transferred - unplaced
	var rem_source: int = src_qty - actually_moved
	if rem_source <= 0:
		src_ref[from_index] = {}
	else:
		src_slot["quantity"] = rem_source
		src_ref[from_index] = src_slot

	_emit_transfer_signals(from_container, to_container)
	return {
		"ok": true,
		"reason": "ok",
		"action": "moved" if actually_moved == move_qty else "partial_merged",
		"moved": actually_moved,
		"remaining": rem_source,
	}


func consume_food_in_container(container: ContainerType, slot_index: int) -> Dictionary:
	var slots_ref: Array[Dictionary] = _get_container_slots_ref(container)
	if slot_index < 0 or slot_index >= slots_ref.size():
		return {"consumed": false, "reason": "invalid_slot"}
	var slot: Dictionary = slots_ref[slot_index]
	if slot.is_empty():
		return {"consumed": false, "reason": "empty_slot"}
	var item: ItemData = slot.get("item", null) as ItemData
	if item == null or not item.can_consume():
		return {"consumed": false, "reason": "not_consumable"}

	var needs_hunger: bool = item.hunger_restore > 0.0 and _hunger < max_hunger
	var needs_stamina: bool = item.stamina_restore > 0.0 and _stamina < max_stamina
	if not needs_hunger and not needs_stamina:
		pickup_feedback.emit("Already Full!", true)
		return {"consumed": false, "reason": "already_full"}

	var qty: int = int(slot.get("quantity", 0))
	if qty <= 1:
		slots_ref[slot_index] = {}
	else:
		slot["quantity"] = qty - 1
		slots_ref[slot_index] = slot

	if item.hunger_restore > 0.0:
		modify_hunger(item.hunger_restore)
	if item.stamina_restore > 0.0:
		modify_stamina(item.stamina_restore)

	var parts: Array[String] = []
	if item.hunger_restore > 0.0:
		parts.append("+%d HNG" % roundi(item.hunger_restore))
	if item.stamina_restore > 0.0:
		parts.append("+%d STM" % roundi(item.stamina_restore))
	pickup_feedback.emit("Ate %s (%s)" % [item.display_name, ", ".join(parts)], false)

	item_removed.emit(item, 1)
	_emit_container_changed(container)
	return {"consumed": true, "reason": "ok"}


func consume_food_at_slot(slot_index: int) -> Dictionary:
	return consume_food_in_container(ContainerType.BACKPACK, slot_index)


func remove_item(item_or_id: Variant, amount: int = 1) -> bool:
	if amount <= 0:
		return true
	var item: ItemData = resolve_item(item_or_id)
	if item == null or item.id.is_empty():
		return false
	if get_item_count(item) < amount:
		return false

	var remaining: int = amount
	var bp_removed: int = _deduct_from_slots(_inventory_slots, item, remaining)
	remaining -= bp_removed
	var hb_removed: int = 0
	if remaining > 0:
		hb_removed = _deduct_from_slots(_hotbar_slots, item, remaining)
		remaining -= hb_removed

	item_removed.emit(item, amount)
	if bp_removed > 0:
		_emit_container_changed(ContainerType.BACKPACK)
	if hb_removed > 0:
		_emit_container_changed(ContainerType.HOTBAR)
	return true


func has_item(item_or_id: Variant, amount: int = 1) -> bool:
	if amount <= 0:
		return true
	return get_item_count(item_or_id) >= amount


func get_item_count(item_or_id: Variant) -> int:
	return get_container_item_count(ContainerType.BACKPACK, item_or_id) + get_container_item_count(ContainerType.HOTBAR, item_or_id)


func get_container_item_count(container: ContainerType, item_or_id: Variant) -> int:
	var item: ItemData = resolve_item(item_or_id)
	if item == null or item.id.is_empty():
		return 0
	return _count_in_slots(_get_container_slots_ref(container), item)


func clear_hotbar() -> void:
	var had_items: bool = false
	for i: int in range(_hotbar_slots.size()):
		if not _hotbar_slots[i].is_empty():
			had_items = true
		_hotbar_slots[i] = {}
	if had_items:
		_emit_container_changed(ContainerType.HOTBAR)


func clear_inventory() -> void:
	var had_backpack: bool = false
	for i: int in range(_inventory_slots.size()):
		if not _inventory_slots[i].is_empty():
			had_backpack = true
		_inventory_slots[i] = {}
	if had_backpack:
		_emit_container_changed(ContainerType.BACKPACK)
	clear_hotbar()


func get_money() -> int:
	return _money


func get_formatted_money() -> String:
	return "%d %s" % [_money, CURRENCY_SYMBOL]


func can_afford(amount: int) -> bool:
	return amount >= 0 and _money >= amount


func spend(amount: int) -> bool:
	if amount < 0 or _money < amount:
		return false
	if amount == 0:
		return true
	_money -= amount
	money_changed.emit(_money)
	return true


func earn(amount: int) -> int:
	if amount <= 0:
		return _money
	_money += amount
	money_changed.emit(_money)
	return _money


func set_money(amount: int) -> void:
	var clamped: int = maxi(0, amount)
	var changed: bool = clamped != _money
	_money = clamped
	if changed:
		money_changed.emit(_money)


func reset_wallet() -> void:
	set_money(STARTING_MONEY)


func get_current_day_index() -> int:
	return GameClock.get_calendar_day_index()


## Creates or merges an unpaid debt under `source` (one active merged record per source in GOAL 13).
## Merging keeps the original deadline so an already-overdue debt immediately reflects added charges.
func add_debt(
	source: StringName,
	label: String,
	amount: int,
	grace_days: int = 0,
	created_day_override: int = -1,
	affects_reputation: bool = true,
	reputation_weight: float = 1.0
) -> Dictionary:
	if source.is_empty() or amount <= 0:
		return {}

	var current_day: int = get_current_day_index()
	var created_day: int = created_day_override if created_day_override >= 1 else current_day
	var idx: int = _find_active_debt_index_by_source(source)
	var record_ref: Dictionary
	if idx >= 0:
		record_ref = _debts[idx]
		record_ref["amount"] = int(record_ref["amount"]) + amount
		if String(record_ref.get("label", "")).is_empty() and not label.is_empty():
			record_ref["label"] = label
	else:
		var due_day: int = created_day + maxi(0, grace_days)
		record_ref = {
			"id": source,
			"source": source,
			"label": label if not label.is_empty() else String(source),
			"amount": amount,
			"created_day_index": created_day,
			"due_day_index": due_day,
			"overdue_days": 0,
			"affects_reputation": affects_reputation,
			"reputation_weight": reputation_weight,
		}
		_debts.append(record_ref)

	var safe_copy: Dictionary = _serialize_debt_record(record_ref, current_day)
	debt_added.emit(safe_copy.duplicate(true))
	debt_changed.emit(get_total_debt())
	return safe_copy


## Strictly validates payment amount without clamping, atomically deducts wallet, and reduces debt.
func pay_debt(debt_id: StringName, amount: int) -> Dictionary:
	if amount <= 0:
		return {"ok": false, "reason": "invalid_amount", "paid": 0, "remaining": 0}

	var idx: int = _find_active_debt_index_by_id(debt_id)
	if idx < 0:
		return {"ok": false, "reason": "not_found", "paid": 0, "remaining": 0}

	var entry: Dictionary = _debts[idx]
	var remaining_debt: int = int(entry.get("amount", 0))
	if amount > remaining_debt:
		return {"ok": false, "reason": "exceeds_debt", "paid": 0, "remaining": remaining_debt}
	if not can_afford(amount):
		return {"ok": false, "reason": "insufficient_funds", "paid": 0, "remaining": remaining_debt}
	if not spend(amount):
		return {"ok": false, "reason": "insufficient_funds", "paid": 0, "remaining": remaining_debt}

	var new_remaining: int = remaining_debt - amount
	entry["amount"] = new_remaining
	var source: StringName = StringName(entry.get("source", &""))
	if new_remaining <= 0:
		_debts.remove_at(idx)
		debt_cleared.emit(debt_id, source)

	debt_changed.emit(get_total_debt())
	return {"ok": true, "reason": "ok", "paid": amount, "remaining": maxi(0, new_remaining)}


## Resolves the active merged debt for `source` and delegates directly to `pay_debt()`.
func pay_debt_by_source(source: StringName, amount: int) -> Dictionary:
	if amount <= 0:
		return pay_debt(source, amount)
	var idx: int = _find_active_debt_index_by_source(source)
	if idx < 0:
		return pay_debt(&"", amount)
	return pay_debt(StringName(_debts[idx]["id"]), amount)


func get_total_debt() -> int:
	var total: int = 0
	for entry: Dictionary in _debts:
		var amt: int = int(entry.get("amount", 0))
		if amt > 0:
			total += amt
	return total


func get_debt_by_source(source: StringName) -> int:
	var total: int = 0
	for entry: Dictionary in _debts:
		if StringName(entry.get("source", &"")) == source:
			var amt: int = int(entry.get("amount", 0))
			if amt > 0:
				total += amt
	return total


func get_debts(day_index_override: int = -1) -> Array[Dictionary]:
	var current_day: int = day_index_override if day_index_override >= 1 else get_current_day_index()
	var result: Array[Dictionary] = []
	for entry: Dictionary in _debts:
		if int(entry.get("amount", 0)) > 0:
			result.append(_serialize_debt_record(entry, current_day))
	return result


func get_overdue_debts(day_index_override: int = -1) -> Array[Dictionary]:
	var current_day: int = day_index_override if day_index_override >= 1 else get_current_day_index()
	var result: Array[Dictionary] = []
	for entry: Dictionary in _debts:
		var amt: int = int(entry.get("amount", 0))
		var due_day: int = int(entry.get("due_day_index", 0))
		if amt > 0 and current_day > due_day:
			result.append(_serialize_debt_record(entry, current_day))
	return result


func get_debt_record(debt_id: StringName, day_index_override: int = -1) -> Dictionary:
	var idx: int = _find_active_debt_index_by_id(debt_id)
	if idx < 0:
		return {}
	var current_day: int = day_index_override if day_index_override >= 1 else get_current_day_index()
	return _serialize_debt_record(_debts[idx], current_day)


func get_debt_record_by_source(source: StringName, day_index_override: int = -1) -> Dictionary:
	var idx: int = _find_active_debt_index_by_source(source)
	if idx < 0:
		return {}
	var current_day: int = day_index_override if day_index_override >= 1 else get_current_day_index()
	return _serialize_debt_record(_debts[idx], current_day)


func has_overdue_debt(day_index_override: int = -1) -> bool:
	return not get_overdue_debts(day_index_override).is_empty()


func clear_all_debts() -> void:
	if _debts.is_empty():
		return
	_debts.clear()
	debt_changed.emit(0)


func calculate_clinic_heal_cost() -> int:
	var missing_hp: float = maxf(0.0, max_health - _health)
	if missing_hp <= 0.0 or is_equal_approx(missing_hp, 0.0):
		return 0
	return maxi(CLINIC_MANUAL_HEAL_MIN_FEE, ceili(missing_hp * CLINIC_MANUAL_HEAL_RATE))


func heal_at_clinic() -> Dictionary:
	var cost: int = calculate_clinic_heal_cost()
	if cost <= 0:
		return {"healed": false, "reason": "already_full", "cost": 0}
	if not can_afford(cost):
		pickup_feedback.emit("Not enough %s!" % CURRENCY_SYMBOL, true)
		return {"healed": false, "reason": "insufficient_funds", "cost": cost}
	if not spend(cost):
		return {"healed": false, "reason": "insufficient_funds", "cost": cost}

	_suppress_depletion_signal = true
	_set_health_exact(max_health)
	_suppress_depletion_signal = false
	pickup_feedback.emit("Healed to full HP (-%d %s)" % [cost, CURRENCY_SYMBOL], false)
	return {"healed": true, "reason": "ok", "cost": cost}


func _find_active_debt_index_by_id(debt_id: StringName) -> int:
	if debt_id.is_empty():
		return -1
	for i: int in range(_debts.size()):
		if StringName(_debts[i].get("id", &"")) == debt_id and int(_debts[i].get("amount", 0)) > 0:
			return i
	return -1


func _find_active_debt_index_by_source(source: StringName) -> int:
	if source.is_empty():
		return -1
	for i: int in range(_debts.size()):
		if StringName(_debts[i].get("source", &"")) == source and int(_debts[i].get("amount", 0)) > 0:
			return i
	return -1


func _serialize_debt_record(entry: Dictionary, current_day: int) -> Dictionary:
	var due_day: int = int(entry.get("due_day_index", 0))
	var amt: int = int(entry.get("amount", 0))
	var overdue: int = maxi(0, current_day - due_day) if amt > 0 else 0
	return {
		"id": StringName(entry.get("id", &"")),
		"source": StringName(entry.get("source", &"")),
		"label": String(entry.get("label", "")),
		"amount": amt,
		"created_day_index": int(entry.get("created_day_index", 0)),
		"due_day_index": due_day,
		"overdue_days": overdue,
		"is_overdue": amt > 0 and current_day > due_day,
		"affects_reputation": bool(entry.get("affects_reputation", true)),
		"reputation_weight": float(entry.get("reputation_weight", 1.0)),
	}


func can_add_item(item_or_id: Variant, amount: int = 1) -> bool:
	if amount <= 0:
		return true
	var item: ItemData = resolve_item(item_or_id)
	if item == null or item.id.is_empty():
		return false
	var hotbar_space: int = _get_available_space_in_slots(_hotbar_slots, item, amount)
	if hotbar_space >= amount:
		return true
	var backpack_space: int = _get_available_space_in_slots(_inventory_slots, item, amount - hotbar_space)
	return (hotbar_space + backpack_space) >= amount


## Simulates inserting multiple distinct item/quantity pairs together (Hotbar-first, Backpack overflow)
## without mutating real inventory slots or emitting signals.
func can_add_item_bundle(bundle: Array) -> bool:
	if bundle.is_empty():
		return true
	var sim_hotbar: Array[Dictionary] = _clone_slot_array(_hotbar_slots)
	var sim_backpack: Array[Dictionary] = _clone_slot_array(_inventory_slots)
	for entry: Variant in bundle:
		if not (entry is Dictionary):
			return false
		var d: Dictionary = entry as Dictionary
		var qty: int = int(d.get("quantity", 0))
		if qty <= 0:
			return false
		var item_ref: Variant = d.get("item", d.get("item_id", &""))
		var item: ItemData = resolve_item(item_ref)
		if item == null or item.id.is_empty():
			return false
		var rem: int = _merge_and_fill_slots(sim_hotbar, item, qty)
		if rem > 0:
			rem = _merge_and_fill_slots(sim_backpack, item, rem)
		if rem > 0:
			return false
	return true


func can_add_item_to_container(container: ContainerType, item_or_id: Variant, amount: int = 1) -> bool:
	if amount <= 0:
		return true
	var item: ItemData = resolve_item(item_or_id)
	if item == null or item.id.is_empty():
		return false
	return _get_available_space_in_slots(_get_container_slots_ref(container), item, amount) >= amount


## Returns true if voucher `cand` strictly outranks `best` under deterministic priority:
## 1. Higher discount_percent
## 2. Finite-use before unlimited-use
## 3. Earliest positive expires_day_index (non-expiring last)
## 4. Lowest remaining finite uses
## 5. Stable creation order (created_seq ascending, then voucher_id ascending)
func _is_voucher_higher_priority(cand: Dictionary, best: Dictionary) -> bool:
	var cand_pct: float = clampf(float(cand.get("discount_percent", 0.0)), 0.0, 1.0)
	var best_pct: float = clampf(float(best.get("discount_percent", 0.0)), 0.0, 1.0)
	if not is_equal_approx(cand_pct, best_pct):
		return cand_pct > best_pct

	var cand_unlim: bool = bool(cand.get("unlimited_uses", false))
	var best_unlim: bool = bool(best.get("unlimited_uses", false))
	if cand_unlim != best_unlim:
		return not cand_unlim

	var cand_exp: int = int(cand.get("expires_day_index", -1))
	var best_exp: int = int(best.get("expires_day_index", -1))
	var cand_has_exp: bool = cand_exp > 0
	var best_has_exp: bool = best_exp > 0
	if cand_has_exp != best_has_exp:
		return cand_has_exp
	if cand_has_exp and best_has_exp and cand_exp != best_exp:
		return cand_exp < best_exp

	if not cand_unlim:
		var cand_rem: int = int(cand.get("remaining_uses", 0))
		var best_rem: int = int(best.get("remaining_uses", 0))
		if cand_rem != best_rem:
			return cand_rem < best_rem

	var cand_seq: int = int(cand.get("created_seq", -1))
	var best_seq: int = int(best.get("created_seq", -1))
	if cand_seq >= 0 and best_seq >= 0 and cand_seq != best_seq:
		return cand_seq < best_seq

	return String(cand.get("voucher_id", "")) < String(best.get("voucher_id", ""))


## Read-only active voucher query. Never mutates stored vouchers or emits signals.
func get_active_shop_discounts(shop_id: StringName = &"", day_index_override: int = -1, item_category: int = -1) -> Array[Dictionary]:
	var current_day: int = day_index_override if day_index_override >= 1 else get_current_day_index()
	var target_shop: String = String(shop_id)
	var active: Array[Dictionary] = []
	for v: Dictionary in _service_shop_discounts:
		var exp_day: int = int(v.get("expires_day_index", -1))
		if exp_day > 0 and current_day > exp_day:
			continue
		var is_unlimited: bool = bool(v.get("unlimited_uses", false))
		var rem_uses: int = int(v.get("remaining_uses", 0))
		if is_unlimited:
			if rem_uses < 0:
				continue
		elif rem_uses <= 0:
			continue
		var v_shop: String = String(v.get("shop_id", ""))
		if not target_shop.is_empty() and v_shop != target_shop and v_shop != "*":
			continue
		var v_cat: int = int(v.get("target_category", -1))
		if item_category >= 0 and v_cat >= 0 and v_cat != item_category:
			continue
		active.append(v.duplicate(true))
	active.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return _is_voucher_higher_priority(a, b)
	)
	return active


## Centralized cleanup removing expired or depleted finite vouchers. Emits only when stored state changes.
func prune_expired_shop_discounts(day_index_override: int = -1, emit_if_changed: bool = true) -> int:
	var current_day: int = day_index_override if day_index_override >= 1 else get_current_day_index()
	var removed: int = 0
	for i: int in range(_service_shop_discounts.size() - 1, -1, -1):
		var v: Dictionary = _service_shop_discounts[i]
		var exp_day: int = int(v.get("expires_day_index", -1))
		var is_expired: bool = exp_day > 0 and current_day > exp_day
		var is_unlimited: bool = bool(v.get("unlimited_uses", false))
		var rem_uses: int = int(v.get("remaining_uses", 0))
		var is_depleted: bool = (not is_unlimited) and rem_uses <= 0
		if is_expired or is_depleted:
			_service_shop_discounts.remove_at(i)
			removed += 1
	if removed > 0 and emit_if_changed:
		service_discounts_changed.emit()
	return removed


func get_effective_item_price(item_or_id: Variant, shop_id: StringName = &"", quantity: int = 1) -> Dictionary:
	var qty: int = maxi(1, quantity)
	var item: ItemData = resolve_item(item_or_id)
	if item == null or item.buy_price <= 0:
		return {
			"base_price": 0,
			"final_price": 0,
			"total_price": 0,
			"discounted_units": 0,
			"undiscounted_units": qty,
			"discount_percent": 0.0,
			"voucher_id": "",
			"voucher_unlimited": false,
			"voucher_remaining_uses": 0,
		}
	var base_price: int = item.buy_price
	if shop_id.is_empty():
		return {
			"base_price": base_price,
			"final_price": base_price,
			"total_price": base_price * qty,
			"discounted_units": 0,
			"undiscounted_units": qty,
			"discount_percent": 0.0,
			"voucher_id": "",
			"voucher_unlimited": false,
			"voucher_remaining_uses": 0,
		}

	var active: Array[Dictionary] = get_active_shop_discounts(shop_id, -1, int(item.category))
	if active.is_empty():
		return {
			"base_price": base_price,
			"final_price": base_price,
			"total_price": base_price * qty,
			"discounted_units": 0,
			"undiscounted_units": qty,
			"discount_percent": 0.0,
			"voucher_id": "",
			"voucher_unlimited": false,
			"voucher_remaining_uses": 0,
		}

	var best: Dictionary = active[0]
	var best_percent: float = clampf(float(best.get("discount_percent", 0.0)), 0.0, 1.0)
	var best_voucher_id: String = String(best.get("voucher_id", ""))
	if best_percent <= 0.0 or best_voucher_id.is_empty():
		return {
			"base_price": base_price,
			"final_price": base_price,
			"total_price": base_price * qty,
			"discounted_units": 0,
			"undiscounted_units": qty,
			"discount_percent": 0.0,
			"voucher_id": "",
			"voucher_unlimited": false,
			"voucher_remaining_uses": 0,
		}

	var discounted_unit: int = roundi(float(base_price) * (1.0 - best_percent))
	if best_percent < 1.0:
		discounted_unit = maxi(1, discounted_unit)
	else:
		discounted_unit = 0
	discounted_unit = mini(base_price, discounted_unit)

	var is_unlimited: bool = bool(best.get("unlimited_uses", false))
	var rem_uses: int = int(best.get("remaining_uses", 0))
	var discounted_units: int = qty if is_unlimited else mini(qty, maxi(0, rem_uses))
	var undiscounted_units: int = qty - discounted_units
	var total_price: int = (discounted_units * discounted_unit) + (undiscounted_units * base_price)

	return {
		"base_price": base_price,
		"final_price": discounted_unit,
		"total_price": total_price,
		"discounted_units": discounted_units,
		"undiscounted_units": undiscounted_units,
		"discount_percent": best_percent,
		"voucher_id": best_voucher_id,
		"voucher_unlimited": is_unlimited,
		"voucher_remaining_uses": rem_uses,
	}


func get_item_sell_price(item_or_id: Variant) -> int:
	var item: ItemData = resolve_item(item_or_id)
	if item == null:
		return 0
	return item.get_effective_sell_price()


func sell_item_from_container(container: ContainerType, slot_index: int, quantity: int = 1) -> Dictionary:
	if quantity <= 0:
		return {"sold": false, "reason": "invalid_quantity", "earned": 0}
	var slots_ref: Array[Dictionary] = _get_container_slots_ref(container)
	if slot_index < 0 or slot_index >= slots_ref.size():
		return {"sold": false, "reason": "invalid_slot", "earned": 0}
	var slot: Dictionary = slots_ref[slot_index]
	if slot.is_empty():
		return {"sold": false, "reason": "empty_slot", "earned": 0}
	var item: ItemData = slot.get("item", null) as ItemData
	if item == null or item.id.is_empty():
		return {"sold": false, "reason": "invalid_item", "earned": 0}
	if item.is_story_or_quest_protected:
		return {"sold": false, "reason": "quest_protected", "earned": 0}
	var unit_price: int = item.get_effective_sell_price()
	if unit_price <= 0:
		return {"sold": false, "reason": "not_sellable", "earned": 0}
	var qty_in_slot: int = int(slot.get("quantity", 0))
	if quantity > qty_in_slot:
		return {"sold": false, "reason": "insufficient_quantity", "earned": 0}
	if unit_price > MAX_SAFE_WALLET or quantity > floori(float(MAX_SAFE_WALLET) / float(maxi(1, unit_price))):
		return {"sold": false, "reason": "wallet_limit_exceeded", "earned": 0}
	var total_earned: int = unit_price * quantity
	if (_money + total_earned) > MAX_SAFE_WALLET:
		return {"sold": false, "reason": "wallet_limit_exceeded", "earned": 0}

	var remove_res: Dictionary = remove_item_from_slot(container, slot_index, quantity)
	if not bool(remove_res.get("ok", false)):
		return {"sold": false, "reason": String(remove_res.get("reason", "remove_failed")), "earned": 0}

	earn(total_earned)
	var item_label: String = item.display_name if not item.display_name.is_empty() else String(item.id)
	pickup_feedback.emit("Sold %d %s (+%d %s)" % [quantity, item_label, total_earned, CURRENCY_SYMBOL], false)
	return {"sold": true, "reason": "ok", "earned": total_earned, "item_id": item.id, "quantity": quantity}


func purchase_item(item_or_id: Variant, quantity: int = 1, shop_id: StringName = &"", consume_voucher: bool = true) -> Dictionary:
	if quantity <= 0:
		return {"purchased": false, "reason": "invalid_quantity", "cost": 0}
	var item: ItemData = resolve_item(item_or_id)
	if item == null or item.id.is_empty():
		return {"purchased": false, "reason": "invalid_item", "cost": 0}
	if item.buy_price <= 0:
		return {"purchased": false, "reason": "not_for_sale", "cost": 0}

	var price_info: Dictionary = get_effective_item_price(item, shop_id, quantity)
	var voucher_id: String = String(price_info.get("voucher_id", ""))
	var discounted_units: int = int(price_info.get("discounted_units", 0))
	var undiscounted_units: int = int(price_info.get("undiscounted_units", quantity))
	var voucher_unlimited: bool = bool(price_info.get("voucher_unlimited", false))
	var total_cost: int = int(price_info.get("total_price", item.buy_price * quantity))
	if not can_afford(total_cost):
		pickup_feedback.emit("Not enough %s!" % CURRENCY_SYMBOL, true)
		return {"purchased": false, "reason": "insufficient_funds", "cost": total_cost}
	if not can_add_item(item, quantity):
		pickup_feedback.emit("Backpack Full!", true)
		return {"purchased": false, "reason": "backpack_full", "cost": total_cost}

	spend(total_cost)
	add_item(item, quantity)
	var consumed_uses: int = 0
	if consume_voucher and not voucher_id.is_empty() and discounted_units > 0 and not voucher_unlimited:
		consumed_uses = _consume_shop_discount_voucher(voucher_id, discounted_units)
	get_service_engine().record_shop_purchase(item.id, quantity, shop_id)
	var item_label: String = item.display_name if not item.display_name.is_empty() else String(item.id)
	pickup_feedback.emit("Bought %d %s (-%d %s)" % [quantity, item_label, total_cost, CURRENCY_SYMBOL], false)
	return {
		"purchased": true,
		"reason": "ok",
		"cost": total_cost,
		"discount_percent": float(price_info.get("discount_percent", 0.0)),
		"voucher_id": voucher_id,
		"discounted_units": discounted_units,
		"undiscounted_units": undiscounted_units,
		"consumed_voucher_uses": consumed_uses,
	}


func is_inventory_open() -> bool:
	return _inv_ui != null and is_instance_valid(_inv_ui) and bool(_inv_ui.get("is_open"))


func is_waiter_minigame_active() -> bool:
	if is_shift_active():
		return true
	var current_scene: Node = get_tree().current_scene
	return current_scene is WaiterMinigameScene


func close_inventory() -> void:
	if _inv_ui != null and is_instance_valid(_inv_ui) and _inv_ui.has_method("close"):
		_inv_ui.close()


func open_shop(stock_items: Array, shop_title: String = "Warung Kelabu", shop_id: StringName = &"") -> bool:
	if _shop_ui == null or not is_instance_valid(_shop_ui):
		return false
	if _shop_ui.has_method("open_shop"):
		return bool(_shop_ui.open_shop(stock_items, shop_title, shop_id))
	return false


func is_shop_open() -> bool:
	return _shop_ui != null and is_instance_valid(_shop_ui) and bool(_shop_ui.get("is_open"))


func close_shop() -> void:
	if _shop_ui != null and is_instance_valid(_shop_ui) and _shop_ui.has_method("close"):
		_shop_ui.close()


func open_clinic_ui() -> bool:
	if _clinic_ui == null or not is_instance_valid(_clinic_ui):
		return false
	if _clinic_ui.has_method("open_clinic"):
		return bool(_clinic_ui.open_clinic())
	return false


func is_clinic_open() -> bool:
	return _clinic_ui != null and is_instance_valid(_clinic_ui) and bool(_clinic_ui.get("is_open"))


func close_clinic_ui() -> void:
	if _clinic_ui != null and is_instance_valid(_clinic_ui) and _clinic_ui.has_method("close"):
		_clinic_ui.close()


func open_job_ui(job: JobData) -> bool:
	if job == null or _job_ui == null or not is_instance_valid(_job_ui):
		return false
	if _job_ui.has_method("open_job"):
		return bool(_job_ui.open_job(job))
	return false


func is_job_open() -> bool:
	return _job_ui != null and is_instance_valid(_job_ui) and bool(_job_ui.get("is_open"))


func close_job_ui() -> void:
	if _job_ui != null and is_instance_valid(_job_ui) and _job_ui.has_method("close"):
		_job_ui.close()


func open_wardrobe_ui() -> bool:
	if _wardrobe_ui == null or not is_instance_valid(_wardrobe_ui):
		return false
	if _wardrobe_ui.has_method("open_wardrobe"):
		return bool(_wardrobe_ui.open_wardrobe())
	return false


func is_wardrobe_open() -> bool:
	return _wardrobe_ui != null and is_instance_valid(_wardrobe_ui) and bool(_wardrobe_ui.get("is_open"))


func close_wardrobe_ui() -> void:
	if _wardrobe_ui != null and is_instance_valid(_wardrobe_ui) and _wardrobe_ui.has_method("close"):
		_wardrobe_ui.close()


func open_phone_ui() -> bool:
	if not has_service_phone():
		return false
	if _phone_app_ui == null or not is_instance_valid(_phone_app_ui):
		return false
	if _phone_app_ui.has_method("open_phone"):
		return bool(_phone_app_ui.open_phone())
	return false


func is_phone_open() -> bool:
	return _phone_app_ui != null and is_instance_valid(_phone_app_ui) and bool(_phone_app_ui.get("is_open"))


func close_phone_ui() -> void:
	if _phone_app_ui != null and is_instance_valid(_phone_app_ui) and _phone_app_ui.has_method("close"):
		_phone_app_ui.close()


func open_phone_counter_ui() -> bool:
	if _phone_counter_ui == null or not is_instance_valid(_phone_counter_ui):
		return false
	if _phone_counter_ui.has_method("open_counter"):
		return bool(_phone_counter_ui.open_counter())
	return false


func is_phone_counter_open() -> bool:
	return _phone_counter_ui != null and is_instance_valid(_phone_counter_ui) and bool(_phone_counter_ui.get("is_open"))


func close_phone_counter_ui() -> void:
	if _phone_counter_ui != null and is_instance_valid(_phone_counter_ui) and _phone_counter_ui.has_method("close"):
		_phone_counter_ui.close()


func get_phone_hud() -> CanvasLayer:
	return _phone_hud_layer


func register_active_dialogue(dialogue_node: Node) -> void:
	if dialogue_node != null and is_instance_valid(dialogue_node):
		_active_dialogue = dialogue_node


func unregister_active_dialogue(dialogue_node: Node) -> void:
	if _active_dialogue == dialogue_node or _active_dialogue == null or not is_instance_valid(_active_dialogue):
		_active_dialogue = null


func is_dialogue_open() -> bool:
	if _active_dialogue == null or not is_instance_valid(_active_dialogue) or _active_dialogue.is_queued_for_deletion():
		return false
	if _active_dialogue.has_method("is_dialogue_open"):
		return bool(_active_dialogue.is_dialogue_open())
	return bool(_active_dialogue.get("d_active"))


func close_active_dialogue() -> void:
	if _active_dialogue != null and is_instance_valid(_active_dialogue) and not _active_dialogue.is_queued_for_deletion():
		if _active_dialogue.has_method("force_close"):
			_active_dialogue.force_close()
	_active_dialogue = null


func has_non_dialogue_modal_open() -> bool:
	return is_inventory_open() or is_shop_open() or is_clinic_open() or is_job_open() or is_wardrobe_open() or is_phone_open() or is_phone_counter_open()


func is_only_phone_modal_pausing() -> bool:
	return (
		is_phone_open()
		and not is_dialogue_open()
		and not is_inventory_open()
		and not is_shop_open()
		and not is_clinic_open()
		and not is_job_open()
		and not is_wardrobe_open()
		and not is_phone_counter_open()
		and not is_waiter_minigame_active()
	)


func is_only_dialogue_modal_pausing() -> bool:
	return is_dialogue_open() and not has_non_dialogue_modal_open() and not is_waiter_minigame_active()


func is_modal_open() -> bool:
	return has_non_dialogue_modal_open() or is_dialogue_open()


func close_all_modals() -> void:
	close_active_dialogue()
	close_inventory()
	close_shop()
	close_clinic_ui()
	close_job_ui()
	close_wardrobe_ui()
	close_phone_ui()
	close_phone_counter_ui()


func get_equipped_outfit() -> StringName:
	return equipped_outfit_id


func is_equip_slot_functional(equip_slot: ItemData.EquipSlot) -> bool:
	return equip_slot in FUNCTIONAL_EQUIP_SLOTS


func get_equipped_item(equip_slot: ItemData.EquipSlot) -> ItemData:
	return _equipment_slots.get(equip_slot, null) as ItemData


func get_equipment_slots() -> Dictionary:
	return _equipment_slots.duplicate()


func _find_outfit_location(outfit_id: StringName) -> Dictionary:
	if outfit_id.is_empty():
		return {}
	for equip_slot_key: Variant in _equipment_slots.keys():
		var eq_item: ItemData = _equipment_slots[equip_slot_key] as ItemData
		if eq_item != null and eq_item.can_equip() and eq_item.outfit_id == outfit_id:
			return {"equipped": true, "equip_slot": equip_slot_key}
	for container: ContainerType in [ContainerType.BACKPACK, ContainerType.HOTBAR]:
		var slots_ref: Array[Dictionary] = _get_container_slots_ref(container)
		for i: int in range(slots_ref.size()):
			var slot: Dictionary = slots_ref[i]
			if slot.is_empty():
				continue
			var item: ItemData = slot.get("item", null) as ItemData
			var qty: int = int(slot.get("quantity", 0))
			if item != null and qty > 0 and item.can_equip() and item.outfit_id == outfit_id:
				return {"equipped": false, "container": container, "slot_index": i}
	return {}


func _collect_owned_outfits_in_slots(slots_ref: Array[Dictionary], seen: Dictionary, owned: Array[ItemData]) -> void:
	for slot: Dictionary in slots_ref:
		if slot.is_empty():
			continue
		var item: ItemData = slot.get("item", null) as ItemData
		var qty: int = int(slot.get("quantity", 0))
		if item != null and qty > 0 and item.can_equip() and not seen.has(item.outfit_id):
			seen[item.outfit_id] = true
			owned.append(item)


func has_outfit_item(outfit_id: StringName) -> bool:
	return not _find_outfit_location(outfit_id).is_empty()


func get_owned_outfits() -> Array[ItemData]:
	var owned: Array[ItemData] = []
	var seen: Dictionary = {}
	for equip_slot_key: Variant in _equipment_slots.keys():
		var eq_item: ItemData = _equipment_slots[equip_slot_key] as ItemData
		if eq_item != null and eq_item.can_equip() and not seen.has(eq_item.outfit_id):
			seen[eq_item.outfit_id] = true
			owned.append(eq_item)
	_collect_owned_outfits_in_slots(_inventory_slots, seen, owned)
	_collect_owned_outfits_in_slots(_hotbar_slots, seen, owned)
	return owned


## Moves a clothing item from Backpack into its matching Equipment slot.
## Performs an atomic in-place swap if that Equipment slot is already occupied.
func equip_from_backpack(slot_index: int) -> Dictionary:
	return equip_from_container(ContainerType.BACKPACK, slot_index)


## Moves a clothing item from the specified container slot into its matching Equipment slot.
## Performs an atomic in-place swap if that Equipment slot is already occupied.
func equip_from_container(container: ContainerType, slot_index: int) -> Dictionary:
	var slots_ref: Array[Dictionary] = _get_container_slots_ref(container)
	if slot_index < 0 or slot_index >= slots_ref.size():
		return {"ok": false, "reason": "invalid_slot", "action": "none", "outfit_id": equipped_outfit_id}
	var slot_data: Dictionary = slots_ref[slot_index]
	if slot_data.is_empty():
		return {"ok": false, "reason": "empty_slot", "action": "none", "outfit_id": equipped_outfit_id}

	var item: ItemData = slot_data.get("item", null) as ItemData
	var qty: int = int(slot_data.get("quantity", 0))
	if item == null or qty <= 0 or not item.can_equip():
		return {"ok": false, "reason": "not_clothing", "action": "none", "outfit_id": equipped_outfit_id}
	if not is_equip_slot_functional(item.equip_slot):
		return {"ok": false, "reason": "slot_not_functional", "action": "none", "outfit_id": equipped_outfit_id}

	var target_slot: ItemData.EquipSlot = item.equip_slot
	var previous_item: ItemData = get_equipped_item(target_slot)

	if qty == 1:
		if previous_item != null:
			slots_ref[slot_index] = {"item": previous_item, "quantity": 1}
		else:
			slots_ref[slot_index] = {}
	else:
		if previous_item != null and not can_add_item_to_container(container, previous_item, 1):
			pickup_feedback.emit("Backpack Full!", true)
			return {"ok": false, "reason": "backpack_full", "action": "none", "outfit_id": equipped_outfit_id}
		slot_data["quantity"] = qty - 1
		slots_ref[slot_index] = slot_data
		if previous_item != null:
			for i: int in range(slots_ref.size()):
				if slots_ref[i].is_empty():
					slots_ref[i] = {"item": previous_item, "quantity": 1}
					break

	_equipment_slots[target_slot] = item
	_sync_equipped_outfit_id()
	equipment_changed.emit(target_slot, item)
	_emit_container_changed(container)
	return {
		"ok": true,
		"reason": "ok",
		"action": "swapped" if previous_item != null else "equipped",
		"outfit_id": equipped_outfit_id,
		"equip_slot": target_slot,
		"item": item,
		"swapped_item": previous_item,
	}


## Moves an equipped item back into Backpack (optionally to a specific empty slot).
## Fails safely with `backpack_full` if no Backpack slot is available.
func unequip_slot(equip_slot: ItemData.EquipSlot, target_backpack_index: int = -1) -> Dictionary:
	if not is_equip_slot_functional(equip_slot):
		return {"ok": false, "reason": "slot_not_functional", "action": "none", "outfit_id": equipped_outfit_id}

	var equipped_item: ItemData = get_equipped_item(equip_slot)
	if equipped_item == null:
		return {"ok": true, "reason": "ok", "action": "already_empty", "outfit_id": equipped_outfit_id, "item": null}

	var dest_index: int = -1
	if target_backpack_index >= 0:
		if target_backpack_index >= _inventory_slots.size():
			return {"ok": false, "reason": "invalid_slot", "action": "none", "outfit_id": equipped_outfit_id}
		if not _inventory_slots[target_backpack_index].is_empty():
			return {"ok": false, "reason": "target_slot_occupied", "action": "none", "outfit_id": equipped_outfit_id}
		dest_index = target_backpack_index
	else:
		for i: int in range(_inventory_slots.size()):
			if _inventory_slots[i].is_empty():
				dest_index = i
				break
		if dest_index < 0:
			pickup_feedback.emit("Backpack Full!", true)
			return {"ok": false, "reason": "backpack_full", "action": "none", "outfit_id": equipped_outfit_id}

	_equipment_slots[equip_slot] = null
	_inventory_slots[dest_index] = {"item": equipped_item, "quantity": 1}
	_sync_equipped_outfit_id()
	equipment_changed.emit(equip_slot, null)
	inventory_changed.emit()
	return {
		"ok": true,
		"reason": "ok",
		"action": "unequipped",
		"outfit_id": equipped_outfit_id,
		"equip_slot": equip_slot,
		"item": equipped_item,
	}


func equip_outfit(outfit_id: StringName) -> Dictionary:
	if outfit_id.is_empty():
		return unequip_slot(ItemData.EquipSlot.BODY)
	if equipped_outfit_id == outfit_id and get_equipped_item(ItemData.EquipSlot.BODY) != null:
		return {"ok": true, "reason": "ok", "action": "equipped", "outfit_id": equipped_outfit_id}
	var loc: Dictionary = _find_outfit_location(outfit_id)
	if loc.is_empty() or bool(loc.get("equipped", false)):
		return {"ok": false, "reason": "not_owned", "action": "none", "outfit_id": equipped_outfit_id}
	return equip_from_container(loc["container"] as ContainerType, int(loc["slot_index"]))


func unequip_outfit() -> Dictionary:
	return unequip_slot(ItemData.EquipSlot.BODY)


func equip_clothing_at_slot(slot_index: int) -> Dictionary:
	var res: Dictionary = equip_from_backpack(slot_index)
	if bool(res.get("ok", false)):
		var item: ItemData = res.get("item", null) as ItemData
		if item != null:
			pickup_feedback.emit("Equipped %s" % item.display_name, false)
	return res


func clear_equipment() -> void:
	var any_cleared: bool = false
	for equip_slot_key: Variant in _equipment_slots.keys():
		if _equipment_slots[equip_slot_key] != null:
			_equipment_slots[equip_slot_key] = null
			any_cleared = true
			equipment_changed.emit(equip_slot_key as ItemData.EquipSlot, null)
	_sync_equipped_outfit_id()
	if any_cleared:
		inventory_changed.emit()


func _sync_equipped_outfit_id() -> void:
	var body_item: ItemData = _equipment_slots.get(ItemData.EquipSlot.BODY, null) as ItemData
	var next_id: StringName = body_item.outfit_id if body_item != null else &""
	var changed: bool = equipped_outfit_id != next_id
	equipped_outfit_id = next_id
	if changed:
		outfit_changed.emit(equipped_outfit_id)


func apply_for_job(job: JobData) -> Dictionary:
	if job == null or job.job_id.is_empty():
		return {"ok": false, "reason": "invalid_job"}
	var rec: Dictionary = _employment_records.get(job.job_id, {})
	if bool(rec.get("fired", false)):
		return {"ok": false, "reason": "fired_permanently"}
	if bool(rec.get("hired", false)):
		return {"ok": false, "reason": "already_hired"}

	_employment_records[job.job_id] = {
		"job_id": job.job_id,
		"hired": true,
		"warnings": int(rec.get("warnings", 0)),
		"fired": false,
		"total_shifts": int(rec.get("total_shifts", 0)),
		"last_worked_day_index": int(rec.get("last_worked_day_index", -1)),
	}
	job_hired.emit(job.job_id)
	job_state_changed.emit(job.job_id)
	return {"ok": true, "reason": "ok"}


func is_hired(job_id: StringName) -> bool:
	var rec: Dictionary = _employment_records.get(job_id, {})
	return bool(rec.get("hired", false)) and not bool(rec.get("fired", false))


func is_fired(job_id: StringName) -> bool:
	var rec: Dictionary = _employment_records.get(job_id, {})
	return bool(rec.get("fired", false))


func get_job_warnings(job_id: StringName) -> int:
	var rec: Dictionary = _employment_records.get(job_id, {})
	return int(rec.get("warnings", 0))


func get_job_record(job_id: StringName) -> Dictionary:
	if not _employment_records.has(job_id):
		return {}
	return (_employment_records[job_id] as Dictionary).duplicate(true)


func has_worked_today(day_index_override: int = -1) -> bool:
	var current_day: int = day_index_override if day_index_override >= 1 else get_current_day_index()
	return _last_shift_day_index == current_day


func is_shift_active() -> bool:
	return not _active_shift.is_empty() and not bool(_active_shift.get("completed", false))


func get_active_shift_job() -> JobData:
	if not is_shift_active():
		return null
	return _active_shift.get("job", null) as JobData


func is_within_shift_hours(job: JobData) -> bool:
	if job == null:
		return false
	var total_minutes: int = GameClock.get_hour() * 60 + GameClock.get_minute()
	var start_minutes: int = job.shift_start_hour * 60
	var end_hour: int = job.checkin_end_hour if job.checkin_end_hour >= 0 else job.shift_end_hour
	var end_minutes: int = end_hour * 60
	if start_minutes < end_minutes:
		return total_minutes >= start_minutes and total_minutes < end_minutes
	if start_minutes > end_minutes:
		return total_minutes >= start_minutes or total_minutes < end_minutes
	return false


func can_start_shift(job: JobData, allow_job_modal: bool = false) -> Dictionary:
	if job == null or job.job_id.is_empty():
		return {"ok": false, "reason": "invalid_job", "message": "Invalid job."}
	if SceneTransition.is_transitioning():
		return {"ok": false, "reason": "transitioning", "message": "Scene transition in progress."}
	if is_inventory_open() or is_shop_open() or is_clinic_open() or (not allow_job_modal and is_job_open()):
		return {"ok": false, "reason": "modal_open", "message": "Close active menu first."}
	if is_shift_active():
		return {"ok": false, "reason": "shift_already_active", "message": "A shift is already active."}
	if is_fired(job.job_id):
		return {"ok": false, "reason": "fired", "message": "You were fired from this job."}
	if not is_hired(job.job_id):
		return {"ok": false, "reason": "not_hired", "message": "Apply for this job first."}
	if has_worked_today():
		return {"ok": false, "reason": "already_worked_today", "message": "Already worked a shift today."}
	if not is_within_shift_hours(job):
		var total_minutes: int = GameClock.get_hour() * 60 + GameClock.get_minute()
		var start_minutes: int = job.shift_start_hour * 60
		var end_hour: int = job.checkin_end_hour if job.checkin_end_hour >= 0 else job.shift_end_hour
		var end_minutes: int = end_hour * 60
		if start_minutes < end_minutes:
			if total_minutes < start_minutes:
				return {"ok": false, "reason": "too_early", "message": "Too early! Check-in: %s." % job.get_checkin_window_text()}
			return {"ok": false, "reason": "too_late", "message": "Too late! Check-in was %s." % job.get_checkin_window_text()}
		return {"ok": false, "reason": "outside_shift_hours", "message": "Check-in: %s." % job.get_checkin_window_text()}
	if not job.required_outfit_id.is_empty() and equipped_outfit_id != job.required_outfit_id:
		return {"ok": false, "reason": "missing_outfit", "message": "Requires outfit: %s." % String(job.required_outfit_id)}
	if _stamina < job.stamina_cost:
		return {"ok": false, "reason": "insufficient_stamina", "message": "Not enough Stamina (%d/%d STM)." % [roundi(_stamina), roundi(job.stamina_cost)]}
	if job.minigame_scene.is_empty():
		return {"ok": false, "reason": "missing_scene", "message": "Shift scene unavailable."}
	return {"ok": true, "reason": "ok", "message": "Ready to start shift."}


func start_shift(job: JobData, trigger_transition: bool = true) -> Dictionary:
	var check_res: Dictionary = can_start_shift(job, true)
	if not bool(check_res.get("ok", false)):
		return check_res

	var start_day: int = get_current_day_index()
	_active_shift = {
		"job": job,
		"started_day_index": start_day,
		"completed": false,
	}
	_last_shift_day_index = start_day

	consume_stamina(job.stamina_cost)
	close_all_modals()
	shift_started.emit(job.job_id)

	if trigger_transition:
		SceneTransition.transition_to(job.minigame_scene, "", "")

	return {"ok": true, "reason": "ok", "job_id": job.job_id}


func complete_shift(outcome: ShiftOutcome, trigger_transition: bool = true) -> Dictionary:
	if not is_shift_active():
		return {"ok": false, "reason": "no_active_shift", "pay": 0}

	_active_shift["completed"] = true
	var job: JobData = _active_shift.get("job", null) as JobData
	var started_day: int = int(_active_shift.get("started_day_index", get_current_day_index()))
	_active_shift.clear()

	if job == null or job.job_id.is_empty():
		return {"ok": false, "reason": "invalid_job", "pay": 0}

	var rec: Dictionary = _employment_records.get(job.job_id, {
		"job_id": job.job_id,
		"hired": true,
		"warnings": 0,
		"fired": false,
		"total_shifts": 0,
		"last_worked_day_index": -1,
	})

	var pay: int = 0
	var warning_added: int = 0
	var became_fired: bool = false

	match outcome:
		ShiftOutcome.FULL_PAY:
			pay = job.base_pay
		ShiftOutcome.REDUCED_PAY:
			pay = floori(float(job.base_pay) * 0.5)
		ShiftOutcome.NO_PAY:
			pay = 0
		ShiftOutcome.WARNING:
			warning_added = 1
			rec["warnings"] = int(rec.get("warnings", 0)) + 1
			if int(rec["warnings"]) >= job.max_warnings:
				became_fired = true
		ShiftOutcome.FIRED:
			became_fired = true

	if became_fired:
		rec["fired"] = true
		rec["hired"] = false

	rec["total_shifts"] = int(rec.get("total_shifts", 0)) + 1
	rec["last_worked_day_index"] = started_day
	_employment_records[job.job_id] = rec
	_last_shift_day_index = maxi(_last_shift_day_index, started_day)

	if pay > 0:
		earn(pay)

	GameClock.advance_to_time(job.shift_end_hour, 0, false)

	var result: Dictionary = {
		"ok": true,
		"job_id": job.job_id,
		"outcome": outcome,
		"pay": pay,
		"warning_added": warning_added,
		"warnings": int(rec.get("warnings", 0)),
		"fired": bool(rec.get("fired", false)),
	}
	job_state_changed.emit(job.job_id)
	shift_completed.emit(result)

	if trigger_transition and not job.return_scene.is_empty():
		SceneTransition.transition_to(job.return_scene, job.return_spawn_marker, job.return_facing)

	return result


func reset_employment() -> void:
	_employment_records.clear()
	_last_shift_day_index = -1
	_active_shift.clear()
	clear_equipment()


func _clone_slot_array(slots_ref: Array[Dictionary]) -> Array[Dictionary]:
	var cloned: Array[Dictionary] = []
	for slot: Dictionary in slots_ref:
		cloned.append(slot.duplicate())
	return cloned


func _consume_shop_discount_voucher(voucher_id: String, uses_consumed: int = 1) -> int:
	var consumed: int = 0
	var collection_changed: bool = false
	var target_consume: int = maxi(1, uses_consumed)
	for i: int in range(_service_shop_discounts.size()):
		var v: Dictionary = _service_shop_discounts[i]
		if String(v.get("voucher_id", "")) != voucher_id:
			continue
		if bool(v.get("unlimited_uses", false)):
			break
		var rem: int = int(v.get("remaining_uses", 0))
		if rem > 0:
			consumed = mini(rem, target_consume)
			var next_rem: int = rem - consumed
			if next_rem <= 0:
				_service_shop_discounts.remove_at(i)
			else:
				v["remaining_uses"] = next_rem
				_service_shop_discounts[i] = v
			collection_changed = true
		break
	var pruned: int = prune_expired_shop_discounts(-1, false)
	if collection_changed or pruned > 0:
		service_discounts_changed.emit()
	return consumed


func add_service_shop_discount_voucher(
	shop_id: StringName,
	discount_percent: float,
	uses: int = 1,
	valid_days: int = 0,
	source_request_id: String = "",
	day_index_override: int = -1,
	unlimited_uses: bool = false,
	target_category: int = -1
) -> Dictionary:
	var disc_val: Dictionary = ServiceRewardDef.validate_discount_params(shop_id, discount_percent, uses, valid_days, unlimited_uses, target_category)
	if not bool(disc_val.get("valid", false)):
		return {}
	prune_expired_shop_discounts(-1, false)
	var current_day: int = day_index_override if day_index_override >= 1 else get_current_day_index()
	var voucher: Dictionary = {
		"voucher_id": "vch_%d_%d" % [current_day, _next_service_voucher_seq],
		"shop_id": String(shop_id),
		"target_category": target_category,
		"discount_percent": clampf(discount_percent, 0.0, 1.0),
		"remaining_uses": 0 if unlimited_uses else uses,
		"unlimited_uses": unlimited_uses,
		"expires_day_index": (current_day + valid_days) if valid_days > 0 else -1,
		"created_seq": _next_service_voucher_seq,
		"source_request_id": source_request_id,
	}
	_next_service_voucher_seq += 1
	_service_shop_discounts.append(voucher)
	service_discounts_changed.emit()
	return voucher.duplicate(true)


## Read-only query of unused, non-expired Exclusive Access Vouchers.
func get_active_access_vouchers(target_id: StringName = &"", day_index_override: int = -1) -> Array[Dictionary]:
	var current_day: int = day_index_override if day_index_override >= 1 else get_current_day_index()
	var target_str: String = String(target_id)
	var out: Array[Dictionary] = []
	for v: Dictionary in _service_access_vouchers:
		if int(v.get("uses_remaining", 0)) <= 0:
			continue
		var exp_day: int = int(v.get("expires_day_index", -1))
		if exp_day > 0 and current_day > exp_day:
			continue
		if not target_str.is_empty() and String(v.get("target_id", "")) != target_str:
			continue
		out.append(v.duplicate(true))
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var a_exp: int = int(a.get("expires_day_index", -1))
		var b_exp: int = int(b.get("expires_day_index", -1))
		if (a_exp > 0) != (b_exp > 0):
			return a_exp > 0
		if a_exp > 0 and b_exp > 0 and a_exp != b_exp:
			return a_exp < b_exp
		return int(a.get("created_seq", 0)) < int(b.get("created_seq", 0))
	)
	return out


func has_active_access_voucher(access_voucher_id: StringName = &"", target_id: StringName = &"", day_index_override: int = -1) -> bool:
	var av_str: String = String(access_voucher_id)
	for v: Dictionary in get_active_access_vouchers(target_id, day_index_override):
		if av_str.is_empty() or String(v.get("access_voucher_id", "")) == av_str:
			return true
	return false


func prune_expired_access_vouchers(day_index_override: int = -1, emit_if_changed: bool = true) -> int:
	var current_day: int = day_index_override if day_index_override >= 1 else get_current_day_index()
	var removed: int = 0
	for i: int in range(_service_access_vouchers.size() - 1, -1, -1):
		var v: Dictionary = _service_access_vouchers[i]
		var exp_day: int = int(v.get("expires_day_index", -1))
		var is_expired: bool = exp_day > 0 and current_day > exp_day
		var is_used: bool = int(v.get("uses_remaining", 0)) <= 0
		if is_expired or is_used:
			_service_access_vouchers.remove_at(i)
			removed += 1
	if removed > 0 and emit_if_changed:
		service_access_vouchers_changed.emit()
	return removed


func add_service_access_voucher(
	access_voucher_id: StringName,
	target_id: StringName,
	valid_days: int = 7,
	source_request_id: String = "",
	day_index_override: int = -1
) -> Dictionary:
	var val: Dictionary = ServiceRewardDef.validate_access_voucher_params(access_voucher_id, target_id, valid_days)
	if not bool(val.get("valid", false)):
		return {}
	prune_expired_access_vouchers(-1, false)
	var current_day: int = day_index_override if day_index_override >= 1 else get_current_day_index()
	var voucher: Dictionary = {
		"voucher_id": "avch_%d_%d" % [current_day, _next_access_voucher_seq],
		"access_voucher_id": String(access_voucher_id),
		"target_id": String(target_id),
		"uses_remaining": 1,
		"expires_day_index": (current_day + valid_days) if valid_days > 0 else -1,
		"created_seq": _next_access_voucher_seq,
		"source_request_id": source_request_id,
	}
	_next_access_voucher_seq += 1
	_service_access_vouchers.append(voucher)
	service_access_vouchers_changed.emit()
	return voucher.duplicate(true)


func register_default_exclusive_access_offers() -> void:
	_exclusive_access_offers.clear()
	register_exclusive_access_offer({
		"voucher_id": &"vch_lencana_kelabu",
		"target_id": &"lencana_kelabu",
		"item_id": &"lencana_kelabu",
		"vendor_id": ACCESS_VOUCHER_VENDOR_ID,
		"price": LENCANA_KELABU_REDEEM_PRICE,
		"display_name": "Lencana Kelabu",
	})
	register_exclusive_access_offer({
		"voucher_id": &"vch_piagam_kelabu",
		"target_id": &"piagam_kelabu",
		"item_id": &"piagam_kelabu",
		"vendor_id": ACCESS_VOUCHER_VENDOR_ID,
		"price": PIAGAM_KELABU_REDEEM_PRICE,
		"display_name": "Piagam Kelabu",
	})
	register_exclusive_access_offer({
		"voucher_id": &"vch_jam_saku_kelabu",
		"target_id": &"jam_saku_kelabu",
		"item_id": &"jam_saku_kelabu",
		"vendor_id": ACCESS_VOUCHER_VENDOR_ID,
		"price": JAM_SAKU_KELABU_REDEEM_PRICE,
		"display_name": "Jam Saku Kelabu",
	})


func register_exclusive_access_offer(offer_data: Dictionary) -> Dictionary:
	var target_id: StringName = StringName(offer_data.get("target_id", &""))
	var av_id: StringName = StringName(offer_data.get("voucher_id", offer_data.get("required_access_voucher_id", &"")))
	var vendor_id: StringName = StringName(offer_data.get("vendor_id", ACCESS_VOUCHER_VENDOR_ID))
	var price: int = int(offer_data.get("price", -1))
	if target_id.is_empty() or av_id.is_empty() or price < 0:
		return {"ok": false, "reason": "invalid_offer_fields"}
	if vendor_id != ACCESS_VOUCHER_VENDOR_ID:
		return {"ok": false, "reason": "invalid_vendor"}
	if not _exclusive_access_offers.has(target_id) and _exclusive_access_offers.size() >= MAX_EXCLUSIVE_ACCESS_OFFERS:
		return {"ok": false, "reason": "exclusive_offer_catalog_full"}

	var item_var: Variant = offer_data.get("item", null)
	var item_res: ItemData = item_var as ItemData if item_var is ItemData else resolve_item(offer_data.get("item_id", target_id))
	if item_res == null or item_res.id.is_empty():
		return {"ok": false, "reason": "invalid_exclusive_item"}

	var disp: String = String(offer_data.get("display_name", "")).strip_edges()
	if disp.is_empty():
		disp = item_res.display_name if not item_res.display_name.is_empty() else String(target_id).capitalize()

	var normalized: Dictionary = {
		"target_id": target_id,
		"item_id": item_res.id,
		"item": item_res,
		"voucher_id": av_id,
		"required_access_voucher_id": av_id,
		"vendor_id": vendor_id,
		"price": price,
		"display_name": disp,
	}
	_exclusive_access_offers[target_id] = normalized
	return {"ok": true, "reason": "ok", "offer": normalized.duplicate()}


func unregister_exclusive_access_offer(target_id: StringName) -> bool:
	return _exclusive_access_offers.erase(target_id)


func clear_exclusive_access_offers() -> void:
	_exclusive_access_offers.clear()


func get_registered_exclusive_access_offers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key: Variant in _exclusive_access_offers.keys():
		var rec: Dictionary = _exclusive_access_offers[key] as Dictionary
		out.append(rec.duplicate())
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return String(a.get("target_id", "")) < String(b.get("target_id", ""))
	)
	return out


func get_exclusive_access_offer(target_id: StringName) -> Dictionary:
	if target_id.is_empty() or not _exclusive_access_offers.has(target_id):
		return {}
	return (_exclusive_access_offers[target_id] as Dictionary).duplicate()


## Atomically redeems an Exclusive Access Voucher with Bang Hendra for the registered target item.
func redeem_access_voucher(
	access_voucher_id: StringName,
	target_id: StringName,
	vendor_id: StringName = &"bang_hendra",
	simulate_failure_after_spend: bool = false
) -> Dictionary:
	if vendor_id != ACCESS_VOUCHER_VENDOR_ID:
		return {"ok": false, "reason": "invalid_vendor", "rolled_back": false}
	var offer: Dictionary = get_exclusive_access_offer(target_id)
	if offer.is_empty():
		return {"ok": false, "reason": "unknown_exclusive_target", "rolled_back": false}
	if vendor_id != StringName(offer.get("vendor_id", &"")):
		return {"ok": false, "reason": "invalid_vendor", "rolled_back": false}
	var req_av_id: StringName = StringName(offer.get("voucher_id", offer.get("required_access_voucher_id", &"")))
	if access_voucher_id != req_av_id:
		return {"ok": false, "reason": "voucher_target_mismatch", "rolled_back": false}

	var current_day: int = get_current_day_index()
	var active_matches: Array[Dictionary] = get_active_access_vouchers(target_id, current_day)
	var chosen_voucher_id: String = ""
	for cand: Dictionary in active_matches:
		if StringName(cand.get("access_voucher_id", "")) == access_voucher_id:
			chosen_voucher_id = String(cand.get("voucher_id", ""))
			break
	if chosen_voucher_id.is_empty():
		return {"ok": false, "reason": "missing_or_expired_access_voucher", "rolled_back": false}

	var item_var: Variant = offer.get("item", null)
	var item: ItemData = item_var as ItemData if item_var is ItemData else resolve_item(StringName(offer.get("item_id", &"")))
	if item == null or item.id.is_empty():
		return {"ok": false, "reason": "invalid_exclusive_item", "rolled_back": false}

	var price: int = maxi(0, int(offer.get("price", LENCANA_KELABU_REDEEM_PRICE)))
	if not can_afford(price):
		pickup_feedback.emit("Uang tidak cukup (%d %s)!" % [price, CURRENCY_SYMBOL], true)
		return {"ok": false, "reason": "insufficient_funds", "price": price, "rolled_back": false}
	if not can_add_item(item, 1):
		pickup_feedback.emit("Backpack Full!", true)
		return {"ok": false, "reason": "backpack_full", "price": price, "rolled_back": false}

	var snap_money: int = _money
	var snap_hotbar: Array[Dictionary] = _clone_slot_array(_hotbar_slots)
	var snap_backpack: Array[Dictionary] = _clone_slot_array(_inventory_slots)
	var snap_access: Array[Dictionary] = _service_access_vouchers.duplicate(true)

	var v_idx: int = -1
	for i: int in range(_service_access_vouchers.size()):
		if String(_service_access_vouchers[i].get("voucher_id", "")) == chosen_voucher_id:
			v_idx = i
			break
	if v_idx < 0:
		return {"ok": false, "reason": "missing_or_expired_access_voucher", "rolled_back": false}

	_money -= price
	var v_rec: Dictionary = (_service_access_vouchers[v_idx] as Dictionary).duplicate(true)
	v_rec["uses_remaining"] = 0
	v_rec["redeemed_day_index"] = current_day
	_service_access_vouchers[v_idx] = v_rec

	var hotbar_touched: bool = false
	var backpack_touched: bool = false
	var rem: int = _merge_and_fill_slots(_hotbar_slots, item, 1)
	if rem < 1:
		hotbar_touched = true
	else:
		rem = _merge_and_fill_slots(_inventory_slots, item, rem)
		if rem < 1:
			backpack_touched = true

	if rem > 0 or simulate_failure_after_spend:
		_money = snap_money
		_hotbar_slots = snap_hotbar
		_inventory_slots = snap_backpack
		_service_access_vouchers = snap_access
		return {
			"ok": false,
			"reason": "simulated_execution_failure" if simulate_failure_after_spend else "backpack_full",
			"rolled_back": true,
			"price": price,
		}

	prune_expired_access_vouchers(current_day, false)
	if price > 0:
		money_changed.emit(_money)
	item_added.emit(item, 1)
	if hotbar_touched:
		_emit_container_changed(ContainerType.HOTBAR)
	if backpack_touched:
		_emit_container_changed(ContainerType.BACKPACK)
	service_access_vouchers_changed.emit()
	var item_label: String = item.display_name if not item.display_name.is_empty() else String(item.id)
	pickup_feedback.emit("Menukar voucher: %s (-%d %s)" % [item_label, price, CURRENCY_SYMBOL], false)
	return {
		"ok": true,
		"reason": "ok",
		"rolled_back": false,
		"item_id": String(item.id),
		"price": price,
		"voucher_id": chosen_voucher_id,
	}


## Transactional 9-point reward executor: pre-validates money, item rewards, vouchers, and bundle fit;
## captures snapshot and rolls back cleanly without emitting signals if any component fails during execution.
func execute_service_reward_bundle(
	money_total: int,
	item_bundle: Array,
	vouchers: Array,
	current_day: int,
	source_request_id: String = "",
	simulate_failure_after_items: bool = false,
	access_vouchers: Array = []
) -> Dictionary:
	# 1-2. Money bounds validation
	if money_total < 0 or (_money + money_total) > MAX_SAFE_WALLET:
		return {"ok": false, "reason": "wallet_limit_or_invalid_amount", "rolled_back": false}

	# 3. Pre-validate all item/food reward definitions (no feedback signals yet)
	var resolved_items: Array[Dictionary] = []
	for entry: Variant in item_bundle:
		if not (entry is Dictionary):
			return {"ok": false, "reason": "invalid_item_entry", "rolled_back": false}
		var d: Dictionary = entry as Dictionary
		var qty: int = int(d.get("quantity", 0))
		var item: ItemData = resolve_item(d.get("item", d.get("item_id", &"")))
		if item == null or item.id.is_empty() or qty <= 0:
			return {"ok": false, "reason": "invalid_item_reward", "rolled_back": false}
		resolved_items.append({"item": item, "quantity": qty})

	# 4. Pre-validate all discount vouchers strictly before emitting capacity feedback
	var validated_vouchers: Array[Dictionary] = []
	for v_raw: Variant in vouchers:
		if not (v_raw is Dictionary):
			return {"ok": false, "reason": "invalid_voucher", "rolled_back": false}
		var v: Dictionary = v_raw as Dictionary
		var s_id: StringName = StringName(v.get("shop_id", &""))
		var pct: float = float(v.get("discount_percent", 0.0))
		var uses: int = int(v.get("uses", 0))
		var unlimited_uses: bool = bool(v.get("unlimited_uses", false))
		var v_days: int = int(v.get("valid_days", 0))
		var target_cat: int = int(v.get("target_category", -1))
		var disc_val: Dictionary = ServiceRewardDef.validate_discount_params(s_id, pct, uses, v_days, unlimited_uses, target_cat)
		if not bool(disc_val.get("valid", false)):
			return {"ok": false, "reason": "invalid_voucher", "rolled_back": false}
		validated_vouchers.append({
			"shop_id": String(s_id),
			"discount_percent": clampf(pct, 0.0, 1.0),
			"uses": uses,
			"unlimited_uses": unlimited_uses,
			"valid_days": v_days,
			"target_category": target_cat,
		})

	# 4b. Pre-validate all Exclusive Access Vouchers before any mutation
	var validated_access_vouchers: Array[Dictionary] = []
	for av_raw: Variant in access_vouchers:
		if not (av_raw is Dictionary):
			return {"ok": false, "reason": "invalid_access_voucher", "rolled_back": false}
		var av: Dictionary = av_raw as Dictionary
		var av_id: StringName = StringName(av.get("access_voucher_id", &""))
		var av_target: StringName = StringName(av.get("target_id", &""))
		var av_days: int = int(av.get("valid_days", 7))
		var av_val: Dictionary = ServiceRewardDef.validate_access_voucher_params(av_id, av_target, av_days)
		if not bool(av_val.get("valid", false)):
			return {"ok": false, "reason": "invalid_access_voucher", "rolled_back": false}
		validated_access_vouchers.append({
			"access_voucher_id": String(av_id),
			"target_id": String(av_target),
			"valid_days": av_days,
		})

	# 5. Pre-validate combined multi-item inventory capacity only after all definitions are valid
	if not resolved_items.is_empty() and not can_add_item_bundle(resolved_items):
		pickup_feedback.emit("Backpack Full!", true)
		return {"ok": false, "reason": "backpack_full", "rolled_back": false}

	# 6. Snapshot pre-claim state cleanly before any mutation
	var snap_money: int = _money
	var snap_hotbar: Array[Dictionary] = _clone_slot_array(_hotbar_slots)
	var snap_backpack: Array[Dictionary] = _clone_slot_array(_inventory_slots)
	var snap_discounts: Array[Dictionary] = _service_shop_discounts.duplicate(true)
	var snap_voucher_seq: int = _next_service_voucher_seq
	var snap_access_vouchers: Array[Dictionary] = _service_access_vouchers.duplicate(true)
	var snap_access_seq: int = _next_access_voucher_seq

	# 7. Execute mutations silently; restore snapshot cleanly on any failure
	var hotbar_touched: bool = false
	var backpack_touched: bool = false
	var added_events: Array[Dictionary] = []

	for ri: Dictionary in resolved_items:
		var item_res: ItemData = ri["item"] as ItemData
		var qty: int = int(ri["quantity"])
		var rem: int = _merge_and_fill_slots(_hotbar_slots, item_res, qty)
		if rem < qty:
			hotbar_touched = true
		var bp_rem: int = rem
		if bp_rem > 0:
			bp_rem = _merge_and_fill_slots(_inventory_slots, item_res, bp_rem)
			if bp_rem < rem:
				backpack_touched = true
		if bp_rem > 0:
			_money = snap_money
			_hotbar_slots = snap_hotbar
			_inventory_slots = snap_backpack
			_service_shop_discounts = snap_discounts
			_next_service_voucher_seq = snap_voucher_seq
			_service_access_vouchers = snap_access_vouchers
			_next_access_voucher_seq = snap_access_seq
			return {"ok": false, "reason": "backpack_full", "rolled_back": true}
		added_events.append({"item": item_res, "quantity": qty})

	if simulate_failure_after_items:
		_money = snap_money
		_hotbar_slots = snap_hotbar
		_inventory_slots = snap_backpack
		_service_shop_discounts = snap_discounts
		_next_service_voucher_seq = snap_voucher_seq
		_service_access_vouchers = snap_access_vouchers
		_next_access_voucher_seq = snap_access_seq
		return {"ok": false, "reason": "simulated_execution_failure", "rolled_back": true}

	if money_total > 0:
		_money += money_total

	var pruned_count: int = prune_expired_shop_discounts(current_day, false)
	var created_vouchers: Array[Dictionary] = []
	for v: Dictionary in validated_vouchers:
		var unlimited_uses: bool = bool(v["unlimited_uses"])
		var uses_val: int = 0 if unlimited_uses else int(v["uses"])
		var v_days: int = int(v["valid_days"])
		var voucher: Dictionary = {
			"voucher_id": "vch_%d_%d" % [current_day, _next_service_voucher_seq],
			"shop_id": String(v["shop_id"]),
			"target_category": int(v["target_category"]),
			"discount_percent": float(v["discount_percent"]),
			"remaining_uses": uses_val,
			"unlimited_uses": unlimited_uses,
			"expires_day_index": (current_day + v_days) if v_days > 0 else -1,
			"created_seq": _next_service_voucher_seq,
			"source_request_id": source_request_id,
		}
		_next_service_voucher_seq += 1
		_service_shop_discounts.append(voucher)
		created_vouchers.append(voucher.duplicate(true))

	var pruned_access_count: int = prune_expired_access_vouchers(current_day, false)
	var created_access_vouchers: Array[Dictionary] = []
	for av: Dictionary in validated_access_vouchers:
		var av_days: int = int(av["valid_days"])
		var av_dict: Dictionary = {
			"voucher_id": "avch_%d_%d" % [current_day, _next_access_voucher_seq],
			"access_voucher_id": String(av["access_voucher_id"]),
			"target_id": String(av["target_id"]),
			"uses_remaining": 1,
			"expires_day_index": (current_day + av_days) if av_days > 0 else -1,
			"created_seq": _next_access_voucher_seq,
			"source_request_id": source_request_id,
		}
		_next_access_voucher_seq += 1
		_service_access_vouchers.append(av_dict)
		created_access_vouchers.append(av_dict.duplicate(true))

	# 8. Commit: emit signals only after the full bundle succeeded cleanly
	if money_total > 0:
		money_changed.emit(_money)
	for ae: Dictionary in added_events:
		item_added.emit(ae["item"] as ItemData, int(ae["quantity"]))
	if hotbar_touched:
		_emit_container_changed(ContainerType.HOTBAR)
	if backpack_touched:
		_emit_container_changed(ContainerType.BACKPACK)
	if not created_vouchers.is_empty() or pruned_count > 0:
		service_discounts_changed.emit()
	if not created_access_vouchers.is_empty() or pruned_access_count > 0:
		service_access_vouchers_changed.emit()

	return {
		"ok": true,
		"reason": "ok",
		"rolled_back": false,
		"money_granted": money_total,
		"items_granted": resolved_items.size(),
		"vouchers_granted": created_vouchers,
		"access_vouchers_granted": created_access_vouchers,
	}


func _init_inventory_slots() -> void:
	_inventory_slots.clear()
	for _i: int in range(INVENTORY_SIZE):
		_inventory_slots.append({})
	_hotbar_slots.clear()
	for _i: int in range(HOTBAR_SIZE):
		_hotbar_slots.append({})


func _get_container_slots_ref(container: ContainerType) -> Array[Dictionary]:
	if container == ContainerType.HOTBAR:
		return _hotbar_slots
	return _inventory_slots


func _emit_container_changed(container: ContainerType) -> void:
	if container == ContainerType.HOTBAR:
		hotbar_changed.emit()
	else:
		inventory_changed.emit()
	container_changed.emit(container)


func _emit_transfer_signals(from_container: ContainerType, to_container: ContainerType) -> void:
	_emit_container_changed(from_container)
	if to_container != from_container:
		_emit_container_changed(to_container)


func _get_available_space_in_slots(slots_ref: Array[Dictionary], item: ItemData, stop_at: int = -1) -> int:
	var max_stack: int = item.get_effective_max_stack()
	var capacity: int = 0
	for slot: Dictionary in slots_ref:
		if slot.is_empty():
			capacity += max_stack
		elif item.stackable and max_stack > 1:
			var slot_item: ItemData = slot.get("item", null) as ItemData
			if slot_item != null and slot_item.id == item.id:
				capacity += maxi(0, max_stack - int(slot.get("quantity", 0)))
		if stop_at > 0 and capacity >= stop_at:
			return capacity
	return capacity


func _merge_and_fill_slots(slots_ref: Array[Dictionary], item: ItemData, amount: int) -> int:
	var remaining: int = amount
	var max_stack: int = item.get_effective_max_stack()

	if item.stackable and max_stack > 1:
		for i: int in range(slots_ref.size()):
			var slot: Dictionary = slots_ref[i]
			if slot.is_empty():
				continue
			var slot_item: ItemData = slot.get("item", null) as ItemData
			if slot_item == null or slot_item.id != item.id:
				continue
			var current_qty: int = int(slot.get("quantity", 0))
			if current_qty >= max_stack:
				continue
			var add_now: int = mini(remaining, max_stack - current_qty)
			slot["quantity"] = current_qty + add_now
			slots_ref[i] = slot
			remaining -= add_now
			if remaining <= 0:
				return 0

	for i: int in range(slots_ref.size()):
		if not slots_ref[i].is_empty():
			continue
		var add_now: int = mini(remaining, max_stack)
		slots_ref[i] = {
			"item": item,
			"quantity": add_now,
		}
		remaining -= add_now
		if remaining <= 0:
			break

	return remaining


func _deduct_from_slots(slots_ref: Array[Dictionary], item: ItemData, amount: int) -> int:
	var remaining: int = amount
	for i: int in range(slots_ref.size()):
		var slot: Dictionary = slots_ref[i]
		if slot.is_empty():
			continue
		var slot_item: ItemData = slot.get("item", null) as ItemData
		if slot_item == null or slot_item.id != item.id:
			continue
		var current_qty: int = int(slot.get("quantity", 0))
		var take: int = mini(remaining, current_qty)
		var next_qty: int = current_qty - take
		if next_qty <= 0:
			slots_ref[i] = {}
		else:
			slot["quantity"] = next_qty
			slots_ref[i] = slot
		remaining -= take
		if remaining <= 0:
			break
	return amount - remaining


func _count_in_slots(slots_ref: Array[Dictionary], item: ItemData) -> int:
	var total: int = 0
	for slot: Dictionary in slots_ref:
		if slot.is_empty():
			continue
		var slot_item: ItemData = slot.get("item", null) as ItemData
		if slot_item != null and slot_item.id == item.id:
			total += int(slot.get("quantity", 0))
	return total


func _load_item_catalog() -> void:
	for res_path: String in ITEM_RESOURCE_PATHS:
		if not ResourceLoader.exists(res_path):
			continue
		var item_res: ItemData = load(res_path) as ItemData
		if item_res != null:
			register_item(item_res)


func _mount_hotbar_hud() -> void:
	if _hotbar_hud_layer != null and is_instance_valid(_hotbar_hud_layer):
		return
	if not ResourceLoader.exists(HOTBAR_HUD_PATH):
		return
	var packed: PackedScene = load(HOTBAR_HUD_PATH) as PackedScene
	if packed == null:
		return
	var layer_node: CanvasLayer = packed.instantiate() as CanvasLayer
	if layer_node == null:
		return
	_hotbar_hud_layer = layer_node
	add_child(_hotbar_hud_layer)


func _mount_inv_ui() -> void:
	if _inv_ui != null and is_instance_valid(_inv_ui):
		return
	if not ResourceLoader.exists(INV_UI_PATH):
		return
	var packed: PackedScene = load(INV_UI_PATH) as PackedScene
	if packed == null:
		return
	var ui: Control = packed.instantiate() as Control
	if ui == null:
		return
	_inv_hud_layer = CanvasLayer.new()
	_inv_hud_layer.name = "InventoryHud"
	_inv_hud_layer.layer = 3
	_inv_hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_inv_ui = ui
	_inv_hud_layer.add_child(_inv_ui)
	add_child(_inv_hud_layer)


func _mount_shop_ui() -> void:
	if _shop_ui != null and is_instance_valid(_shop_ui):
		return
	if not ResourceLoader.exists(WARUNG_SHOP_UI_PATH):
		return
	var packed: PackedScene = load(WARUNG_SHOP_UI_PATH) as PackedScene
	if packed == null:
		return
	var ui: Control = packed.instantiate() as Control
	if ui == null:
		return
	_shop_hud_layer = CanvasLayer.new()
	_shop_hud_layer.name = "WarungShopHud"
	_shop_hud_layer.layer = 3
	_shop_hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_shop_ui = ui
	_shop_hud_layer.add_child(_shop_ui)
	add_child(_shop_hud_layer)


func _mount_clinic_ui() -> void:
	if _clinic_ui != null and is_instance_valid(_clinic_ui):
		return
	if not ResourceLoader.exists(CLINIC_UI_PATH):
		return
	var packed: PackedScene = load(CLINIC_UI_PATH) as PackedScene
	if packed == null:
		return
	var ui: Control = packed.instantiate() as Control
	if ui == null:
		return
	_clinic_hud_layer = CanvasLayer.new()
	_clinic_hud_layer.name = "ClinicDoctorHud"
	_clinic_hud_layer.layer = 3
	_clinic_hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_clinic_ui = ui
	_clinic_hud_layer.add_child(_clinic_ui)
	add_child(_clinic_hud_layer)


func _mount_job_ui() -> void:
	if _job_ui != null and is_instance_valid(_job_ui):
		return
	if not ResourceLoader.exists(JOB_UI_PATH):
		return
	var packed: PackedScene = load(JOB_UI_PATH) as PackedScene
	if packed == null:
		return
	var ui: Control = packed.instantiate() as Control
	if ui == null:
		return
	_job_hud_layer = CanvasLayer.new()
	_job_hud_layer.name = "JobApplicationHud"
	_job_hud_layer.layer = 3
	_job_hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_job_ui = ui
	_job_hud_layer.add_child(_job_ui)
	add_child(_job_hud_layer)


func _mount_wardrobe_ui() -> void:
	if _wardrobe_ui != null and is_instance_valid(_wardrobe_ui):
		return
	if not ResourceLoader.exists(WARDROBE_UI_PATH):
		return
	var packed: PackedScene = load(WARDROBE_UI_PATH) as PackedScene
	if packed == null:
		return
	var ui: Control = packed.instantiate() as Control
	if ui == null:
		return
	_wardrobe_hud_layer = CanvasLayer.new()
	_wardrobe_hud_layer.name = "WardrobeHud"
	_wardrobe_hud_layer.layer = 3
	_wardrobe_hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_wardrobe_ui = ui
	_wardrobe_hud_layer.add_child(_wardrobe_ui)
	add_child(_wardrobe_hud_layer)


func _mount_phone_hud() -> void:
	if _phone_hud_layer != null and is_instance_valid(_phone_hud_layer):
		return
	if not ResourceLoader.exists(PHONE_HUD_PATH):
		return
	var packed: PackedScene = load(PHONE_HUD_PATH) as PackedScene
	if packed == null:
		return
	var layer_node: CanvasLayer = packed.instantiate() as CanvasLayer
	if layer_node == null:
		return
	_phone_hud_layer = layer_node
	add_child(_phone_hud_layer)


func _mount_phone_app_ui() -> void:
	if _phone_app_ui != null and is_instance_valid(_phone_app_ui):
		return
	if not ResourceLoader.exists(PHONE_APP_UI_PATH):
		return
	var packed: PackedScene = load(PHONE_APP_UI_PATH) as PackedScene
	if packed == null:
		return
	var ui: Control = packed.instantiate() as Control
	if ui == null:
		return
	_phone_app_hud_layer = CanvasLayer.new()
	_phone_app_hud_layer.name = "PhoneAppHud"
	_phone_app_hud_layer.layer = 3
	_phone_app_hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_phone_app_ui = ui
	_phone_app_hud_layer.add_child(_phone_app_ui)
	add_child(_phone_app_hud_layer)


func _mount_phone_counter_ui() -> void:
	if _phone_counter_ui != null and is_instance_valid(_phone_counter_ui):
		return
	if not ResourceLoader.exists(PHONE_COUNTER_UI_PATH):
		return
	var packed: PackedScene = load(PHONE_COUNTER_UI_PATH) as PackedScene
	if packed == null:
		return
	var ui: Control = packed.instantiate() as Control
	if ui == null:
		return
	_phone_counter_hud_layer = CanvasLayer.new()
	_phone_counter_hud_layer.name = "PhoneCounterHud"
	_phone_counter_hud_layer.layer = 3
	_phone_counter_hud_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	_phone_counter_ui = ui
	_phone_counter_hud_layer.add_child(_phone_counter_ui)
	add_child(_phone_counter_hud_layer)


# ==============================================================================
# GOAL 20C — Friendship Progression, Daily Gifting, Flower Lock & Knowledge API
# ==============================================================================

func reset_relationships() -> void:
	_relationships.clear()
	_wild_pickup_collected_days.clear()


func is_wild_pickup_collected_today(pickup_id: StringName) -> bool:
	if pickup_id.is_empty():
		return false
	return int(_wild_pickup_collected_days.get(pickup_id, -999)) == GameClock.get_calendar_day_index()


func mark_wild_pickup_collected_today(pickup_id: StringName) -> void:
	if pickup_id.is_empty():
		return
	_wild_pickup_collected_days[pickup_id] = GameClock.get_calendar_day_index()


func _get_npc_profile(npc_id: StringName) -> NpcProfile:
	if npc_id.is_empty():
		return null
	if NpcManager != null and NpcManager.has_method("get_npc_state"):
		var st: Dictionary = NpcManager.get_npc_state(npc_id)
		var prof: NpcProfile = st.get("profile", null) as NpcProfile
		if prof != null:
			return prof
	if NpcManager != null and NpcManager.has_method("get_registered_profiles"):
		for prof: NpcProfile in NpcManager.get_registered_profiles():
			if prof != null and prof.npc_id == npc_id:
				return prof
	return null


func _is_npc_romance_capable(npc_id: StringName) -> bool:
	var prof: NpcProfile = _get_npc_profile(npc_id)
	return prof != null and prof.romance_capable


func _ensure_relationship_record(npc_id: StringName) -> Dictionary:
	if not _relationships.has(npc_id):
		_relationships[npc_id] = {
			"npc_id": npc_id,
			"tier": RelationshipTier.STRANGER,
			"points": 0,
			"last_talked_day_index": -1,
			"last_gifted_day_index": -1,
			"flower_rejected_bestfriend_locked": false,
			"achieved_milestones": {
				RelationshipTier.STRANGER: true,
			},
			"discovered_gifts": {},
		}
	return _relationships[npc_id] as Dictionary


func get_relationship(npc_id: StringName) -> Dictionary:
	if npc_id.is_empty():
		return {}
	var rec: Dictionary = _ensure_relationship_record(npc_id)
	var copy: Dictionary = rec.duplicate(true)
	var tier: RelationshipTier = int(copy.get("tier", RelationshipTier.STRANGER)) as RelationshipTier
	copy["tier_name"] = get_tier_display_name(tier)
	copy["tier_threshold"] = get_tier_threshold(tier)
	copy["is_max"] = is_tier_max(tier)
	copy["thread_key"] = get_thread_sprite_key(tier)
	copy["romance_capable"] = _is_npc_romance_capable(npc_id)
	return copy


func set_relationship_state(npc_id: StringName, tier: RelationshipTier, points: int, clear_flower_lock: bool = false) -> Dictionary:
	if npc_id.is_empty():
		return {}
	var rec: Dictionary = _ensure_relationship_record(npc_id)
	rec["tier"] = tier
	if is_tier_max(tier):
		rec["points"] = 0
		rec["flower_rejected_bestfriend_locked"] = false
	else:
		var cap: int = maxi(1, get_tier_threshold(tier))
		rec["points"] = clampi(points, 0, cap - 1)
		if clear_flower_lock or tier >= RelationshipTier.BESTFRIEND_MAX:
			rec["flower_rejected_bestfriend_locked"] = false
	var milestones: Dictionary = rec.get("achieved_milestones", {}) as Dictionary
	milestones[tier] = true
	rec["achieved_milestones"] = milestones
	_relationships[npc_id] = rec
	var out: Dictionary = get_relationship(npc_id)
	relationship_changed.emit(npc_id, out)
	return out


func is_tier_max(tier: RelationshipTier) -> bool:
	return tier in RELATIONSHIP_MAX_TIERS


func get_tier_threshold(tier: RelationshipTier) -> int:
	return int(RELATIONSHIP_TIER_THRESHOLDS.get(tier, 0))


func get_tier_display_name(tier: RelationshipTier) -> String:
	match tier:
		RelationshipTier.STRANGER:
			return "Stranger"
		RelationshipTier.ACQUAINTANCE:
			return "Acquaintance"
		RelationshipTier.CLOSE:
			return "Close"
		RelationshipTier.FRIEND:
			return "Friend"
		RelationshipTier.BESTFRIEND:
			return "Bestfriend"
		RelationshipTier.BESTFRIEND_MAX:
			return "BESTFRIEND_MAX"
		RelationshipTier.DATING:
			return "Dating"
		RelationshipTier.LOVERS:
			return "Lovers"
		RelationshipTier.LOVERS_MAX:
			return "LOVERS_MAX"
		RelationshipTier.MARRIED:
			return "Married"
		RelationshipTier.SOULMATE:
			return "Soulmate"
		RelationshipTier.SOULMATE_MAX:
			return "SOULMATE_MAX"
		_:
			return "Stranger"


func get_thread_sprite_key(tier: RelationshipTier) -> String:
	match tier:
		RelationshipTier.STRANGER:
			return "stranger"
		RelationshipTier.ACQUAINTANCE:
			return "acquaintance"
		RelationshipTier.CLOSE:
			return "close"
		RelationshipTier.FRIEND:
			return "friend"
		RelationshipTier.BESTFRIEND:
			return "bestfriend"
		RelationshipTier.BESTFRIEND_MAX:
			return "bestfriend_max"
		RelationshipTier.DATING:
			return "dating"
		RelationshipTier.LOVERS:
			return "lovers"
		RelationshipTier.LOVERS_MAX:
			return "lovers_max"
		RelationshipTier.MARRIED:
			return "married"
		RelationshipTier.SOULMATE:
			return "soulmate"
		RelationshipTier.SOULMATE_MAX:
			return "soulmate_max"
		_:
			return "stranger"


func _record_milestone_unlocked(rec: Dictionary, tier: RelationshipTier) -> bool:
	var milestones: Dictionary = rec.get("achieved_milestones", {}) as Dictionary
	if bool(milestones.get(tier, false)):
		return false
	milestones[tier] = true
	rec["achieved_milestones"] = milestones
	return true


func has_achieved_milestone(npc_id: StringName, tier: RelationshipTier) -> bool:
	if npc_id.is_empty():
		return false
	var rec: Dictionary = _ensure_relationship_record(npc_id)
	var milestones: Dictionary = rec.get("achieved_milestones", {}) as Dictionary
	return bool(milestones.get(tier, false))


func _mutate_relationship_points(npc_id: StringName, delta: int) -> Dictionary:
	var rec: Dictionary = _ensure_relationship_record(npc_id)
	var cur_tier: RelationshipTier = int(rec.get("tier", RelationshipTier.STRANGER)) as RelationshipTier
	var cur_points: int = int(rec.get("points", 0))
	var old_tier: RelationshipTier = cur_tier
	var newly_unlocked_milestones: Array[RelationshipTier] = []

	if is_tier_max(cur_tier):
		return {
			"old_tier": old_tier,
			"new_tier": cur_tier,
			"points": 0,
			"changed": false,
			"is_max_locked": true,
			"new_milestones": newly_unlocked_milestones,
		}

	var working_points: int = cur_points + delta

	if delta > 0:
		while not is_tier_max(cur_tier):
			var threshold: int = get_tier_threshold(cur_tier)
			if threshold <= 0 or working_points < threshold:
				break
			var next_tier: RelationshipTier = int(RELATIONSHIP_NEXT_TIER.get(cur_tier, cur_tier)) as RelationshipTier
			working_points -= threshold
			cur_tier = next_tier
			if _record_milestone_unlocked(rec, cur_tier):
				newly_unlocked_milestones.append(cur_tier)
			if is_tier_max(cur_tier):
				working_points = 0
				rec["flower_rejected_bestfriend_locked"] = false
				break
	elif delta < 0:
		while working_points < 0:
			if cur_tier in RELATIONSHIP_PROTECTED_FLOORS or not RELATIONSHIP_PREV_TIER.has(cur_tier):
				working_points = 0
				break
			var prev_tier: RelationshipTier = int(RELATIONSHIP_PREV_TIER[cur_tier]) as RelationshipTier
			var prev_threshold: int = get_tier_threshold(prev_tier)
			cur_tier = prev_tier
			working_points = prev_threshold + working_points - FRIENDSHIP_DEMOTION_PENALTY

	rec["tier"] = cur_tier
	rec["points"] = maxi(0, working_points) if not is_tier_max(cur_tier) else 0
	if cur_tier >= RelationshipTier.BESTFRIEND_MAX:
		rec["flower_rejected_bestfriend_locked"] = false
	_relationships[npc_id] = rec

	var rel_copy: Dictionary = get_relationship(npc_id)
	relationship_changed.emit(npc_id, rel_copy)
	return {
		"old_tier": old_tier,
		"new_tier": cur_tier,
		"points": int(rec["points"]),
		"changed": (cur_tier != old_tier or int(rec["points"]) != cur_points),
		"is_max_locked": false,
		"new_milestones": newly_unlocked_milestones,
	}


func apply_friendship_delta(npc_id: StringName, delta: int) -> Dictionary:
	if npc_id.is_empty():
		return {"changed": false}
	return _mutate_relationship_points(npc_id, delta)


func propose_marriage(npc_id: StringName) -> Dictionary:
	if npc_id.is_empty() or not _is_npc_romance_capable(npc_id):
		return {"ok": false, "reason": "not_romanceable"}
	var rec: Dictionary = _ensure_relationship_record(npc_id)
	var cur_tier: RelationshipTier = int(rec.get("tier", RelationshipTier.STRANGER)) as RelationshipTier
	if cur_tier != RelationshipTier.LOVERS_MAX:
		return {"ok": false, "reason": "requires_lovers_max", "tier": cur_tier}
	rec["tier"] = RelationshipTier.MARRIED
	rec["points"] = 0
	_record_milestone_unlocked(rec, RelationshipTier.MARRIED)
	_relationships[npc_id] = rec
	var out: Dictionary = get_relationship(npc_id)
	relationship_changed.emit(npc_id, out)
	return {"ok": true, "reason": "ok", "relationship": out}


func record_npc_conversation(npc_id: StringName) -> Dictionary:
	if npc_id.is_empty():
		return {"ok": false, "awarded": 0}
	var rec: Dictionary = _ensure_relationship_record(npc_id)
	var day_idx: int = GameClock.get_calendar_day_index()
	if int(rec.get("last_talked_day_index", -1)) == day_idx:
		return {"ok": true, "awarded": 0, "already_talked_today": true, "relationship": get_relationship(npc_id)}
	rec["last_talked_day_index"] = day_idx
	_relationships[npc_id] = rec
	var mut: Dictionary = _mutate_relationship_points(npc_id, 1)
	var awarded: int = 0 if bool(mut.get("is_max_locked", false)) else 1
	return {
		"ok": true,
		"awarded": awarded,
		"already_talked_today": false,
		"relationship": get_relationship(npc_id),
	}


func has_gifted_npc_today(npc_id: StringName) -> bool:
	if npc_id.is_empty():
		return false
	var rec: Dictionary = _ensure_relationship_record(npc_id)
	return int(rec.get("last_gifted_day_index", -1)) == GameClock.get_calendar_day_index()


func get_discovered_gift_reactions(npc_id: StringName) -> Dictionary:
	if npc_id.is_empty():
		return {}
	var rec: Dictionary = _ensure_relationship_record(npc_id)
	return (rec.get("discovered_gifts", {}) as Dictionary).duplicate(true)


func get_ordinary_gift_catalog_items() -> Array[ItemData]:
	var out: Array[ItemData] = []
	for item_id: StringName in ORDINARY_STARTER_GIFT_IDS:
		var item: ItemData = resolve_item(item_id)
		if item != null:
			out.append(item)
	return out


func format_reaction_label(reaction_key: StringName) -> String:
	match reaction_key:
		&"favorite":
			return "FAVORITE (+10)"
		&"like":
			return "LIKE (+5)"
		&"neutral":
			return "NEUTRAL (+2)"
		&"dislike":
			return "DISLIKE (-5)"
		&"hate":
			return "HATE (-10)"
		_:
			return "???"


func validate_and_deliver_hotbar_gift(target_node: Node, slot_index: int) -> Dictionary:
	var slot_data: Dictionary = get_hotbar_slot(slot_index)
	if slot_data.is_empty():
		return {"ok": false, "reason": "empty_slot", "consumed": false, "monologue": ""}
	var item: ItemData = slot_data.get("item", null) as ItemData
	var qty: int = int(slot_data.get("quantity", 0))
	if item == null or qty <= 0:
		return {"ok": false, "reason": "invalid_item", "consumed": false, "monologue": ""}

	if target_node != null and target_node.is_in_group(&"ambient_npcs"):
		return {
			"ok": false,
			"reason": "ambient_npc",
			"consumed": false,
			"monologue": "Aku nggak kenal dia siapa.",
		}

	if target_node == null or not target_node.is_in_group(&"living_npcs"):
		return {"ok": false, "reason": "invalid_target", "consumed": false, "monologue": ""}

	var prof: NpcProfile = target_node.get("profile") as NpcProfile
	if prof == null or prof.npc_id.is_empty():
		return {"ok": false, "reason": "missing_profile", "consumed": false, "monologue": ""}
	var npc_id: StringName = prof.npc_id

	if item.is_story_or_quest_protected:
		return {
			"ok": false,
			"reason": "quest_protected",
			"consumed": false,
			"monologue": "Item misi atau item story tidak dapat diberikan kepada sembarang orang.",
		}

	var rec: Dictionary = _ensure_relationship_record(npc_id)
	var day_idx: int = GameClock.get_calendar_day_index()
	if int(rec.get("last_gifted_day_index", -1)) == day_idx:
		return {
			"ok": false,
			"reason": "already_gifted_today",
			"consumed": false,
			"monologue": "Aku sudah memberikan dia hadiah hari ini.",
		}

	if item.is_dating_unlock_flower:
		return _deliver_dating_flower_from_hotbar(npc_id, prof, rec, slot_index, day_idx)

	var rem_res: Dictionary = remove_item_from_slot(ContainerType.HOTBAR, slot_index, 1)
	if not bool(rem_res.get("ok", false)):
		return {"ok": false, "reason": "remove_failed", "consumed": false, "monologue": ""}

	rec["last_gifted_day_index"] = day_idx
	var reaction_key: StringName = prof.get_gift_reaction_key(item.id)
	var delta: int = int(GIFT_REACTION_DELTAS.get(reaction_key, 2))
	var discovered: Dictionary = rec.get("discovered_gifts", {}) as Dictionary
	discovered[item.id] = reaction_key
	rec["discovered_gifts"] = discovered
	_relationships[npc_id] = rec

	var mut: Dictionary = _mutate_relationship_points(npc_id, delta)
	var result: Dictionary = {
		"ok": true,
		"reason": "ok",
		"is_flower": false,
		"npc_id": npc_id,
		"item_id": item.id,
		"item_name": item.display_name,
		"reaction_key": reaction_key,
		"reaction_label": format_reaction_label(reaction_key),
		"delta": delta,
		"consumed": true,
		"npc_response": _build_ordinary_gift_response(prof, item, reaction_key),
		"relationship": get_relationship(npc_id),
		"new_milestones": mut.get("new_milestones", []),
	}
	gift_delivered.emit(npc_id, result)
	return result


func _deliver_dating_flower_from_hotbar(
	npc_id: StringName,
	prof: NpcProfile,
	rec: Dictionary,
	slot_index: int,
	day_idx: int
) -> Dictionary:
	var cur_tier: RelationshipTier = int(rec.get("tier", RelationshipTier.STRANGER)) as RelationshipTier

	# Case 5: Lock active at BESTFRIEND (pre-MAX) -> reject without consuming item or allowance!
	if prof.romance_capable and cur_tier == RelationshipTier.BESTFRIEND and bool(rec.get("flower_rejected_bestfriend_locked", false)):
		return {
			"ok": false,
			"reason": "flower_locked",
			"is_flower": true,
			"consumed": false,
			"monologue": "Aku belum boleh memberikannya sekarang.",
		}

	var rem_res: Dictionary = remove_item_from_slot(ContainerType.HOTBAR, slot_index, 1)
	if not bool(rem_res.get("ok", false)):
		return {"ok": false, "reason": "remove_failed", "consumed": false, "monologue": ""}

	rec["last_gifted_day_index"] = day_idx
	_relationships[npc_id] = rec

	# Case 4: Non-romanceable NPC (Bu Sari / Raka)
	if not prof.romance_capable:
		var msg: String = prof.flower_rejection_lines[0] if not prof.flower_rejection_lines.is_empty() else "Maaf, saya tidak bisa menerima bunga ini dengan cara itu."
		var res_non := {
			"ok": true,
			"reason": "flower_rejected_non_romance",
			"is_flower": true,
			"flower_outcome": "non_romanceable",
			"npc_id": npc_id,
			"delta": 0,
			"consumed": true,
			"npc_response": msg,
			"relationship": get_relationship(npc_id),
		}
		gift_delivered.emit(npc_id, res_non)
		return res_non

	# Case 3: BESTFRIEND_MAX -> Explicit transition to DATING (0)
	if cur_tier == RelationshipTier.BESTFRIEND_MAX:
		rec["tier"] = RelationshipTier.DATING
		rec["points"] = 0
		rec["flower_rejected_bestfriend_locked"] = false
		_record_milestone_unlocked(rec, RelationshipTier.DATING)
		_relationships[npc_id] = rec
		var rel_dating: Dictionary = get_relationship(npc_id)
		relationship_changed.emit(npc_id, rel_dating)
		var res_accept := {
			"ok": true,
			"reason": "ok",
			"is_flower": true,
			"flower_outcome": "accepted_dating",
			"npc_id": npc_id,
			"delta": 0,
			"consumed": true,
			"npc_response": "Terima kasih... Kalau kamu memang serius, mulai hari ini kita jalanin bersama ya.",
			"relationship": rel_dating,
		}
		gift_delivered.emit(npc_id, res_accept)
		return res_accept

	# Case 2: BESTFRIEND below BESTFRIEND_MAX -> 0 delta + activate persistent rejection lock
	if cur_tier == RelationshipTier.BESTFRIEND:
		rec["flower_rejected_bestfriend_locked"] = true
		_relationships[npc_id] = rec
		var rel_bf: Dictionary = get_relationship(npc_id)
		relationship_changed.emit(npc_id, rel_bf)
		var res_lock := {
			"ok": true,
			"reason": "flower_rejected_bestfriend_lock",
			"is_flower": true,
			"flower_outcome": "rejected_bestfriend_lock",
			"npc_id": npc_id,
			"delta": 0,
			"consumed": true,
			"npc_response": "Maaf... saya menghargaimu, tapi rasanya waktunya belum tepat untuk ini.",
			"relationship": rel_bf,
		}
		gift_delivered.emit(npc_id, res_lock)
		return res_lock

	# Case 1: Below BESTFRIEND (STRANGER, ACQUAINTANCE, CLOSE, FRIEND) -> -15 Friendship
	if cur_tier < RelationshipTier.BESTFRIEND:
		_mutate_relationship_points(npc_id, FLOWER_PENALTY_BELOW_BESTFRIEND)
		var res_pen := {
			"ok": true,
			"reason": "flower_rejected_penalty",
			"is_flower": true,
			"flower_outcome": "rejected_penalty",
			"npc_id": npc_id,
			"delta": FLOWER_PENALTY_BELOW_BESTFRIEND,
			"consumed": true,
			"npc_response": "Maaf... kita baru saling kenal. Memberikan ini terlalu mendadak buat saya.",
			"relationship": get_relationship(npc_id),
		}
		gift_delivered.emit(npc_id, res_pen)
		return res_pen

	# Already Dating / Lovers / Married / Soulmate: gentle warm appreciation, 0 change
	var res_already := {
		"ok": true,
		"reason": "flower_already_together",
		"is_flower": true,
		"flower_outcome": "already_together",
		"npc_id": npc_id,
		"delta": 0,
		"consumed": true,
		"npc_response": "Bunganya cantik sekali. Terima kasih selalu ingat padaku.",
		"relationship": get_relationship(npc_id),
	}
	gift_delivered.emit(npc_id, res_already)
	return res_already


func _build_ordinary_gift_response(prof: NpcProfile, item: ItemData, reaction_key: StringName) -> String:
	var item_label: String = item.display_name if not item.display_name.is_empty() else String(item.id)
	if prof.npc_id == &"syera":
		match reaction_key:
			&"favorite":
				return "%s?! Wah, ini kesukaan saya sekali... Terima kasih banyak ya." % item_label
			&"like":
				return "Terima kasih, %s ini manis dan enak sekali buat teman santai." % item_label
			&"dislike":
				return "Oh... %s ya. Terima kasih niatnya, meski saya kurang cocok dengan ini." % item_label
			&"hate":
				return "Maaf, saya benar-benar tidak biasa makan %s..." % item_label
			_:
				return "Terima kasih ya sudah repot-repot membawakan %s." % item_label
	match reaction_key:
		&"favorite":
			return "Wah, %s! Ini favoritku, terima kasih banyak!" % item_label
		&"like":
			return "Makasih ya! Saya suka sekali sama %s." % item_label
		&"dislike":
			return "Hmm, %s ya... makasih deh, walau sebenarnya saya kurang suka." % item_label
		&"hate":
			return "Aduh, sejujurnya saya kurang cocok sama %s..." % item_label
		_:
			return "Terima kasih ya atas %s-nya." % item_label


# ---------------------------------------------------------------------------
# Jasa Warga Service App Foundation (Milestone A — Core Data & Discovery)
# ---------------------------------------------------------------------------

const DEFAULT_SERVICE_PHONE_TIER_PATHS: Array[String] = [
	"res://resources/service_app/phone_tiers/starter_used.tres",
	"res://resources/service_app/phone_tiers/tier1_secondhand.tres",
	"res://resources/service_app/phone_tiers/tier2_smartphone.tres",
]
const DEFAULT_SERVICE_REGION_PATHS: Array[String] = [
	"res://resources/service_app/regions/starter_street.tres",
	"res://resources/service_app/regions/kos_courtyard.tres",
]
const DEFAULT_SERVICE_SPECIAL_OFFER_PATHS: Array[String] = [
	"res://resources/service_app/requests/req_special_bu_sari_jamuan.tres",
	"res://resources/service_app/requests/req_special_pak_danu_suku_cadang.tres",
	"res://resources/service_app/requests/req_special_raka_arsip_kafe.tres",
	"res://resources/service_app/requests/req_special_syera_kopi_malam.tres",
	"res://resources/service_app/requests/req_comm_syera_cokelat.tres",
	"res://resources/service_app/requests/req_comm_pak_danu_kopi.tres",
]


func _init_service_engine() -> void:
	if _service_engine == null:
		_service_engine = ServiceEngineDef.new()
		_service_engine.cooldown_policy = ServiceEngineDef.CooldownPolicy.HYBRID
		_service_engine.regional_spacing_cooldown_minutes = 30
		_service_engine.cross_scene_policy = ServiceEngineDef.CrossSceneDiscoveryPolicy.REQUIRE_SCHEDULED_IN_REGION_TODAY
		_service_engine.set_item_count_provider(Callable(self, "get_item_count"))
		_service_engine.set_item_consume_provider(Callable(self, "_consume_service_objective_item"))
		_service_engine.request_discovered.connect(func(res_rec: Dictionary) -> void:
			service_request_discovered.emit(res_rec)
		)
		_service_engine.discovery_evaluated.connect(func(res: Dictionary) -> void:
			service_discovery_evaluated.emit(res)
		)
		_service_engine.service_daily_reset.connect(func(day_idx: int) -> void:
			service_daily_reset.emit(day_idx)
		)
		_service_engine.service_state_changed.connect(func() -> void:
			service_state_changed.emit()
		)
		_service_engine.request_accepted.connect(func(rec: Dictionary) -> void:
			service_request_accepted.emit(rec)
		)
		_service_engine.request_rejected.connect(func(rec: Dictionary) -> void:
			service_request_rejected.emit(rec)
		)
		_service_engine.request_cancelled.connect(func(rec: Dictionary) -> void:
			service_request_cancelled.emit(rec)
		)
		_service_engine.request_expired.connect(func(rec: Dictionary) -> void:
			service_request_expired.emit(rec)
		)
		_service_engine.request_ready.connect(func(rec: Dictionary) -> void:
			service_request_ready.emit(rec)
		)
		_service_engine.request_completed.connect(func(rec: Dictionary, claim_res: Dictionary) -> void:
			service_request_completed.emit(rec, claim_res)
		)
		register_default_service_catalog()
	if GameClock != null and GameClock.has_signal("date_changed"):
		if not GameClock.date_changed.is_connected(_on_service_date_changed):
			GameClock.date_changed.connect(_on_service_date_changed)
	if get_tree() != null and get_tree().has_signal("scene_changed"):
		if not get_tree().scene_changed.is_connected(_on_service_scene_changed):
			get_tree().scene_changed.connect(_on_service_scene_changed)


func register_default_service_catalog() -> void:
	var eng: ServiceEngineDef = _service_engine
	if eng == null:
		return
	for tier_path: String in DEFAULT_SERVICE_PHONE_TIER_PATHS:
		if ResourceLoader.exists(tier_path):
			var tier_res: ServicePhoneTierDef = load(tier_path) as ServicePhoneTierDef
			if tier_res != null:
				eng.register_phone_tier(tier_res)
	for region_path: String in DEFAULT_SERVICE_REGION_PATHS:
		if ResourceLoader.exists(region_path):
			var reg_res: ServiceRegionDef = load(region_path) as ServiceRegionDef
			if reg_res != null:
				eng.register_region(reg_res)
	for offer_path: String in DEFAULT_SERVICE_SPECIAL_OFFER_PATHS:
		if ResourceLoader.exists(offer_path):
			var offer_res: ServiceRequestData = load(offer_path) as ServiceRequestData
			if offer_res != null:
				eng.register_special_request_offer(offer_res)
	register_default_exclusive_access_offers()


func get_service_engine() -> ServiceEngineDef:
	if _service_engine == null:
		_init_service_engine()
	return _service_engine


func register_service_region(region: ServiceRegionDef) -> bool:
	return get_service_engine().register_region(region)


func register_service_phone_tier(tier: ServicePhoneTierDef) -> bool:
	return get_service_engine().register_phone_tier(tier)


func set_service_phone_unlocked(unlocked: bool, tier_id: StringName = &"") -> bool:
	return get_service_engine().set_phone_unlocked(unlocked, tier_id)


func equip_service_phone_tier(tier_id: StringName) -> bool:
	return get_service_engine().equip_phone_tier(tier_id)


func has_service_phone() -> bool:
	return get_service_engine().has_phone()


func has_real_service_phone() -> bool:
	return get_service_engine().has_real_phone()


func is_phone_tier_owned(tier_id: StringName) -> bool:
	return get_service_engine().is_phone_tier_owned(tier_id)


func get_owned_phone_tier_ids() -> Array[StringName]:
	return get_service_engine().get_owned_phone_tier_ids()


func get_registered_phone_tiers() -> Array[ServicePhoneTierDef]:
	return get_service_engine().get_registered_phone_tiers()


func switch_owned_phone_tier(tier_id: StringName) -> Dictionary:
	return get_service_engine().switch_owned_phone_tier(tier_id)


func can_purchase_phone_tier(tier_id: StringName) -> Dictionary:
	return get_service_engine().can_purchase_phone_tier(tier_id, _money)


## Purchases a sequential phone tier using normal RCH only (never discount vouchers).
## Wallet balance is committed and signals emit strictly after ownership commit succeeds.
func purchase_phone_tier(tier_id: StringName, simulate_commit_failure_for_test: bool = false) -> Dictionary:
	var eng: ServiceEngineDef = get_service_engine()
	var check: Dictionary = eng.can_purchase_phone_tier(tier_id, _money)
	if not bool(check.get("ok", false)):
		return check

	var price: int = maxi(0, int(check.get("price", 0)))
	if _money < price:
		return {"ok": false, "reason": "insufficient_funds", "price": price}

	var prev_money: int = _money
	_money -= price
	if not eng.commit_phone_tier_purchase(tier_id, simulate_commit_failure_for_test):
		_money = prev_money
		return {
			"ok": false,
			"reason": "commit_failed",
			"rolled_back": true,
			"price": price,
		}

	if price > 0:
		money_changed.emit(_money)
	return {
		"ok": true,
		"reason": "ok",
		"tier_id": String(tier_id),
		"tier_level": int(check.get("tier_level", 0)),
		"price": price,
		"remaining_money": _money,
		"equipped_tier_id": String(tier_id),
	}


func is_debug_phone_preview_enabled() -> bool:
	if not OS.is_debug_build():
		return false
	return get_service_engine().is_debug_phone_preview_active()


func set_debug_phone_preview(enabled: bool) -> bool:
	if not OS.is_debug_build():
		return false
	var eng: ServiceEngineDef = get_service_engine()
	if enabled:
		_ensure_debug_starter_phone_tier(eng)
		var ok_enable: bool = eng.set_debug_phone_preview(true, &"starter_used")
		if _phone_hud_layer != null and is_instance_valid(_phone_hud_layer) and _phone_hud_layer.has_method("_sync_visibility"):
			_phone_hud_layer.call("_sync_visibility")
		return ok_enable

	if is_phone_open():
		close_phone_ui()
	var ok_disable: bool = eng.set_debug_phone_preview(false)
	if _phone_hud_layer != null and is_instance_valid(_phone_hud_layer) and _phone_hud_layer.has_method("_sync_visibility"):
		_phone_hud_layer.call("_sync_visibility")
	return ok_disable


func toggle_debug_phone_preview() -> bool:
	if not OS.is_debug_build():
		return false
	return set_debug_phone_preview(not is_debug_phone_preview_enabled())


func _ensure_debug_starter_phone_tier(eng: ServiceEngineDef) -> void:
	if eng.has_phone_tier(&"starter_used"):
		return
	var starter := ServicePhoneTierDef.new()
	starter.tier_id = &"starter_used"
	starter.tier_level = 0
	starter.display_name = "Ponsel Lama"
	eng.register_phone_tier(starter)


func evaluate_service_trigger(
	trigger_id: StringName,
	region_id: StringName,
	trigger_tags: Array[StringName] = [],
	local_chance_multiplier: float = 1.0,
	cooldown_override_minutes: int = -1,
	bypass_visit_session_for_test: bool = false
) -> Dictionary:
	return get_service_engine().evaluate_trigger(
		trigger_id,
		region_id,
		trigger_tags,
		local_chance_multiplier,
		cooldown_override_minutes,
		bypass_visit_session_for_test
	)


func notify_service_trigger_exited(trigger_id: StringName, region_id: StringName) -> void:
	get_service_engine().on_trigger_exited(trigger_id, region_id)


func get_service_discovered_requests() -> Array[Dictionary]:
	return get_service_engine().get_discovered_requests()


func get_service_requests_by_state(state_filter: String = "") -> Array[Dictionary]:
	return get_service_engine().get_requests_by_state(state_filter)


func get_service_request_record(instance_id: String) -> Dictionary:
	return get_service_engine().get_request_record(instance_id)


func accept_service_request(instance_id: String) -> Dictionary:
	return get_service_engine().accept_request(instance_id)


func reject_service_request(instance_id: String) -> Dictionary:
	return get_service_engine().reject_request(instance_id)


func cancel_service_request(instance_id: String) -> Dictionary:
	return get_service_engine().cancel_request(instance_id)


func evaluate_service_request_objective(instance_id: String, check_completion_location: bool = false) -> Dictionary:
	return get_service_engine().evaluate_objective(instance_id, check_completion_location)


func update_service_request_progress(instance_id: String, new_progress: int, auto_mark_ready: bool = true) -> Dictionary:
	var consume_cb: Callable = Callable(self, "_consume_service_objective_item")
	return get_service_engine().update_request_progress(instance_id, new_progress, auto_mark_ready, consume_cb)


func mark_service_request_ready(instance_id: String, check_completion_location: bool = true) -> Dictionary:
	var consume_cb: Callable = Callable(self, "_consume_service_objective_item")
	return get_service_engine().mark_request_ready_to_claim(instance_id, check_completion_location, consume_cb)


func get_oldest_ready_turn_in_for_npc(npc_id: StringName) -> Dictionary:
	return get_service_engine().get_ready_turn_in_candidate(npc_id)


func has_ready_service_turn_in_for_npc(npc_id: StringName) -> bool:
	return not get_oldest_ready_turn_in_for_npc(npc_id).is_empty()


func try_turn_in_service_request_with_npc(npc_id: StringName, required_item_id: StringName = &"") -> Dictionary:
	var consume_cb: Callable = Callable(self, "_consume_service_objective_item")
	var res: Dictionary = get_service_engine().turn_in_next_request_for_npc(npc_id, consume_cb, required_item_id)
	if not bool(res.get("ok", false)):
		return res
	var rec: Dictionary = res.get("record", {}) as Dictionary
	res["thank_you_line"] = _build_service_turn_in_thank_you(npc_id, rec)
	return res


func get_available_special_offer_for_npc(npc_id: StringName) -> Dictionary:
	return get_service_engine().get_available_special_offer_for_npc(npc_id)


func accept_special_offer_for_npc(npc_id: StringName, request_id: StringName, region_id_override: StringName = &"", from_active_dialogue: bool = false) -> Dictionary:
	return get_service_engine().accept_special_offer(npc_id, request_id, region_id_override, from_active_dialogue)


func decline_special_offer_for_npc(npc_id: StringName, request_id: StringName) -> Dictionary:
	return get_service_engine().decline_special_offer(npc_id, request_id)


func get_daily_special_requests_remaining() -> int:
	return get_service_engine().get_daily_special_requests_remaining()


func get_daily_special_commissions_remaining() -> int:
	return get_service_engine().get_daily_special_commissions_remaining()


func register_special_commission_offer(req: ServiceRequestData) -> bool:
	return get_service_engine().register_special_commission_offer(req)


## Evaluates whether dropping a Hotbar item onto an NPC matches an eligible active quest turn-in.
## Quest turn-ins never consult or consume the NPC's daily gift allowance.
func try_turn_in_service_item_via_hotbar(target_node: Node, slot_index: int) -> Dictionary:
	if target_node == null or not (target_node.is_in_group(&"living_npcs") or target_node.is_in_group(&"phone_counter_npcs") or target_node.is_in_group(&"special_offer_npcs")):
		return {"ok": false, "matched_quest": false, "reason": "invalid_target"}
	var slot_data: Dictionary = get_hotbar_slot(slot_index)
	if slot_data.is_empty():
		return {"ok": false, "matched_quest": false, "reason": "empty_slot"}
	var item: ItemData = slot_data.get("item", null) as ItemData
	var qty: int = int(slot_data.get("quantity", 0))
	if item == null or item.id.is_empty() or qty <= 0:
		return {"ok": false, "matched_quest": false, "reason": "invalid_item"}
	var target_npc_id: StringName = &""
	if target_node.has_method("get_npc_id"):
		target_npc_id = StringName(target_node.call("get_npc_id"))
	else:
		var prof: NpcProfile = target_node.get("profile") as NpcProfile
		if prof != null:
			target_npc_id = prof.npc_id
	if target_npc_id.is_empty():
		return {"ok": false, "matched_quest": false, "reason": "missing_profile"}

	var res: Dictionary = try_turn_in_service_request_with_npc(target_npc_id, item.id)
	if bool(res.get("ok", false)):
		res["matched_quest"] = true
		return res
	return {"ok": false, "matched_quest": false, "reason": String(res.get("reason", "no_ready_turn_in"))}


func _build_service_turn_in_thank_you(npc_id: StringName, rec: Dictionary) -> String:
	var title: String = String(rec.get("title", "bantuan ini")).strip_edges()
	match npc_id:
		&"bu_sari":
			return "Wah, terima kasih banyak soal \"%s\"! Upahnya sudah ibu siapkan, silakan klaim lewat Jasa Warga di ponselmu ya." % title
		&"raka":
			return "Mantap, \"%s\" beres! Makasih banyak ya, langsung klaim bayarannya di aplikasi Jasa Warga saja." % title
		&"syera":
			return "Terima kasih banyak sudah bantu \"%s\"... Jangan lupa klaim imbalannya di aplikasi Jasa Warga ya." % title
		&"pak_danu":
			return "Kerja bagus, nak! Urusan \"%s\" beres. Klaim saja imbalannya di Jasa Warga, dan kalau dapat voucher khusus, temui Bang Hendra." % title
		&"bang_hendra":
			return "Mantap, urusan \"%s\" beres! Tinggal klaim imbalannya lewat aplikasi Jasa Warga di ponselmu." % title
		_:
			return "Terima kasih atas bantuannya untuk \"%s\"! Silakan klaim imbalannya di aplikasi Jasa Warga." % title


func _consume_service_objective_item(item_id: StringName, qty: int) -> bool:
	return remove_item(item_id, qty)


func claim_service_request_rewards(instance_id: String, simulate_failure_for_test: bool = false) -> Dictionary:
	var exec_cb: Callable = Callable(self, "execute_service_reward_bundle")
	return get_service_engine().claim_request_rewards(instance_id, exec_cb, simulate_failure_for_test)


func expire_overdue_service_requests(day_index_override: int = -1) -> Array[Dictionary]:
	return get_service_engine().expire_overdue_requests(day_index_override)


func get_service_region_daily_count(region_id: StringName) -> int:
	return get_service_engine().get_region_daily_count(region_id)


func find_service_region_by_scene_path(scene_path: String) -> ServiceRegionDef:
	return get_service_engine().get_region_by_scene_path(scene_path)


func get_service_state_snapshot() -> Dictionary:
	var snap: Dictionary = get_service_engine().get_state_snapshot()
	snap["active_shop_discounts"] = _service_shop_discounts.duplicate(true)
	snap["active_access_vouchers"] = _service_access_vouchers.duplicate(true)
	return snap


func reset_service_app_state(clear_registrations: bool = false) -> void:
	_service_shop_discounts.clear()
	_next_service_voucher_seq = 1
	_service_access_vouchers.clear()
	_next_access_voucher_seq = 1
	get_service_engine().reset_state(clear_registrations)


func _on_service_date_changed(_day: int, _month: int, _year: int) -> void:
	prune_expired_shop_discounts(get_current_day_index(), true)
	prune_expired_access_vouchers(get_current_day_index(), true)
	if _service_engine != null:
		_service_engine.sync_daily_reset()


func _on_service_scene_changed() -> void:
	if _service_engine != null:
		_service_engine.on_scene_changed()
