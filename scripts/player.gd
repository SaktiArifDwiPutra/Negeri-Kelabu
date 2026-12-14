class_name Player
extends CharacterBody2D

const OUTFIT_ANIM_DIRS: Dictionary = {
	&"waiter_uniform": "res://arts/characters/outfits/waiter_uniform",
	&"dark_jacket": "res://arts/characters/outfits/dark_jacket",
}
const ANIM_DIR_MAP: Array[Dictionary] = [
	{"anim": &"idle b", "folder": "Idle/north", "count": 4},
	{"anim": &"idle f", "folder": "Idle/south", "count": 4},
	{"anim": &"idle l", "folder": "Idle/west", "count": 4},
	{"anim": &"idle r", "folder": "Idle/east", "count": 4},
	{"anim": &"walk b", "folder": "Walk/north", "count": 6},
	{"anim": &"walk f", "folder": "Walk/south", "count": 6},
	{"anim": &"walk l", "folder": "Walk/west", "count": 6},
	{"anim": &"walk r", "folder": "Walk/east", "count": 6},
]

@export var move_speed: float = 100.0

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D

var last_direction: String = "f"
var _default_sprite_frames: SpriteFrames = null
var _outfit_frames_cache: Dictionary = {}


func _ready() -> void:
	if sprite != null:
		_default_sprite_frames = sprite.sprite_frames
	if not GameState.outfit_changed.is_connected(_on_outfit_changed):
		GameState.outfit_changed.connect(_on_outfit_changed)
	apply_outfit(GameState.get_equipped_outfit())


func apply_outfit(outfit_id: StringName) -> void:
	if sprite == null:
		return
	var target_frames: SpriteFrames = _default_sprite_frames
	if not outfit_id.is_empty() and OUTFIT_ANIM_DIRS.has(outfit_id):
		target_frames = _get_or_build_outfit_frames(outfit_id)
	if target_frames == null or sprite.sprite_frames == target_frames:
		return
	var cur_anim: StringName = sprite.animation
	var cur_frame: int = sprite.frame
	sprite.sprite_frames = target_frames
	if target_frames.has_animation(cur_anim):
		sprite.play(cur_anim)
		sprite.frame = clampi(cur_frame, 0, maxi(0, target_frames.get_frame_count(cur_anim) - 1))
	else:
		sprite.play("idle " + last_direction)


func _on_outfit_changed(new_outfit_id: StringName) -> void:
	apply_outfit(new_outfit_id)


func _get_or_build_outfit_frames(outfit_id: StringName) -> SpriteFrames:
	if _outfit_frames_cache.has(outfit_id):
		return _outfit_frames_cache[outfit_id] as SpriteFrames
	var base_path: String = String(OUTFIT_ANIM_DIRS.get(outfit_id, ""))
	if base_path.is_empty():
		return _default_sprite_frames

	var frames := SpriteFrames.new()
	if frames.has_animation(&"default"):
		frames.remove_animation(&"default")

	for entry: Dictionary in ANIM_DIR_MAP:
		var anim_name: StringName = entry["anim"]
		var folder: String = String(entry["folder"])
		var frame_count: int = int(entry["count"])
		frames.add_animation(anim_name)
		var anim_speed: float = _default_sprite_frames.get_animation_speed(anim_name) if _default_sprite_frames != null and _default_sprite_frames.has_animation(anim_name) else 6.0
		var anim_loop: bool = _default_sprite_frames.get_animation_loop(anim_name) if _default_sprite_frames != null and _default_sprite_frames.has_animation(anim_name) else true
		frames.set_animation_speed(anim_name, anim_speed)
		frames.set_animation_loop(anim_name, anim_loop)
		for i: int in range(frame_count):
			var tex_path: String = "%s/%s/frame_%03d.png" % [base_path, folder, i]
			var tex: Texture2D = load(tex_path) as Texture2D
			if tex != null:
				frames.add_frame(anim_name, tex)

	_outfit_frames_cache[outfit_id] = frames
	return frames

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
