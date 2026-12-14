extends Node
## Persistent in-game clock, five-phase daily cycle, calendar, and indoor/outdoor time control (GOAL 07 & GOAL 08).
## Emits `day_wrapped` strictly at 00:00 and `faint_triggered` at 23:00 outdoors when night cycle is locked.

signal time_changed(hour: int, minute: int)
signal day_phase_changed(new_phase: DayPhase)
signal day_wrapped()
signal date_changed(day: int, month: int, year: int)
signal time_mode_changed(new_mode: TimeMode)
signal faint_triggered()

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
const NORMAL_WAKE_HOUR: int = 6
const NORMAL_WAKE_MINUTE: int = 0
const FAINT_WAKE_HOUR: int = 7
const FAINT_WAKE_MINUTE: int = 0
const FAINT_DEADLINE_HOUR: int = 23
const MINUTES_PER_STEP: int = 10
const SECONDS_PER_STEP: float = 7.0
const MINUTES_PER_DAY: int = 1440
const DAYS_PER_MONTH: int = 30
const MONTHS_PER_YEAR: int = 12
const START_DAY: int = 1
const START_MONTH: int = 1
const START_YEAR: int = 1
const INDOOR_PAUSE_SOURCE: String = "indoor"

const MONTH_NAMES: Array[String] = [
	"Jan", "Feb", "Mar", "Apr", "Mei", "Jun",
	"Jul", "Agu", "Sep", "Okt", "Nov", "Des",
]

const PHASE_NAMES: Dictionary = {
	DayPhase.PAGI: "Pagi",
	DayPhase.SIANG: "Siang",
	DayPhase.SORE: "Sore",
	DayPhase.MALAM: "Malam",
	DayPhase.TENGAH_MALAM: "Tengah Malam",
}

const CLOCK_HUD_SCENE: PackedScene = preload("res://scenes/clock_hud.tscn")

var _total_minutes: int = START_HOUR * 60 + START_MINUTE
var _day: int = START_DAY
var _month: int = START_MONTH
var _year: int = START_YEAR
var _current_phase: DayPhase = DayPhase.PAGI
var _time_mode: TimeMode = TimeMode.OUTDOOR
var _accumulator: float = 0.0
var _pause_sources: Dictionary = {}
var _hud: CanvasLayer = null
var _midnight_wrapped_in_cycle: bool = false
var _faint_emitted_for_cycle: bool = false
var night_cycle_unlocked: bool = false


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


func get_accumulator() -> float:
	return _accumulator


func get_hud() -> CanvasLayer:
	return _hud


func get_formatted_time() -> String:
	return "%02d:%02d" % [get_hour(), get_minute()]


func get_day() -> int:
	return _day


func get_month() -> int:
	return _month


func get_year() -> int:
	return _year


func get_month_name(month: int = _month) -> String:
	var idx: int = clampi(month, 1, MONTHS_PER_YEAR) - 1
	return MONTH_NAMES[idx]


func get_formatted_date() -> String:
	return "%d %s, Thn %d" % [_day, get_month_name(_month), _year]


func get_calendar_day_index() -> int:
	return ((_year - 1) * MONTHS_PER_YEAR * DAYS_PER_MONTH) + ((_month - 1) * DAYS_PER_MONTH) + _day


func preview_next_morning_day_index() -> int:
	var day_index: int = get_calendar_day_index()
	if not _midnight_wrapped_in_cycle:
		day_index += 1
	return day_index


func format_calendar_day_index(day_index: int) -> String:
	var zero_based: int = maxi(0, day_index - 1)
	var year_num: int = floori(float(zero_based) / float(MONTHS_PER_YEAR * DAYS_PER_MONTH)) + 1
	var rem_year: int = zero_based % (MONTHS_PER_YEAR * DAYS_PER_MONTH)
	var month_num: int = floori(float(rem_year) / float(DAYS_PER_MONTH)) + 1
	var day_num: int = (rem_year % DAYS_PER_MONTH) + 1
	return "%d %s, Thn %d" % [day_num, get_month_name(month_num), year_num]


