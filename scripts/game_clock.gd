extends Node
## Persistent in-game clock, five-phase daily cycle, and indoor/outdoor time control (GOAL 07).
## Emits `day_wrapped` strictly at 00:00 (calendar boundary reserved for GOAL 08).

signal time_changed(hour: int, minute: int)
signal day_phase_changed(new_phase: DayPhase)
signal day_wrapped()
signal time_mode_changed(new_mode: TimeMode)

enum DayPhase {
	PAGI,
	SIANG,
	SORE,
	MALAM,
	TENGAH_MALAM,
}

enum TimeMode {
	OUTDOOR,
	INDOOR,
}

const START_HOUR: int = 6
const START_MINUTE: int = 0
const MINUTES_PER_STEP: int = 10
const SECONDS_PER_STEP: float = 7.0
const MINUTES_PER_DAY: int = 1440
const INDOOR_PAUSE_SOURCE: String = "indoor"

const PHASE_NAMES: Dictionary = {
	DayPhase.PAGI: "Pagi",
	DayPhase.SIANG: "Siang",
	DayPhase.SORE: "Sore",
	DayPhase.MALAM: "Malam",
	DayPhase.TENGAH_MALAM: "Tengah Malam",
}

const CLOCK_HUD_SCENE: PackedScene = preload("res://scenes/clock_hud.tscn")

var _total_minutes: int = START_HOUR * 60 + START_MINUTE
var _current_phase: DayPhase = DayPhase.PAGI
var _time_mode: TimeMode = TimeMode.OUTDOOR
var _accumulator: float = 0.0
var _pause_sources: Dictionary = {}
var _hud: CanvasLayer = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_current_phase = compute_phase(get_hour())
	_mount_hud()
	get_tree().scene_changed.connect(_on_scene_changed)
	_sync_current_scene_time_mode.call_deferred()


func _process(delta: float) -> void:
	if not _pause_sources.is_empty():
		return

	_accumulator += delta
	while _accumulator >= SECONDS_PER_STEP:
		_accumulator -= SECONDS_PER_STEP
		advance_minutes(MINUTES_PER_STEP)


func get_hour() -> int:
	return floori(float(_total_minutes) / 60.0) % 24


func get_minute() -> int:
	return _total_minutes % 60


func get_total_minutes() -> int:
	return _total_minutes


func get_formatted_time() -> String:
	return "%02d:%02d" % [get_hour(), get_minute()]


func get_day_phase() -> DayPhase:
	return _current_phase


func get_day_phase_name(phase: DayPhase = _current_phase) -> String:
	return String(PHASE_NAMES.get(phase, "Pagi"))


func get_time_mode() -> TimeMode:
	return _time_mode


func is_indoor() -> bool:
	return _time_mode == TimeMode.INDOOR


func set_time_mode(mode: TimeMode) -> void:
	var changed: bool = _time_mode != mode
	_time_mode = mode
	set_pause_source(INDOOR_PAUSE_SOURCE, mode == TimeMode.INDOOR)
	if changed:
		time_mode_changed.emit(_time_mode)


func apply_scene_time_mode(scene_root: Node) -> void:
	if scene_root == null:
		return
	var scene_mode: Variant = scene_root.get("time_mode")
	if scene_mode == null and scene_root.has_meta("time_mode"):
		scene_mode = scene_root.get_meta("time_mode")
	if scene_mode is int and (scene_mode == TimeMode.OUTDOOR or scene_mode == TimeMode.INDOOR):
		set_time_mode(scene_mode as TimeMode)
	else:
		set_time_mode(TimeMode.OUTDOOR)


func set_pause_source(source: String, paused: bool) -> void:
	if source.is_empty():
		return
	if paused:
		_pause_sources[source] = true
	else:
		_pause_sources.erase(source)


func is_clock_paused() -> bool:
	return get_tree().paused or not _pause_sources.is_empty()


func advance_minutes(delta_minutes: int) -> void:
	if delta_minutes <= 0:
		return

	var next_total: int = _total_minutes + delta_minutes
	var wraps: int = floori(float(next_total) / float(MINUTES_PER_DAY))
	_total_minutes = next_total % MINUTES_PER_DAY

	var new_phase: DayPhase = compute_phase(get_hour())
	var phase_changed: bool = new_phase != _current_phase
	_current_phase = new_phase

	for _i in range(wraps):
		day_wrapped.emit()

	time_changed.emit(get_hour(), get_minute())
	if phase_changed:
		day_phase_changed.emit(_current_phase)


func set_time(new_hour: int, new_minute: int) -> void:
	var clamped_hour: int = clampi(new_hour, 0, 23)
	var clamped_minute: int = clampi(new_minute, 0, 59)
	_accumulator = 0.0
	_total_minutes = clamped_hour * 60 + clamped_minute

	var new_phase: DayPhase = compute_phase(clamped_hour)
	var phase_changed: bool = new_phase != _current_phase
	_current_phase = new_phase

	time_changed.emit(get_hour(), get_minute())
	if phase_changed:
		day_phase_changed.emit(_current_phase)


static func compute_phase(hour: int) -> DayPhase:
	if hour >= 5 and hour < 11:
		return DayPhase.PAGI
	if hour >= 11 and hour < 15:
		return DayPhase.SIANG
	if hour >= 15 and hour < 19:
		return DayPhase.SORE
	if hour >= 19 and hour < 23:
		return DayPhase.MALAM
	return DayPhase.TENGAH_MALAM


func _on_scene_changed() -> void:
	_sync_current_scene_time_mode()


func _sync_current_scene_time_mode() -> void:
	var current: Node = get_tree().current_scene
	if current != null:
		apply_scene_time_mode(current)


func _mount_hud() -> void:
	if _hud != null and is_instance_valid(_hud):
		return
	_hud = CLOCK_HUD_SCENE.instantiate() as CanvasLayer
	if _hud != null:
		add_child(_hud)
