class_name PlayerCamera
extends Camera2D

const UNBOUNDED_LIMIT: int = 10_000_000

@export var follow_speed: float = 12.0
@export var settle_distance: float = 0.25
@export var use_bounds: bool = false
@export var bounds_rect: Rect2i = Rect2i(-1000, -1000, 2000, 2000)

var _target: Node2D
var _smooth_position: Vector2 = Vector2.ZERO

func _ready() -> void:
	top_level = true
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	position_smoothing_enabled = false
	limit_smoothed = false

	_target = get_parent() as Node2D
	if _target != null:
		_smooth_position = _target.global_position
		global_position = _smooth_position.round()

	_apply_bounds()

func _physics_process(delta: float) -> void:
	if _target == null:
		return

	var target_pos: Vector2 = _target.global_position
	var weight: float = 1.0 - exp(-follow_speed * delta)
	_smooth_position = _smooth_position.lerp(target_pos, weight)

	if _smooth_position.distance_squared_to(target_pos) <= settle_distance * settle_distance:
		_smooth_position = target_pos

	global_position = _smooth_position.round()

func snap_to_target() -> void:
	if _target == null:
		return
	_smooth_position = _target.global_position
	global_position = _smooth_position.round()
	reset_smoothing()

func set_bounds(rect: Rect2i) -> void:
	use_bounds = true
	bounds_rect = rect
	_apply_bounds()

func clear_bounds() -> void:
	use_bounds = false
	_apply_bounds()

func _apply_bounds() -> void:
	if use_bounds:
		limit_left = bounds_rect.position.x
		limit_top = bounds_rect.position.y
		limit_right = bounds_rect.end.x
		limit_bottom = bounds_rect.end.y
	else:
		limit_left = -UNBOUNDED_LIMIT
		limit_top = -UNBOUNDED_LIMIT
		limit_right = UNBOUNDED_LIMIT
		limit_bottom = UNBOUNDED_LIMIT

