extends Control
## Minimal indoor shift stub scene verifying all five GOAL 14 shift outcomes before GOAL 15 Waiter minigame.

@export var time_mode: GameClock.TimeMode = GameClock.TimeMode.INDOOR

var _outcome_submitted: bool = false

@onready var _job_label: Label = $Panel/VBox/JobLabel
@onready var _full_pay_btn: Button = $Panel/VBox/FullPayButton
@onready var _reduced_pay_btn: Button = $Panel/VBox/ReducedPayButton
@onready var _no_pay_btn: Button = $Panel/VBox/NoPayButton
@onready var _warning_btn: Button = $Panel/VBox/WarningButton
@onready var _fired_btn: Button = $Panel/VBox/FiredButton


func _ready() -> void:
	GameClock.apply_scene_time_mode(self)

	var active_job: JobData = GameState.get_active_shift_job()
	if _job_label != null:
		if active_job != null:
			_job_label.text = "%s (%s)" % [active_job.display_name, active_job.get_shift_window_text()]
		else:
			_job_label.text = "Shift Stub (No Active Shift)"

	if _full_pay_btn != null:
		var full_pay: int = active_job.base_pay if active_job != null else 40
		_full_pay_btn.text = "Full Pay (%d %s)" % [full_pay, GameState.CURRENCY_SYMBOL]
		_full_pay_btn.pressed.connect(_submit_outcome.bind(GameState.ShiftOutcome.FULL_PAY))
	if _reduced_pay_btn != null:
		var reduced_pay: int = floori(float(active_job.base_pay) * 0.5) if active_job != null else 20
		_reduced_pay_btn.text = "Reduced Pay (%d %s)" % [reduced_pay, GameState.CURRENCY_SYMBOL]
		_reduced_pay_btn.pressed.connect(_submit_outcome.bind(GameState.ShiftOutcome.REDUCED_PAY))
	if _no_pay_btn != null:
		_no_pay_btn.pressed.connect(_submit_outcome.bind(GameState.ShiftOutcome.NO_PAY))
	if _warning_btn != null:
		_warning_btn.pressed.connect(_submit_outcome.bind(GameState.ShiftOutcome.WARNING))
	if _fired_btn != null:
		_fired_btn.pressed.connect(_submit_outcome.bind(GameState.ShiftOutcome.FIRED))


func _submit_outcome(outcome: GameState.ShiftOutcome) -> void:
	if _outcome_submitted:
		return
	_outcome_submitted = true
	for btn: Button in [_full_pay_btn, _reduced_pay_btn, _no_pay_btn, _warning_btn, _fired_btn]:
		if btn != null:
			btn.disabled = true
	GameState.complete_shift(outcome, true)

