class_name LivingNPC
extends CharacterBody2D
## Named Living NPC driven by NpcProfile and GameClock-synced daily schedules (GOAL 18).

enum _StrollState { IDLE, WALK }

const ARRIVAL_TOLERANCE: float = 6.0
const PROBE_DISTANCE: float = 12.0
const DEFAULT_SPEED: float = 46.0
const STUCK_RECOVERY_SECONDS: float = 3.5
const CARDINAL_DIRS: Array[Vector2] = [Vector2.RIGHT, Vector2.LEFT, Vector2.DOWN, Vector2.UP]

const SPRITE_MARGIN_LEFT: float = 6.0
const SPRITE_MARGIN_RIGHT: float = 6.0
const SPRITE_MARGIN_TOP: float = 20.0
const SPRITE_MARGIN_BOTTOM: float = 4.0

var profile: NpcProfile = null
var active_entry: NpcScheduleEntry = null
var scene_path: String = ""
var target_anchor_id: StringName = &""
var schedule_state: int = 0
var target_position: Vector2 = Vector2.ZERO
var roam_bounds: Rect2 = Rect2()
var excluded_zones: Array[Rect2] = []
var move_speed: float = DEFAULT_SPEED
var facing: StringName = &"f":
	set(value):
		facing = _normalize_facing(value)
		_update_animation(false)

var _stroll_state: _StrollState = _StrollState.IDLE
var _move_dir: Vector2 = Vector2.ZERO
var _state_timer: float = 1.2
var _blocked_timer: float = 0.0
var _stuck_total_timer: float = 0.0
var _pause_before_retry: float = 0.0

@onready var _sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var _interactable: Interactable = $DialogueInteractable as Interactable
@onready var _dialogue: CanvasLayer = get_node_or_null("dialogue") as CanvasLayer


func _ready() -> void:
	add_to_group(&"living_npcs")
	facing = _normalize_facing(facing)
	_apply_profile_visuals()
	_update_animation(false)


func apply_schedule_state(
	p_profile: NpcProfile,
	p_entry: NpcScheduleEntry,
	p_scene_path: String,
	p_schedule_state: int,
	p_target_anchor_id: StringName,
	p_target_pos: Vector2,
	p_facing: StringName,
	p_roam_bounds: Rect2,
	p_excluded_zones: Array[Rect2] = []
) -> void:
	profile = p_profile
	active_entry = p_entry
	scene_path = p_scene_path
	schedule_state = p_schedule_state
	target_anchor_id = p_target_anchor_id
	target_position = p_target_pos
	roam_bounds = p_roam_bounds
	excluded_zones = p_excluded_zones.duplicate()
	_stuck_total_timer = 0.0
	_blocked_timer = 0.0
	_pause_before_retry = 0.0
	_stroll_state = _StrollState.IDLE
	_state_timer = randf_range(1.0, 2.2)

	_apply_profile_visuals()

	if _interactable != null and profile != null and not profile.display_name.is_empty():
		_interactable.prompt_text = "Talk (%s)" % profile.display_name

	if schedule_state == NpcManager.ScheduleState.AT_DESTINATION or schedule_state == NpcManager.ScheduleState.UNAVAILABLE_FALLBACK:
		velocity = Vector2.ZERO
		facing = _normalize_facing(p_facing)
		_update_animation(false)
	else:
		_update_animation(false)


func _physics_process(delta: float) -> void:
	if _is_movement_blocked():
		velocity = Vector2.ZERO
		_update_animation(false)
		return

	if schedule_state == NpcManager.ScheduleState.MOVING_LOCAL or schedule_state == NpcManager.ScheduleState.MOVING_TO_EXIT:
		_process_travel(delta)
		return

	if active_entry != null and active_entry.behavior == NpcScheduleEntry.ScheduleBehavior.STROLL_NEAR_ANCHOR and roam_bounds.has_area():
		_process_stroll(delta)
		return

	velocity = Vector2.ZERO
	_update_animation(false)


func _process_travel(delta: float) -> void:
	if _pause_before_retry > 0.0:
		_pause_before_retry -= delta
		velocity = Vector2.ZERO
		_update_animation(false)
		return

	var to_target: Vector2 = target_position - global_position
	var dist: float = to_target.length()
	if dist <= ARRIVAL_TOLERANCE:
		_complete_travel()
		return

	var step_dir: Vector2 = _choose_travel_dir(to_target)
	if step_dir == Vector2.ZERO:
		_blocked_timer += delta
		_stuck_total_timer += delta
		velocity = Vector2.ZERO
		_update_animation(false)
		if _stuck_total_timer >= STUCK_RECOVERY_SECONDS:
			_recover_from_stuck_travel()
		return

	facing = _vec_to_facing(step_dir)
	velocity = step_dir * move_speed
	move_and_slide()

	if profile != null:
		NpcManager.update_live_position(profile.npc_id, scene_path, global_position)

	if get_slide_collision_count() > 0 or is_on_wall() or get_real_velocity().length_squared() < 4.0:
		_blocked_timer += delta
		_stuck_total_timer += delta
		if _blocked_timer >= 0.2:
			_blocked_timer = 0.0
			_pause_before_retry = 0.45
			velocity = Vector2.ZERO
			_update_animation(false)
			if _stuck_total_timer >= STUCK_RECOVERY_SECONDS:
				_recover_from_stuck_travel()
			return
	else:
		_blocked_timer = 0.0

	_update_animation(true)
	if global_position.distance_to(target_position) <= ARRIVAL_TOLERANCE:
		_complete_travel()


