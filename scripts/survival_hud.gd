class_name SurvivalHud
extends CanvasLayer
## Persistent top-left pixel-art HUD displaying Health, Stamina, and Hunger bars with warning states.

const HP_COLOR_NORMAL: Color = Color(0.82, 0.22, 0.22, 1.0)
const STM_COLOR_NORMAL: Color = Color(0.24, 0.72, 0.34, 1.0)
const HNG_COLOR_NORMAL: Color = Color(0.88, 0.62, 0.16, 1.0)
const ZERO_BAR_COLOR: Color = Color(0.65, 0.12, 0.12, 1.0)
const NORMAL_LABEL_COLOR: Color = Color(0.12, 0.14, 0.16, 1.0)
const WARNING_LABEL_COLOR: Color = Color(0.75, 0.10, 0.10, 1.0)
const BAR_MAX_WIDTH: float = 48.0

@onready var _hp_label: Label = $Panel/Rows/HpRow/HpTag
@onready var _hp_fill: ColorRect = $Panel/Rows/HpRow/HpTrack/HpFill
@onready var _hp_value: Label = $Panel/Rows/HpRow/HpValue

@onready var _stm_label: Label = $Panel/Rows/StmRow/StmTag
@onready var _stm_fill: ColorRect = $Panel/Rows/StmRow/StmTrack/StmFill
@onready var _stm_value: Label = $Panel/Rows/StmRow/StmValue

@onready var _hng_label: Label = $Panel/Rows/HngRow/HngTag
@onready var _hng_fill: ColorRect = $Panel/Rows/HngRow/HngTrack/HngFill
@onready var _hng_value: Label = $Panel/Rows/HngRow/HngValue


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	GameState.health_changed.connect(_on_stat_changed)
	GameState.stamina_changed.connect(_on_stat_changed)
	GameState.hunger_changed.connect(_on_stat_changed)
	GameState.stats_changed.connect(_refresh_display)
	_refresh_display()


func _on_stat_changed(_current: float, _maximum: float) -> void:
	_refresh_display()


func _refresh_display() -> void:
	var hp: float = GameState.get_health()
	var stm: float = GameState.get_stamina()
	var hng: float = GameState.get_hunger()

	_update_row(_hp_label, _hp_fill, _hp_value, hp, GameState.max_health, HP_COLOR_NORMAL, hp <= 0.0)
	_update_row(_stm_label, _stm_fill, _stm_value, stm, GameState.max_stamina, STM_COLOR_NORMAL, stm <= 0.0)
	_update_row(_hng_label, _hng_fill, _hng_value, hng, GameState.max_hunger, HNG_COLOR_NORMAL, hng <= 0.0)


func _update_row(
	tag_label: Label,
	fill_rect: ColorRect,
	value_label: Label,
	current: float,
	maximum: float,
	normal_color: Color,
	is_zero_warning: bool
) -> void:
	var ratio: float = clampf(current / maxf(1.0, maximum), 0.0, 1.0)
	if fill_rect != null:
		fill_rect.size.x = roundf(BAR_MAX_WIDTH * ratio)
		fill_rect.color = ZERO_BAR_COLOR if is_zero_warning else normal_color

	var rounded_val: int = roundi(current)
	if current > 0.0 and rounded_val == 0:
		rounded_val = 1

	if value_label != null:
		value_label.text = "%d" % rounded_val if not is_zero_warning else "0!"
		value_label.add_theme_color_override("font_color", WARNING_LABEL_COLOR if is_zero_warning else NORMAL_LABEL_COLOR)

	if tag_label != null:
		tag_label.add_theme_color_override("font_color", WARNING_LABEL_COLOR if is_zero_warning else NORMAL_LABEL_COLOR)