func set_date(new_day: int, new_month: int, new_year: int) -> void:
	_day = clampi(new_day, 1, DAYS_PER_MONTH)
	_month = clampi(new_month, 1, MONTHS_PER_YEAR)
	_year = maxi(1, new_year)
	_midnight_wrapped_in_cycle = false
	date_changed.emit(_day, _month, _year)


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

	var prev_hour: int = get_hour()
	var next_total: int = _total_minutes + delta_minutes
	var wraps: int = floori(float(next_total) / float(MINUTES_PER_DAY))
	_accumulator = 0.0
	_total_minutes = next_total % MINUTES_PER_DAY

	var current_hour: int = get_hour()
	var new_phase: DayPhase = compute_phase(current_hour)
	var phase_changed: bool = new_phase != _current_phase
	_current_phase = new_phase

	if wraps > 0:
		_advance_calendar_days(wraps)
		_faint_emitted_for_cycle = false
		if current_hour < 5:
			_midnight_wrapped_in_cycle = true
		else:
			_midnight_wrapped_in_cycle = false
	elif prev_hour < 5 and current_hour >= 5:
		_midnight_wrapped_in_cycle = false

	for _i in range(wraps):
		day_wrapped.emit()

	time_changed.emit(current_hour, get_minute())
	if phase_changed:
		day_phase_changed.emit(_current_phase)

	_evaluate_faint_deadline()


func advance_to_next_morning(wake_hour: int = NORMAL_WAKE_HOUR, wake_minute: int = NORMAL_WAKE_MINUTE) -> void:
	if not _midnight_wrapped_in_cycle:
		_advance_calendar_days(1)
	_midnight_wrapped_in_cycle = false
	_faint_emitted_for_cycle = false
	set_time(wake_hour, wake_minute)


func advance_to_time(target_hour: int, target_minute: int = 0, emit_faint: bool = false) -> void:
	var clamped_hour: int = clampi(target_hour, 0, 23)
	var clamped_minute: int = clampi(target_minute, 0, 59)
	var target_total: int = clamped_hour * 60 + clamped_minute
	var delta_minutes: int = (target_total - _total_minutes + MINUTES_PER_DAY) % MINUTES_PER_DAY
	if delta_minutes == 0:
		return

	var prev_hour: int = get_hour()
	var next_total: int = _total_minutes + delta_minutes
	var wraps: int = floori(float(next_total) / float(MINUTES_PER_DAY))
	_accumulator = 0.0
	_total_minutes = next_total % MINUTES_PER_DAY

	var current_hour: int = get_hour()
	var new_phase: DayPhase = compute_phase(current_hour)
	var phase_changed: bool = new_phase != _current_phase
	_current_phase = new_phase

	if wraps > 0:
		_advance_calendar_days(wraps)
		_faint_emitted_for_cycle = false
		_midnight_wrapped_in_cycle = current_hour < 5
	elif prev_hour < 5 and current_hour >= 5:
		_midnight_wrapped_in_cycle = false

	for _i: int in range(wraps):
		day_wrapped.emit()

	time_changed.emit(current_hour, get_minute())
	if phase_changed:
		day_phase_changed.emit(_current_phase)

	if emit_faint:
		_evaluate_faint_deadline()


func _advance_calendar_days(days_to_add: int) -> void:
	if days_to_add <= 0:
		return
	for _i in range(days_to_add):
		_day += 1
		if _day > DAYS_PER_MONTH:
			_day = 1
			_month += 1
			if _month > MONTHS_PER_YEAR:
				_month = 1
				_year += 1
	date_changed.emit(_day, _month, _year)


func _evaluate_faint_deadline() -> void:
	if night_cycle_unlocked:
		return
	if is_indoor():
		return
	if is_clock_paused():
		return
	if _faint_emitted_for_cycle:
		return
	if get_hour() < FAINT_DEADLINE_HOUR:
		return
	_faint_emitted_for_cycle = true
	faint_triggered.emit()


func set_time(new_hour: int, new_minute: int) -> void:
	var clamped_hour: int = clampi(new_hour, 0, 23)
	var clamped_minute: int = clampi(new_minute, 0, 59)
	_accumulator = 0.0
	_total_minutes = clamped_hour * 60 + clamped_minute
	if clamped_hour < FAINT_DEADLINE_HOUR:
		_faint_emitted_for_cycle = false
	if clamped_hour >= 5:
		_midnight_wrapped_in_cycle = false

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
