class_name DayPhaseLighting
extends CanvasModulate
## Applies subtle Padalarang/Cimahi five-phase atmosphere tinting to outdoor scenes.

const PHASE_COLORS: Dictionary = {
	GameClock.DayPhase.PAGI: Color(1.0, 0.97, 0.92, 1.0),
	GameClock.DayPhase.SIANG: Color(1.0, 1.0, 1.0, 1.0),
	GameClock.DayPhase.SORE: Color(0.95, 0.80, 0.68, 1.0),
	GameClock.DayPhase.MALAM: Color(0.62, 0.68, 0.86, 1.0),
	GameClock.DayPhase.TENGAH_MALAM: Color(0.46, 0.52, 0.72, 1.0),
}

const TRANSITION_DURATION: float = 0.8

var _active_tween: Tween = null


func _ready() -> void:
	color = _color_for_phase(GameClock.get_day_phase())
	GameClock.day_phase_changed.connect(_on_day_phase_changed)


func _on_day_phase_changed(new_phase: GameClock.DayPhase) -> void:
	var target: Color = _color_for_phase(new_phase)
	if _active_tween != null and _active_tween.is_running():
		_active_tween.kill()
	_active_tween = create_tween()
	_active_tween.tween_property(self, "color", target, TRANSITION_DURATION)


func _color_for_phase(phase: GameClock.DayPhase) -> Color:
	return PHASE_COLORS.get(phase, Color.WHITE) as Color
