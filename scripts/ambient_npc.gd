class_name AmbientNPC
extends CharacterBody2D
## Lightweight unnamed town passerby with bounded 4-direction movement and rotating Warga dialogue (GOAL 17).

enum MoveMode { WANDER, STAND }
enum _WanderState { IDLE, WALK }

const DEFAULT_DIALOGUE_POOL_PATH: String = "res://dialogues/json/ambient_npc_chats.json"
const DEFAULT_SPEED: float = 40.0
const BOUNDARY_PROBE_DISTANCE: float = 12.0
const CARDINAL_DIRS: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]

## Visible 92x92 sprite extents at 0.5 scale anchored at (0, -8) relative to CharacterBody2D origin.
const SPRITE_MARGIN_LEFT: float = 6.0
const SPRITE_MARGIN_RIGHT: float = 6.0
const SPRITE_MARGIN_TOP: float = 20.0
const SPRITE_MARGIN_BOTTOM: float = 4.0

const VARIANT_SPRITE_FRAMES: Dictionary = {
	&"variant_01": preload("res://resources/npcs/ambient_variant_01.tres"),
	&"variant_02": preload("res://resources/npcs/ambient_variant_02.tres"),
	&"variant_03": preload("res://resources/npcs/ambient_variant_03.tres"),
}

@export var variant_id: StringName = &"variant_01":
	set(value):
		variant_id = value
		_apply_variant_visuals()

@export var move_mode: MoveMode = MoveMode.WANDER:
	set(value):
		move_mode = value
		if move_mode == MoveMode.STAND:
			_wander_state = _WanderState.IDLE
			velocity = Vector2.ZERO
			_update_animation(false)

@export var move_speed: float = DEFAULT_SPEED
@export var facing: StringName = &"f":
	set(value):
		facing = _normalize_facing(value)
		_update_animation(false)

## Walkable bounds in world coordinates containing the full visible NPC sprite.
## When empty, falls back to tether_radius around spawn position.
@export var roam_bounds: Rect2 = Rect2()
@export var tether_radius: float = 48.0
## Forbidden zones in world coordinates (building doorways, door portals, player spawn zones).
@export var excluded_zones: Array[Rect2] = []
@export_file("*.json") var dialogue_pool_path: String = DEFAULT_DIALOGUE_POOL_PATH
## Optional subset of dialogue variation indices from the pool (e.g. [0, 2, 4]). Empty uses all sets.
@export var variation_indices: Array[int] = []

var _anchor_position: Vector2 = Vector2.ZERO
var _wander_state: _WanderState = _WanderState.IDLE
var _move_dir: Vector2 = Vector2.ZERO
var _state_timer: float = 1.2
var _blocked_timer: float = 0.0
var _variation_cursor: int = 0
var _last_dialogue_signature: String = ""
var _cached_sets: Array[Array] = []

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _dialogue: CanvasLayer = get_node_or_null("dialogue") as CanvasLayer


func _ready() -> void:
	add_to_group(&"ambient_npcs")
	_anchor_position = global_position
	facing = _normalize_facing(facing)
	_apply_variant_visuals()
	_load_dialogue_sets()
	_variation_cursor = absi(int(global_position.x) + int(global_position.y)) % maxi(1, _get_available_sets().size())
	_state_timer = randf_range(0.8, 2.0)
	_update_animation(false)


func _physics_process(delta: float) -> void:
	if _is_movement_blocked():
		velocity = Vector2.ZERO
		_update_animation(false)
		return

	if move_mode == MoveMode.STAND:
		velocity = Vector2.ZERO
		_update_animation(false)
		return

	_state_timer -= delta
	if _wander_state == _WanderState.IDLE:
		velocity = Vector2.ZERO
		_update_animation(false)
		if _state_timer <= 0.0:
			var next_dir := _pick_valid_direction()
			if next_dir == Vector2.ZERO:
				_state_timer = randf_range(0.8, 1.6)
			else:
				_move_dir = next_dir
				facing = _vec_to_facing(_move_dir)
				_wander_state = _WanderState.WALK
				_blocked_timer = 0.0
				_state_timer = randf_range(1.1, 2.3)
		return

	# Pause naturally at boundary/excluded edges rather than snapping 90 degrees mid-stride.
	var lookahead := global_position + _move_dir * (move_speed * delta + BOUNDARY_PROBE_DISTANCE)
	if not _is_point_walkable(lookahead):
		_enter_idle_pause(randf_range(0.65, 1.35))
		return

	velocity = _move_dir * move_speed
	move_and_slide()
	_clamp_to_effective_bounds()

	if get_slide_collision_count() > 0 or is_on_wall() or get_real_velocity().length_squared() < 4.0:
		# Stop promptly against another NPC/player/wall rather than pushing or vibrating.
		if get_slide_collision_count() > 0 or is_on_wall():
			_enter_idle_pause(randf_range(0.75, 1.5))
			return
		_blocked_timer += delta
		if _blocked_timer >= 0.15:
			_enter_idle_pause()
			return
	else:
		_blocked_timer = 0.0

	_update_animation(true)
	if _state_timer <= 0.0:
		_enter_idle_pause()


