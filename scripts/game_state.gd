extends Node
## Persistent player survival stats, independent survival timer, and modular sleep/faint recovery (GOAL 09).

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal hunger_changed(current: float, maximum: float)
signal stats_changed()
signal health_depleted()
signal inventory_changed()
signal item_added(item: ItemData, amount: int)
signal item_removed(item: ItemData, amount: int)
signal pickup_feedback(message: String, is_warning: bool)
signal money_changed(new_amount: int)

enum RecoveryReason {
	NORMAL_SLEEP,
	LATE_FAINT,
	HEALTH_FAINT,
}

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

const SURVIVAL_HUD_PATH: String = "res://scenes/survival_hud.tscn"
const INV_UI_PATH: String = "res://inventory/inv_ui.tscn"
const WARUNG_SHOP_UI_PATH: String = "res://scenes/warung_shop_ui.tscn"
const INVENTORY_SIZE: int = 12
const STARTING_MONEY: int = 150
const CURRENCY_NAME: String = "Receh"
const CURRENCY_SYMBOL: String = "RCH"
const ITEM_RESOURCE_PATHS: Array[String] = [
	"res://inventory/items/apple.tres",
	"res://inventory/items/wood.tres",
	"res://inventory/items/air_mineral.tres",
	"res://inventory/items/kopi_hitam.tres",
	"res://inventory/items/mie_instan.tres",
	"res://inventory/items/nasi_bungkus.tres",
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
var _money: int = STARTING_MONEY
var _health_recovery_pending: bool = false
var _suppress_depletion_signal: bool = false
var _inventory_slots: Array[Dictionary] = []
var _item_catalog: Dictionary = {}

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
		"target_scene": DEFAULT_RECOVERY_SCENE,
		"spawn_marker": DEFAULT_RECOVERY_MARKER,
		"facing": DEFAULT_RECOVERY_FACING,
		"wake_hour": GameClock.FAINT_WAKE_HOUR,
		"wake_minute": GameClock.FAINT_WAKE_MINUTE,
		"fade_out_duration": 0.45,
		"recovery_cost": 0,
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
	_mount_inv_ui()
	_mount_shop_ui()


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


func apply_sleep_recovery(reason: RecoveryReason, sleep_minutes: int) -> void:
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


func get_inventory_slots() -> Array[Dictionary]:
	var copy: Array[Dictionary] = []
	for slot: Dictionary in _inventory_slots:
		copy.append(slot.duplicate())
	return copy


func get_inventory_slot(index: int) -> Dictionary:
	if index < 0 or index >= _inventory_slots.size():
		return {}
	return _inventory_slots[index].duplicate()


func add_item(item_or_id: Variant, amount: int = 1) -> int:
	if amount <= 0:
		return 0
	var item: ItemData = resolve_item(item_or_id)
	if item == null or item.id.is_empty():
		push_warning("GameState: attempted to add invalid item '%s'." % [str(item_or_id)])
		return amount

	var remaining: int = amount
	var max_stack: int = item.get_effective_max_stack()

	if item.stackable and max_stack > 1:
		for i: int in range(_inventory_slots.size()):
			var slot: Dictionary = _inventory_slots[i]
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
			_inventory_slots[i] = slot
			remaining -= add_now
			if remaining <= 0:
				break

	if remaining > 0:
		for i: int in range(_inventory_slots.size()):
			if not _inventory_slots[i].is_empty():
				continue
			var add_now: int = mini(remaining, max_stack)
			_inventory_slots[i] = {
				"item": item,
				"quantity": add_now,
			}
			remaining -= add_now
			if remaining <= 0:
				break

	var added: int = amount - remaining
	if added > 0:
		item_added.emit(item, added)
		inventory_changed.emit()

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


func consume_food_at_slot(slot_index: int) -> Dictionary:
	if slot_index < 0 or slot_index >= _inventory_slots.size():
		return {"consumed": false, "reason": "invalid_slot"}
	var slot: Dictionary = _inventory_slots[slot_index]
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
		_inventory_slots[slot_index] = {}
	else:
		slot["quantity"] = qty - 1
		_inventory_slots[slot_index] = slot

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
	inventory_changed.emit()
	return {"consumed": true, "reason": "ok"}


func remove_item(item_or_id: Variant, amount: int = 1) -> bool:
	if amount <= 0:
		return true
	var item: ItemData = resolve_item(item_or_id)
	if item == null or item.id.is_empty():
		return false
	if get_item_count(item) < amount:
		return false

	var remaining: int = amount
	for i: int in range(_inventory_slots.size()):
		var slot: Dictionary = _inventory_slots[i]
		if slot.is_empty():
			continue
		var slot_item: ItemData = slot.get("item", null) as ItemData
		if slot_item == null or slot_item.id != item.id:
			continue
		var current_qty: int = int(slot.get("quantity", 0))
		var take: int = mini(remaining, current_qty)
		var next_qty: int = current_qty - take
		if next_qty <= 0:
			_inventory_slots[i] = {}
		else:
			slot["quantity"] = next_qty
			_inventory_slots[i] = slot
		remaining -= take
		if remaining <= 0:
			break

	item_removed.emit(item, amount)
	inventory_changed.emit()
	return true


func has_item(item_or_id: Variant, amount: int = 1) -> bool:
	if amount <= 0:
		return true
	return get_item_count(item_or_id) >= amount


func get_item_count(item_or_id: Variant) -> int:
	var item: ItemData = resolve_item(item_or_id)
	if item == null or item.id.is_empty():
		return 0
	var total: int = 0
	for slot: Dictionary in _inventory_slots:
		if slot.is_empty():
			continue
		var slot_item: ItemData = slot.get("item", null) as ItemData
		if slot_item != null and slot_item.id == item.id:
			total += int(slot.get("quantity", 0))
	return total


func clear_inventory() -> void:
	var had_items: bool = false
	for i: int in range(_inventory_slots.size()):
		if not _inventory_slots[i].is_empty():
			had_items = true
		_inventory_slots[i] = {}
	if had_items:
		inventory_changed.emit()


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


func can_add_item(item_or_id: Variant, amount: int = 1) -> bool:
	if amount <= 0:
		return true
	var item: ItemData = resolve_item(item_or_id)
	if item == null or item.id.is_empty():
		return false

	var max_stack: int = item.get_effective_max_stack()
	var capacity: int = 0
	for slot: Dictionary in _inventory_slots:
		if slot.is_empty():
			capacity += max_stack
		elif item.stackable and max_stack > 1:
			var slot_item: ItemData = slot.get("item", null) as ItemData
			if slot_item != null and slot_item.id == item.id:
				capacity += maxi(0, max_stack - int(slot.get("quantity", 0)))
		if capacity >= amount:
			return true
	return false


func purchase_item(item_or_id: Variant, quantity: int = 1) -> Dictionary:
	if quantity <= 0:
		return {"purchased": false, "reason": "invalid_quantity", "cost": 0}
	var item: ItemData = resolve_item(item_or_id)
	if item == null or item.id.is_empty():
		return {"purchased": false, "reason": "invalid_item", "cost": 0}
	if item.buy_price <= 0:
		return {"purchased": false, "reason": "not_for_sale", "cost": 0}

	var total_cost: int = item.buy_price * quantity
	if not can_afford(total_cost):
		pickup_feedback.emit("Not enough %s!" % CURRENCY_SYMBOL, true)
		return {"purchased": false, "reason": "insufficient_funds", "cost": total_cost}
	if not can_add_item(item, quantity):
		pickup_feedback.emit("Backpack Full!", true)
		return {"purchased": false, "reason": "backpack_full", "cost": total_cost}

	spend(total_cost)
	add_item(item, quantity)
	var item_label: String = item.display_name if not item.display_name.is_empty() else String(item.id)
	pickup_feedback.emit("Bought %d %s (-%d %s)" % [quantity, item_label, total_cost, CURRENCY_SYMBOL], false)
	return {"purchased": true, "reason": "ok", "cost": total_cost}


func is_inventory_open() -> bool:
	return _inv_ui != null and is_instance_valid(_inv_ui) and bool(_inv_ui.get("is_open"))


func close_inventory() -> void:
	if _inv_ui != null and is_instance_valid(_inv_ui) and _inv_ui.has_method("close"):
		_inv_ui.close()


func open_shop(stock_items: Array, shop_title: String = "Warung Kelabu") -> bool:
	if _shop_ui == null or not is_instance_valid(_shop_ui):
		return false
	if _shop_ui.has_method("open_shop"):
		return bool(_shop_ui.open_shop(stock_items, shop_title))
	return false


func is_shop_open() -> bool:
	return _shop_ui != null and is_instance_valid(_shop_ui) and bool(_shop_ui.get("is_open"))


func close_shop() -> void:
	if _shop_ui != null and is_instance_valid(_shop_ui) and _shop_ui.has_method("close"):
		_shop_ui.close()


func is_modal_open() -> bool:
	return is_inventory_open() or is_shop_open()


func close_all_modals() -> void:
	close_inventory()
	close_shop()


func _init_inventory_slots() -> void:
	_inventory_slots.clear()
	for _i: int in range(INVENTORY_SIZE):
		_inventory_slots.append({})


func _load_item_catalog() -> void:
	for res_path: String in ITEM_RESOURCE_PATHS:
		if not ResourceLoader.exists(res_path):
			continue
		var item_res: ItemData = load(res_path) as ItemData
		if item_res != null:
			register_item(item_res)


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
