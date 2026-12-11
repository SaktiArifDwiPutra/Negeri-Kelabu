class_name ClockHud
extends CanvasLayer
## Minimal top-right pixel-art HUD displaying formatted calendar date, time, and Indonesian day phase.

@onready var _date_label: Label = $Panel/VBoxContainer/DateLabel
@onready var _time_label: Label = $Panel/VBoxContainer/TimeLabel
@onready var _phase_label: Label = $Panel/VBoxContainer/PhaseLabel
@onready var _wallet_label: Label = $WalletPanel/WalletLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameClock.time_changed.connect(_on_time_changed)
	GameClock.day_phase_changed.connect(_on_day_phase_changed)
	GameClock.date_changed.connect(_on_date_changed)
	GameState.money_changed.connect(_on_money_changed)
	_refresh_display()


func _on_time_changed(_hour: int, _minute: int) -> void:
	_refresh_display()


func _on_day_phase_changed(_new_phase: GameClock.DayPhase) -> void:
	_refresh_display()


func _on_date_changed(_day: int, _month: int, _year: int) -> void:
	_refresh_display()


func _on_money_changed(_new_amount: int) -> void:
	_refresh_display()


func _refresh_display() -> void:
	if _date_label != null:
		_date_label.text = GameClock.get_formatted_date()
	if _time_label != null:
		_time_label.text = GameClock.get_formatted_time()
	if _phase_label != null:
		_phase_label.text = GameClock.get_day_phase_name()
	if _wallet_label != null:
		_wallet_label.text = GameState.get_formatted_money()