## Faces toward target world position cleanly without triggering invalid animation names.
func face_toward(target_position: Vector2) -> void:
	var delta := target_position - global_position
	if delta.length_squared() <= 0.001:
		return
	if absf(delta.x) >= absf(delta.y):
		facing = &"r" if delta.x > 0.0 else &"l"
	else:
		facing = &"f" if delta.y > 0.0 else &"b"
	velocity = Vector2.ZERO
	_wander_state = _WanderState.IDLE
	_state_timer = maxf(_state_timer, 1.2)
	_update_animation(false)


## Returns 1-2 short Warga dialogue lines without repeating consecutive variations when >= 2 exist.
func get_next_dialogue_lines() -> Array:
	var sets := _get_available_sets()
	if sets.is_empty():
		return [{"name": "Warga", "text": "Selamat beraktivitas hari ini."}]
	if sets.size() == 1:
		var only_set := sets[0]
		_last_dialogue_signature = _serialize_lines(only_set)
		return only_set.duplicate(true)

	var chosen_idx := _variation_cursor % sets.size()
	for offset in range(sets.size()):
		var candidate_idx := (_variation_cursor + offset) % sets.size()
		if _serialize_lines(sets[candidate_idx]) != _last_dialogue_signature:
			chosen_idx = candidate_idx
			break

	_variation_cursor = (chosen_idx + 1) % sets.size()
	var chosen := sets[chosen_idx]
	_last_dialogue_signature = _serialize_lines(chosen)
	return chosen.duplicate(true)


## Returns the world-space rectangle covered by this NPC's visible sprite at `pos`.
func get_sprite_world_rect_at(pos: Vector2) -> Rect2:
	return Rect2(
		pos.x - SPRITE_MARGIN_LEFT,
		pos.y - SPRITE_MARGIN_TOP,
		SPRITE_MARGIN_LEFT + SPRITE_MARGIN_RIGHT,
		SPRITE_MARGIN_TOP + SPRITE_MARGIN_BOTTOM
	)


func is_dialogue_active() -> bool:
	return _is_dialogue_active()


func _is_dialogue_active() -> bool:
	return _dialogue != null and bool(_dialogue.get("d_active"))


func _is_movement_blocked() -> bool:
	if not is_inside_tree():
		return true
	if get_tree().paused:
		return true
	if GameState.is_survival_paused() or GameState.is_modal_open():
		return true
	if SceneTransition.is_transitioning():
		return true
	if _is_dialogue_active():
		return true
	return false


func _enter_idle_pause(duration: float = -1.0) -> void:
	_wander_state = _WanderState.IDLE
	velocity = Vector2.ZERO
	_blocked_timer = 0.0
	_state_timer = duration if duration > 0.0 else randf_range(1.2, 2.6)
	_update_animation(false)


func _pick_valid_direction(avoid_dir: Vector2 = Vector2.ZERO) -> Vector2:
	var candidates: Array[Vector2] = []
	for dir in CARDINAL_DIRS:
		if avoid_dir != Vector2.ZERO and dir == avoid_dir:
			continue
		var probe := global_position + dir * BOUNDARY_PROBE_DISTANCE
		if _is_point_walkable(probe) and not test_move(global_transform, dir * BOUNDARY_PROBE_DISTANCE):
			candidates.append(dir)
	if candidates.is_empty() and avoid_dir != Vector2.ZERO:
		var probe := global_position + avoid_dir * BOUNDARY_PROBE_DISTANCE
		if _is_point_walkable(probe) and not test_move(global_transform, avoid_dir * BOUNDARY_PROBE_DISTANCE):
			candidates.append(avoid_dir)
	if candidates.is_empty():
		return Vector2.ZERO
	return candidates[randi() % candidates.size()]