func _choose_travel_dir(to_target: Vector2) -> Vector2:
	var primary: Vector2
	var secondary: Vector2
	if absf(to_target.x) >= absf(to_target.y):
		primary = Vector2(signf(to_target.x), 0.0)
		secondary = Vector2(0.0, signf(to_target.y)) if absf(to_target.y) > 2.0 else Vector2.DOWN
	else:
		primary = Vector2(0.0, signf(to_target.y))
		secondary = Vector2(signf(to_target.x), 0.0) if absf(to_target.x) > 2.0 else Vector2.RIGHT

	var ordered: Array[Vector2] = [primary, secondary, -secondary, -primary]
	for dir in ordered:
		if dir != Vector2.ZERO and not test_move(global_transform, dir * PROBE_DISTANCE):
			return dir
	return Vector2.ZERO


func _complete_travel() -> void:
	velocity = Vector2.ZERO
	_stuck_total_timer = 0.0
	_blocked_timer = 0.0
	if not test_move(global_transform, target_position - global_position):
		global_position = target_position

	if schedule_state == NpcManager.ScheduleState.MOVING_TO_EXIT:
		if profile != null:
			NpcManager.complete_scene_exit(profile.npc_id)
		queue_free()
		return

	schedule_state = NpcManager.ScheduleState.AT_DESTINATION
	if active_entry != null and active_entry.facing != &"":
		facing = active_entry.facing
	_update_animation(false)
	if profile != null:
		NpcManager.mark_arrived_local(profile.npc_id, target_anchor_id, global_position)


func _recover_from_stuck_travel() -> void:
	if schedule_state == NpcManager.ScheduleState.MOVING_TO_EXIT:
		if profile != null:
			NpcManager.complete_scene_exit(profile.npc_id)
		queue_free()
		return
	velocity = Vector2.ZERO
	if global_position.distance_to(target_position) <= ARRIVAL_TOLERANCE * 2.5:
		_complete_travel()
		return
	schedule_state = NpcManager.ScheduleState.UNAVAILABLE_FALLBACK
	if active_entry != null and active_entry.facing != &"":
		facing = active_entry.facing
	_update_animation(false)
	if profile != null:
		NpcManager.mark_unavailable_fallback(profile.npc_id, &"")


func _process_stroll(delta: float) -> void:
	_state_timer -= delta
	if _stroll_state == _StrollState.IDLE:
		velocity = Vector2.ZERO
		_update_animation(false)
		if _state_timer <= 0.0:
			var next_dir := _pick_stroll_dir()
			if next_dir == Vector2.ZERO:
				_state_timer = randf_range(0.9, 1.8)
			else:
				_move_dir = next_dir
				facing = _vec_to_facing(_move_dir)
				_stroll_state = _StrollState.WALK
				_blocked_timer = 0.0
				_state_timer = randf_range(0.9, 1.8)
		return

	var lookahead := global_position + _move_dir * (move_speed * delta + PROBE_DISTANCE)
	if not _is_point_in_stroll_bounds(lookahead):
		_enter_stroll_idle(randf_range(0.8, 1.6))
		return

	velocity = _move_dir * (move_speed * 0.8)
	move_and_slide()
	_clamp_to_stroll_bounds()

	if get_slide_collision_count() > 0 or is_on_wall() or get_real_velocity().length_squared() < 4.0:
		_enter_stroll_idle(randf_range(0.9, 1.8))
		return

	_update_animation(true)
	if _state_timer <= 0.0:
		_enter_stroll_idle()


func _enter_stroll_idle(duration: float = -1.0) -> void:
	_stroll_state = _StrollState.IDLE
	velocity = Vector2.ZERO
	_blocked_timer = 0.0
	_state_timer = duration if duration > 0.0 else randf_range(1.2, 2.5)
	_update_animation(false)


func _pick_stroll_dir() -> Vector2:
	var candidates: Array[Vector2] = []
	for dir in CARDINAL_DIRS:
		var probe := global_position + dir * PROBE_DISTANCE
		if _is_point_in_stroll_bounds(probe) and not test_move(global_transform, dir * PROBE_DISTANCE):
			candidates.append(dir)
	if candidates.is_empty():
		return Vector2.ZERO
	return candidates[randi() % candidates.size()]


