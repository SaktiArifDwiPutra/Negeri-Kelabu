extends Control
## Centered Workplace Application & Shift Trigger Modal inside GameState's JobApplicationHud (GOAL 14).

const NORMAL_TEXT_COLOR: Color = Color(0.12, 0.14, 0.16, 1.0)
const SUBTLE_TEXT_COLOR: Color = Color(0.28, 0.30, 0.34, 1.0)
const READY_TEXT_COLOR: Color = Color(0.14, 0.42, 0.22, 1.0)
const WARNING_TEXT_COLOR: Color = Color(0.76, 0.12, 0.12, 1.0)

var is_open: bool = false
var _owns_tree_pause: bool = false
var _current_job: JobData = null

@onready var _job_root: Control = $JobRoot
@onready var _title_label: Label = $JobRoot/Panel/HeaderRow/TitleLabel
@onready var _close_button: Button = $JobRoot/Panel/HeaderRow/CloseButton
@onready var _job_name_label: Label = $JobRoot/Panel/BodyVBox/InfoCard/InfoVBox/JobNameLabel
@onready var _shift_hours_label: Label = $JobRoot/Panel/BodyVBox/InfoCard/InfoVBox/ShiftHoursLabel
@onready var _pay_stamina_label: Label = $JobRoot/Panel/BodyVBox/InfoCard/InfoVBox/PayStaminaLabel
@onready var _employment_label: Label = $JobRoot/Panel/BodyVBox/InfoCard/InfoVBox/EmploymentLabel
@onready var _action_button: Button = $JobRoot/Panel/BodyVBox/ActionRow/ActionButton
@onready var _cancel_button: Button = $JobRoot/Panel/BodyVBox/ActionRow/CancelButton
@onready var _status_label: Label = $JobRoot/Panel/StatusBar/StatusLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _close_button != null:
		_close_button.pressed.connect(close)
	if _cancel_button != null:
		_cancel_button.pressed.connect(close)
	if _action_button != null:
		_action_button.pressed.connect(_on_action_pressed)

	GameState.job_state_changed.connect(_on_job_state_changed)
	GameClock.time_changed.connect(_on_time_changed)

	is_open = false
	_owns_tree_pause = false
	if _job_root != null:
		_job_root.visible = false


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open_job(job: JobData) -> bool:
	if is_open or job == null:
		return false
	if SceneTransition.is_transitioning():
		return false
	if GameState.is_modal_open() or get_tree().paused:
		return false

	_owns_tree_pause = true
	get_tree().paused = true
	is_open = true
	_current_job = job
	_refresh_view()

	if _job_root != null:
		_job_root.visible = true
	return true


func close() -> void:
	if not is_open:
		if _job_root != null:
			_job_root.visible = false
		return

	is_open = false
	if _job_root != null:
		_job_root.visible = false
	if _owns_tree_pause:
		_owns_tree_pause = false
		get_tree().paused = false


func _on_action_pressed() -> void:
	if not is_open or _current_job == null:
		return

	if GameState.is_fired(_current_job.job_id):
		_refresh_view()
		return

	if not GameState.is_hired(_current_job.job_id):
		var apply_res: Dictionary = GameState.apply_for_job(_current_job)
		if bool(apply_res.get("ok", false)):
			_refresh_view()
			_set_status("Hired as %s!" % _current_job.display_name, false)
		else:
			_refresh_view()
		return

	var start_res: Dictionary = GameState.start_shift(_current_job, true)
	if not bool(start_res.get("ok", false)):
		_set_status(String(start_res.get("message", "Cannot start shift.")), true)
		_refresh_view()


func _on_job_state_changed(job_id: StringName) -> void:
	if is_open and _current_job != null and _current_job.job_id == job_id:
		_refresh_view()


func _on_time_changed(_hour: int, _minute: int) -> void:
	if is_open:
		_refresh_view()


func _refresh_view() -> void:
	if _current_job == null:
		return

	if _title_label != null:
		_title_label.text = _current_job.workplace_name if not _current_job.workplace_name.is_empty() else "Workplace"
	if _job_name_label != null:
		_job_name_label.text = "Role: %s" % _current_job.display_name
	if _shift_hours_label != null:
		_shift_hours_label.text = "Shift: %s | Check-in: %s" % [_current_job.get_shift_window_text(), _current_job.get_checkin_window_text()]
	if _pay_stamina_label != null:
		_pay_stamina_label.text = "Pay: %d %s | Cost: %d STM" % [_current_job.base_pay, GameState.CURRENCY_SYMBOL, roundi(_current_job.stamina_cost)]

	var warnings: int = GameState.get_job_warnings(_current_job.job_id)
	var fired: bool = GameState.is_fired(_current_job.job_id)
	var hired: bool = GameState.is_hired(_current_job.job_id)

	if _employment_label != null:
		if fired:
			_employment_label.text = "Status: FIRED (Warnings: %d/%d)" % [warnings, _current_job.max_warnings]
			_employment_label.add_theme_color_override("font_color", WARNING_TEXT_COLOR)
		elif hired:
			_employment_label.text = "Status: Hired | Warnings: %d/%d" % [warnings, _current_job.max_warnings]
			_employment_label.add_theme_color_override("font_color", READY_TEXT_COLOR if warnings == 0 else WARNING_TEXT_COLOR)
		else:
			_employment_label.text = "Status: Open for Application"
			_employment_label.add_theme_color_override("font_color", SUBTLE_TEXT_COLOR)

	if _action_button != null:
		if fired:
			_action_button.text = "Fired"
			_action_button.disabled = true
			_set_status("You were fired from this job.", true)
		elif not hired:
			_action_button.text = "Apply"
			_action_button.disabled = false
			_set_status("Apply to start working here.", false)
		else:
			_action_button.text = "Start Shift"
			var check_res: Dictionary = GameState.can_start_shift(_current_job, true)
			var can_start: bool = bool(check_res.get("ok", false))
			_action_button.disabled = not can_start
			_set_status(String(check_res.get("message", "")), not can_start)


func _set_status(message: String, is_warning: bool) -> void:
	if _status_label != null:
		_status_label.text = message
		_status_label.add_theme_color_override("font_color", WARNING_TEXT_COLOR if is_warning else NORMAL_TEXT_COLOR)

