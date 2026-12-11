extends Node
## Persistent player survival stats, independent survival timer, and modular sleep/faint recovery (GOAL 09).

signal health_changed(current: float, maximum: float)
signal stamina_changed(current: float, maximum: float)
signal hunger_changed(current: float, maximum: float)
signal stats_changed()
signal health_depleted()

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

var max_health: float = DEFAULT_MAX_STAT
var max_stamina: float = DEFAULT_MAX_STAT
var max_hunger: float = DEFAULT_MAX_STAT

var _health: float = DEFAULT_MAX_STAT
var _stamina: float = DEFAULT_MAX_STAT
var _hunger: float = DEFAULT_MAX_STAT

var _survival_accumulator: float = 0.0
var _pause_sources: Dictionary = {}
var _hud: CanvasLayer = null
var _health_recovery_pending: bool = false
var _suppress_depletion_signal: bool = false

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
	_mount_hud()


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