func _get_effective_stroll_rect() -> Rect2:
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


func _clamp_to_stroll_bounds() -> void:
	var eff := _get_effective_stroll_rect()
	if not roam_bounds.has_area():
		return
	global_position.x = clampf(global_position.x, eff.position.x, eff.end.x)
	global_position.y = clampf(global_position.y, eff.position.y, eff.end.y)


func _is_point_in_stroll_bounds(point: Vector2) -> bool:
	if not roam_bounds.has_area():
		return false
	var eff := _get_effective_stroll_rect()
	if point.x < eff.position.x or point.x > eff.end.x or point.y < eff.position.y or point.y > eff.end.y:
		return false
	var srect := get_sprite_world_rect_at(point)
	for zone in excluded_zones:
		if zone.intersects(srect, true):
			return false
	return true


func get_sprite_world_rect_at(pos: Vector2) -> Rect2:
	return Rect2(
		pos.x - SPRITE_MARGIN_LEFT,
		pos.y - SPRITE_MARGIN_TOP,
		SPRITE_MARGIN_LEFT + SPRITE_MARGIN_RIGHT,
		SPRITE_MARGIN_TOP + SPRITE_MARGIN_BOTTOM
	)


func face_toward(target_pos: Vector2) -> void:
	var delta := target_pos - global_position
	if delta.length_squared() <= 0.001:
		return
	if absf(delta.x) >= absf(delta.y):
		facing = &"r" if delta.x > 0.0 else &"l"
	else:
		facing = &"f" if delta.y > 0.0 else &"b"
	velocity = Vector2.ZERO
	_stroll_state = _StrollState.IDLE
	_state_timer = maxf(_state_timer, 1.2)
	_update_animation(false)


func get_next_dialogue_lines() -> Array:
	var speaker: String = profile.display_name if (profile != null and not profile.display_name.is_empty()) else "Warga"
	if active_entry != null:
		var lines := active_entry.build_dialogue_entries(speaker)
		if not lines.is_empty():
			return lines
	if profile != null:
		return profile.build_fallback_dialogue_entries()
	return [{"name": speaker, "text": "Halo, selamat beraktivitas hari ini."}]


func get_dialogue_request() -> Dictionary:
	if profile == null or profile.dialogue_file.is_empty():
		return {}
	var resolved_anchor: StringName = target_anchor_id
	if resolved_anchor == &"" and active_entry != null:
		resolved_anchor = active_entry.anchor_id
	var entry_node: StringName = active_entry.dialogue_node_id if active_entry != null else &""
	var rel: Dictionary = GameState.get_relationship(profile.npc_id)
	return {
		"source": profile.dialogue_file,
		"entry_node": entry_node,
		"context": {
			"scene_path": scene_path,
			"anchor_id": String(resolved_anchor),
			"day_phase": _get_day_phase_key(),
			"relationship_tier": int(rel.get("tier", GameState.RelationshipTier.STRANGER)),
			"thread_npc_id": profile.npc_id,
		},
	}


func present_gift_dialogue(speaker_name: String, text: String, show_thread: bool = true) -> bool:
	if _dialogue == null or text.strip_edges().is_empty():
		return false
	if show_thread and profile != null and not profile.npc_id.is_empty() and _dialogue.has_method("set_thread_context"):
		_dialogue.call("set_thread_context", profile.npc_id)
	elif _dialogue.has_method("clear_thread_context"):
		_dialogue.call("clear_thread_context")
	_dialogue.call("start_lines", [{"name": speaker_name, "text": text}])
	return bool(_dialogue.get("d_active"))


func _get_day_phase_key() -> String:
	match GameClock.get_day_phase():
		GameClock.DayPhase.PAGI:
			return "PAGI"
		GameClock.DayPhase.SIANG:
			return "SIANG"
		GameClock.DayPhase.SORE:
			return "SORE"
		GameClock.DayPhase.MALAM:
			return "MALAM"
		GameClock.DayPhase.TENGAH_MALAM:
			return "TENGAH_MALAM"
		_:
			return "PAGI"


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


func _apply_profile_visuals() -> void:
	if _sprite != null and profile != null and profile.sprite_frames != null:
		_sprite.sprite_frames = profile.sprite_frames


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


func get_npc_id() -> StringName:
	return profile.npc_id if profile != null else &""


func is_available_for_interaction() -> bool:
	if not is_inside_tree():
		return false
	if _is_dialogue_active():
		return false
	if get_tree().paused or GameState.is_modal_open() or SceneTransition.is_transitioning():
		return false
	if _interactable != null and not _interactable.can_interact(null):
		return false
	return true


func _vec_to_facing(dir: Vector2) -> StringName:
	if dir == Vector2.RIGHT:
		return &"r"
	if dir == Vector2.LEFT:
		return &"l"
	if dir == Vector2.UP:
		return &"b"
	return &"f"