func _get_effective_roam_rect() -> Rect2:
	if not roam_bounds.has_area():
		return Rect2()
	var min_x := roam_bounds.position.x + SPRITE_MARGIN_LEFT
	var max_x := roam_bounds.end.x - SPRITE_MARGIN_RIGHT
	var min_y := roam_bounds.position.y + SPRITE_MARGIN_TOP
	var max_y := roam_bounds.end.y - SPRITE_MARGIN_BOTTOM
	if min_x > max_x:
		var cx := (roam_bounds.position.x + roam_bounds.end.x) * 0.5
		min_x = cx
		max_x = cx
	if min_y > max_y:
		var cy := (roam_bounds.position.y + roam_bounds.end.y) * 0.5
		min_y = cy
		max_y = cy
	return Rect2(min_x, min_y, max_x - min_x, max_y - min_y)


func _clamp_to_effective_bounds() -> void:
	if not roam_bounds.has_area():
		return
	var eff := _get_effective_roam_rect()
	global_position.x = clampf(global_position.x, eff.position.x, eff.end.x)
	global_position.y = clampf(global_position.y, eff.position.y, eff.end.y)


func _is_point_walkable(point: Vector2) -> bool:
	if roam_bounds.has_area():
		var eff := _get_effective_roam_rect()
		if point.x < eff.position.x or point.x > eff.end.x or point.y < eff.position.y or point.y > eff.end.y:
			return false
	elif tether_radius > 0.0 and point.distance_to(_anchor_position) > tether_radius:
		return false

	var sprite_rect := get_sprite_world_rect_at(point)
	for rect in excluded_zones:
		if rect.intersects(sprite_rect, true):
			return false
	return true


func _apply_variant_visuals() -> void:
	if _sprite == null:
		return
	var sf: SpriteFrames = VARIANT_SPRITE_FRAMES.get(variant_id, VARIANT_SPRITE_FRAMES[&"variant_01"]) as SpriteFrames
	if sf != null:
		_sprite.sprite_frames = sf
	_update_animation(false)


func _update_animation(is_moving: bool) -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	var code := _normalize_facing(facing)
	var anim_name := StringName("%s %s" % ["walk" if is_moving else "idle", code])
	if not _sprite.sprite_frames.has_animation(anim_name):
		anim_name = &"idle f"
	if _sprite.sprite_frames.has_animation(anim_name):
		if _sprite.animation != anim_name or not _sprite.is_playing():
			_sprite.play(anim_name)


func _normalize_facing(value: StringName) -> StringName:
	if value == &"f" or value == &"b" or value == &"l" or value == &"r":
		return value
	match String(value).to_lower():
		"down", "south", "s":
			return &"f"
		"up", "north", "n":
			return &"b"
		"left", "west", "w":
			return &"l"
		"right", "east", "e":
			return &"r"
		_:
			return &"f"


func _vec_to_facing(dir: Vector2) -> StringName:
	if dir == Vector2.RIGHT:
		return &"r"
	if dir == Vector2.LEFT:
		return &"l"
	if dir == Vector2.UP:
		return &"b"
	return &"f"


func _load_dialogue_sets() -> void:
	_cached_sets.clear()
	if dialogue_pool_path.is_empty() or not FileAccess.file_exists(dialogue_pool_path):
		return
	var f := FileAccess.open(dialogue_pool_path, FileAccess.READ)
	if f == null:
		return
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Array):
		return
	var seen_signatures: Dictionary = {}
	for entry in parsed:
		if entry is Array and not entry.is_empty():
			var normalized: Array = []
			for line in entry:
				if line is Dictionary:
					normalized.append({
						"name": str(line.get("name", "Warga")),
						"text": str(line.get("text", "")),
					})
			if not normalized.is_empty():
				var sig := _serialize_lines(normalized)
				if not seen_signatures.has(sig):
					seen_signatures[sig] = true
					_cached_sets.append(normalized)


func _get_available_sets() -> Array[Array]:
	if _cached_sets.is_empty():
		_load_dialogue_sets()
	if variation_indices.is_empty():
		return _cached_sets
	var subset: Array[Array] = []
	var seen_indices: Dictionary = {}
	var seen_signatures: Dictionary = {}
	for idx in variation_indices:
		if seen_indices.has(idx):
			continue
		seen_indices[idx] = true
		if idx >= 0 and idx < _cached_sets.size():
			var entry := _cached_sets[idx]
			var sig := _serialize_lines(entry)
			if not seen_signatures.has(sig):
				seen_signatures[sig] = true
				subset.append(entry)
	return subset if not subset.is_empty() else _cached_sets


func _serialize_lines(lines: Array) -> String:
	return JSON.stringify(lines)
