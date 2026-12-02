extends CharacterBody2D

const SPEED = 50
var current_state = IDLE
var dir = Vector2.DOWN
var start_pos : Vector2

@onready var anim = $AnimatedSprite2D
@onready var timer = $Timer

enum {
	IDLE,
	NEW_DIR,
	MOVE
}

func _ready():
	start_pos = position

func _physics_process(delta):
	match current_state:
		IDLE:
			velocity = Vector2.ZERO
			update_animation(false)
		NEW_DIR:
			dir = [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN].pick_random()
			current_state = MOVE
		MOVE:
			velocity = dir * SPEED
			update_animation(true)

			move_and_slide() 

			if position.distance_to(start_pos) > 50:
				dir = (start_pos - position).normalized()

				if abs(dir.x) > abs(dir.y):
					dir = Vector2(sign(dir.x), 0)
				else:
					dir = Vector2(0, sign(dir.y))

func _on_timer_timeout():
	if current_state == IDLE:
		current_state = NEW_DIR
		timer.wait_time = [5, 7].pick_random() 
		
	elif current_state == MOVE:
		current_state = IDLE
		timer.wait_time = [1, 2].pick_random()

func update_animation(is_moving: bool):
	var dir_string = "down"
	
	if dir == Vector2.RIGHT:
		dir_string = "r"
	elif dir == Vector2.LEFT:
		dir_string = "l"
	elif dir == Vector2.UP:
		dir_string = "b"
	elif dir == Vector2.DOWN:
		dir_string = "f"
		
	if is_moving:
		anim.play("walk " + dir_string)
	else:
		anim.play("idle " + dir_string)
