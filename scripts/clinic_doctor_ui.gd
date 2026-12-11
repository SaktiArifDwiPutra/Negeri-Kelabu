extends Control
## Centered Clinic Doctor Healing & Medical Debt UI running inside GameState's ClinicDoctorHud CanvasLayer (GOAL 13).

const DEFAULT_STATUS_TEXT: String = "Select Treat or settle medical bills."
const NORMAL_TEXT_COLOR: Color = Color(0.12, 0.14, 0.16, 1.0)
const SUBTLE_TEXT_COLOR: Color = Color(0.28, 0.30, 0.34, 1.0)
const CLEAR_TEXT_COLOR: Color = Color(0.14, 0.42, 0.22, 1.0)
const WARNING_TEXT_COLOR: Color = Color(0.76, 0.12, 0.12, 1.0)

var is_open: bool = false
var _owns_tree_pause: bool = false

@onready var _clinic_root: Control = $ClinicRoot
@onready var _balance_label: Label = $ClinicRoot/Panel/HeaderRow/BalanceLabel
@onready var _close_button: Button = $ClinicRoot/Panel/HeaderRow/CloseButton
@onready var _health_label: Label = $ClinicRoot/Panel/BodyVBox/HealCard/HealRow/HealInfoVBox/HealthLabel
@onready var _heal_cost_label: Label = $ClinicRoot/Panel/BodyVBox/HealCard/HealRow/HealInfoVBox/HealCostLabel
@onready var _treat_button: Button = $ClinicRoot/Panel/BodyVBox/HealCard/HealRow/TreatButton
@onready var _debt_amount_label: Label = $ClinicRoot/Panel/BodyVBox/DebtCard/DebtVBox/DebtTopRow/DebtAmountLabel
@onready var _pay_debt_button: Button = $ClinicRoot/Panel/BodyVBox/DebtCard/DebtVBox/DebtTopRow/PayDebtButton
@onready var _debt_status_label: Label = $ClinicRoot/Panel/BodyVBox/DebtCard/DebtVBox/DebtStatusLabel
@onready var _status_label: Label = $ClinicRoot/Panel/StatusBar/StatusLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _close_button != null:
		_close_button.pressed.connect(close)
	if _treat_button != null:
		_treat_button.pressed.connect(_on_treat_pressed)
	if _pay_debt_button != null:
		_pay_debt_button.pressed.connect(_on_pay_debt_pressed)

	GameState.health_changed.connect(_on_state_refreshed_health)
	GameState.money_changed.connect(_on_state_refreshed_int)
	GameState.debt_changed.connect(_on_state_refreshed_int)
	GameClock.date_changed.connect(_on_date_changed)

	is_open = false
	_owns_tree_pause = false
	if _clinic_root != null:
		_clinic_root.visible = false
	_set_status(DEFAULT_STATUS_TEXT, false)


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func open_clinic() -> bool:
	if is_open:
		return false
	if SceneTransition.is_transitioning():
		return false
	if GameState.is_modal_open() or get_tree().paused:
		return false

	_owns_tree_pause = true
	get_tree().paused = true
	is_open = true
	_refresh_view()
	_set_status(DEFAULT_STATUS_TEXT, false)

	if _clinic_root != null:
		_clinic_root.visible = true
	return true


func close() -> void:
	if not is_open:
		if _clinic_root != null:
			_clinic_root.visible = false
		return

	is_open = false
	if _clinic_root != null:
		_clinic_root.visible = false
	if _owns_tree_pause:
		_owns_tree_pause = false
		get_tree().paused = false


func _on_treat_pressed() -> void:
	if not is_open:
		return
	var result: Dictionary = GameState.heal_at_clinic()
	var reason: String = String(result.get("reason", ""))
	if bool(result.get("healed", false)):
		_set_status("Treated! Full HP restored (-%d %s)." % [int(result.get("cost", 0)), GameState.CURRENCY_SYMBOL], false)
	elif reason == "already_full":
		_set_status("Your health is already full.", false)
	elif reason == "insufficient_funds":
		_set_status("Not enough %s for treatment!" % GameState.CURRENCY_SYMBOL, true)
	else:
		_set_status("Treatment unavailable.", true)
	_refresh_view()


