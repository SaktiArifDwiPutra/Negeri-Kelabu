extends CharacterBody2D

const SPEED = 100

@onready var sprite = $AnimatedSprite2D

var last_direction = "f"

@export var inv: Inv

func _physics_process(delta):
	var direction = Input.get_vector(
		"move_left",
		"move_right",
		"move_up",
		"move_down"
	)

	velocity = direction * SPEED
	move_and_slide()

	update_animation(direction)

func update_animation(direction):
	if direction == Vector2.ZERO:
		sprite.play("idle " + last_direction)
		return

	if abs(direction.x) > abs(direction.y):
		if direction.x > 0:
			last_direction = "r"
		else:
			last_direction = "l"
	else:
		if direction.y > 0:
			last_direction = "f"
		else:
			last_direction = "b"

	sprite.play("walk " + last_direction)

func player():
	pass
