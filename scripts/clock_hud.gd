class_name ClockHud
extends CanvasLayer
## Minimal top-right pixel-art HUD displaying formatted time and Indonesian day phase.

@onready var _time_label: Label = $Panel/VBoxContainer/TimeLabel
@onready var _phase_label: Label = $Panel/VBoxContainer/PhaseLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameClock.time_changed.connect(_on_time_changed)
	GameClock.day_phase_changed.connect(_on_day_phase_changed)
	_refresh_display()


func _on_time_changed(_hour: int, _minute: int) -> void:
	_refresh_display()


func _on_day_phase_changed(_new_phase: GameClock.DayPhase) -> void:
	_refresh_display()


func _refresh_display() -> void:
	if _time_label != null:
		_time_label.text = GameClock.get_formatted_time()
	if _phase_label != null:
		_phase_label.text = GameClock.get_day_phase_name()