func _on_pay_debt_pressed() -> void:
	if not is_open:
		return
	var debt_amount: int = GameState.get_debt_by_source(GameState.MEDICAL_DEBT_SOURCE)
	var wallet: int = GameState.get_money()
	var max_affordable: int = mini(debt_amount, wallet)
	if debt_amount <= 0:
		_set_status("No medical debt remaining.", false)
		_refresh_view()
		return
	if max_affordable <= 0:
		_set_status("Not enough %s to pay debt!" % GameState.CURRENCY_SYMBOL, true)
		_refresh_view()
		return

	var result: Dictionary = GameState.pay_debt_by_source(GameState.MEDICAL_DEBT_SOURCE, max_affordable)
	if bool(result.get("ok", false)):
		var paid: int = int(result.get("paid", 0))
		var remaining: int = int(result.get("remaining", 0))
		if remaining <= 0:
			_set_status("Paid %d %s. Medical debt cleared!" % [paid, GameState.CURRENCY_SYMBOL], false)
		else:
			_set_status("Paid %d %s. Remaining debt: %d %s." % [paid, GameState.CURRENCY_SYMBOL, remaining, GameState.CURRENCY_SYMBOL], false)
	else:
		_set_status("Payment failed (%s)." % String(result.get("reason", "error")), true)
	_refresh_view()


func _on_state_refreshed_health(_current: float, _maximum: float) -> void:
	if is_open:
		_refresh_view()


func _on_state_refreshed_int(_value: int) -> void:
	if is_open:
		_refresh_view()


func _on_date_changed(_day: int, _month: int, _year: int) -> void:
	if is_open:
		_refresh_view()


func _refresh_view() -> void:
	var wallet: int = GameState.get_money()
	if _balance_label != null:
		_balance_label.text = GameState.get_formatted_money()

	var current_hp: int = roundi(GameState.get_health())
	var max_hp: int = roundi(GameState.max_health)
	var heal_cost: int = GameState.calculate_clinic_heal_cost()
	if _health_label != null:
		_health_label.text = "HP: %d / %d" % [current_hp, max_hp]

	if _heal_cost_label != null:
		if heal_cost <= 0:
			_heal_cost_label.text = "Treatment: Not needed (Full)"
			_heal_cost_label.add_theme_color_override("font_color", CLEAR_TEXT_COLOR)
		else:
			_heal_cost_label.text = "Treatment Cost: %d %s" % [heal_cost, GameState.CURRENCY_SYMBOL]
			_heal_cost_label.add_theme_color_override(
				"font_color",
				NORMAL_TEXT_COLOR if wallet >= heal_cost else WARNING_TEXT_COLOR
			)

	if _treat_button != null:
		_treat_button.disabled = (heal_cost <= 0) or (not GameState.can_afford(heal_cost))
		_treat_button.text = "Treat" if heal_cost <= 0 else "Treat (%d)" % heal_cost

	var debt_record: Dictionary = GameState.get_debt_record_by_source(GameState.MEDICAL_DEBT_SOURCE)
	var debt_amount: int = int(debt_record.get("amount", 0))
	if _debt_amount_label != null:
		_debt_amount_label.text = "Medical Debt: %d %s" % [debt_amount, GameState.CURRENCY_SYMBOL]
		_debt_amount_label.add_theme_color_override(
			"font_color",
			WARNING_TEXT_COLOR if debt_amount > 0 else CLEAR_TEXT_COLOR
		)

	if _debt_status_label != null:
		if debt_amount <= 0:
			_debt_status_label.text = "Status: Clear (No unpaid medical bills)"
			_debt_status_label.add_theme_color_override("font_color", CLEAR_TEXT_COLOR)
		else:
			var is_overdue: bool = bool(debt_record.get("is_overdue", false))
			var overdue_days: int = int(debt_record.get("overdue_days", 0))
			var due_day_index: int = int(debt_record.get("due_day_index", 0))
			var due_str: String = GameClock.format_calendar_day_index(due_day_index)
			if is_overdue:
				_debt_status_label.text = "OVERDUE by %d day(s)! (Due %s)" % [overdue_days, due_str]
				_debt_status_label.add_theme_color_override("font_color", WARNING_TEXT_COLOR)
			else:
				var days_left: int = maxi(0, due_day_index - GameState.get_current_day_index())
				_debt_status_label.text = "Due: %s (%d day(s) left)" % [due_str, days_left]
				_debt_status_label.add_theme_color_override("font_color", SUBTLE_TEXT_COLOR)

	var max_pay: int = mini(debt_amount, wallet)
	if _pay_debt_button != null:
		_pay_debt_button.disabled = max_pay <= 0
		if debt_amount <= 0:
			_pay_debt_button.text = "Paid"
		elif max_pay <= 0:
			_pay_debt_button.text = "Pay Debt"
		elif max_pay < debt_amount:
			_pay_debt_button.text = "Pay %d" % max_pay
		else:
			_pay_debt_button.text = "Pay All"


func _set_status(message: String, is_warning: bool) -> void:
	if _status_label != null:
		_status_label.text = message
		_status_label.add_theme_color_override("font_color", WARNING_TEXT_COLOR if is_warning else NORMAL_TEXT_COLOR)

