class_name Player
extends CharacterBody2D

@export var move_speed: float = 100.0
@export var inv: Inv

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var last_direction: String = "f"

func _physics_process(_delta: float) -> void:
	var direction: Vector2 = Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)

	velocity = direction * move_speed
	move_and_slide()

	update_animation(direction)

func update_animation(direction: Vector2) -> void:
	if direction == Vector2.ZERO:
		sprite.play("idle " + last_direction)
		return

	var horiz_dir: String = "r" if direction.x > 0.0 else "l"
	var vert_dir: String = "f" if direction.y > 0.0 else "b"
	var abs_x: float = absf(direction.x)
	var abs_y: float = absf(direction.y)

	if not is_zero_approx(abs_x - abs_y):
		if abs_x > abs_y:
			last_direction = horiz_dir
		else:
			last_direction = vert_dir
	elif last_direction == "l" or last_direction == "r":
		# Preserve horizontal facing on equal diagonals so animations do not jitter.
		last_direction = horiz_dir
	else:
		last_direction = vert_dir

	sprite.play("walk " + last_direction)
