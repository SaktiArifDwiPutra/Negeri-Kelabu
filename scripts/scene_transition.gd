extends CanvasLayer
## Global autoload managing fade transitions, spawn markers, state persistence, and camera snapping.

const FADE_OUT_DURATION: float = 0.16
const FADE_IN_DURATION: float = 0.16
const SLEEP_FADE_OUT_DURATION: float = 0.28
const SLEEP_FADE_IN_DURATION: float = 0.28

var _fade_rect: ColorRect
var _is_transitioning: bool = false
var _has_pending_spawn: bool = false
var _pending_spawn_marker: String = ""
var _pending_facing: String = ""
var _preserved_inv: Inv = null


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS

	_fade_rect = ColorRect.new()
	_fade_rect.name = "FadeOverlay"
	_fade_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade_rect)
	GameClock.faint_triggered.connect(_on_faint_triggered)
	GameState.health_depleted.connect(_on_health_depleted)


func is_transitioning() -> bool:
	return _is_transitioning


func has_pending_spawn() -> bool:
	return _has_pending_spawn


func transition_to(target_scene: String, spawn_marker_name: String = "", facing_dir: String = "") -> void:
	if _is_transitioning:
		return
	if target_scene.is_empty():
		push_warning("SceneTransition: target_scene is empty.")
		return

	_is_transitioning = true
	GameClock.set_pause_source("scene_transition", true)
	GameState.set_pause_source("scene_transition", true)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	_capture_player_state()
	_pending_spawn_marker = spawn_marker_name
	_pending_facing = facing_dir
	_has_pending_spawn = true

	await _fade_to(1.0, FADE_OUT_DURATION)

	var err: Error = get_tree().change_scene_to_file(target_scene)
	if err != OK:
		push_error("SceneTransition: failed to load '%s' (error %d)." % [target_scene, err])
		_clear_pending_spawn()
		await _finish_transition()
		return

	await get_tree().scene_changed
	if _has_pending_spawn and get_tree().current_scene != null:
		apply_pending_spawn(get_tree().current_scene)

	await _finish_transition()


func recover_by_reason(reason: GameState.RecoveryReason) -> void:
	if _is_transitioning:
		return
	var profile: Dictionary = GameState.get_recovery_profile(reason)
	transition_sleep(
		int(profile.get("wake_hour", GameClock.FAINT_WAKE_HOUR)),
		int(profile.get("wake_minute", GameClock.FAINT_WAKE_MINUTE)),
		String(profile.get("target_scene", "res://scenes/kos_mc_room.tscn")),
		String(profile.get("spawn_marker", "McRoomSpawn")),
		String(profile.get("facing", "f")),
		float(profile.get("fade_out_duration", SLEEP_FADE_OUT_DURATION)),
		reason
	)


func transition_sleep(
	wake_hour: int,
	wake_minute: int,
	target_scene: String,
	spawn_marker_name: String = "",
	facing_dir: String = "f",
	fade_out_duration: float = SLEEP_FADE_OUT_DURATION,
	recovery_reason: GameState.RecoveryReason = GameState.RecoveryReason.NORMAL_SLEEP
) -> void:
	if _is_transitioning:
		return
	if target_scene.is_empty():
		push_warning("SceneTransition: sleep target_scene is empty.")
		return

	_is_transitioning = true
	GameClock.set_pause_source("scene_transition", true)
	GameState.set_pause_source("scene_transition", true)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP

	_capture_player_state()
	_pending_spawn_marker = spawn_marker_name
	_pending_facing = facing_dir
	_has_pending_spawn = true

	await _fade_to(1.0, fade_out_duration)

	var sleep_minutes: int = GameState.compute_sleep_duration_minutes(
		GameClock.get_hour(),
		GameClock.get_minute(),
		wake_hour,
		wake_minute
	)
	GameState.apply_sleep_recovery(recovery_reason, sleep_minutes)
	GameClock.advance_to_next_morning(wake_hour, wake_minute)

	var current_scene: Node = get_tree().current_scene
	if current_scene != null and current_scene.scene_file_path == target_scene:
		apply_pending_spawn(current_scene)
		var player: Player = current_scene.get_node_or_null("player") as Player
		if player == null:
			player = get_tree().get_first_node_in_group("player") as Player
		if player != null:
			player.set_physics_process(true)
	else:
		var err: Error = get_tree().change_scene_to_file(target_scene)
		if err != OK:
			push_error("SceneTransition: failed to load '%s' (error %d)." % [target_scene, err])
			_clear_pending_spawn()
			await _finish_transition()
			return

		await get_tree().scene_changed
		if _has_pending_spawn and get_tree().current_scene != null:
			apply_pending_spawn(get_tree().current_scene)

	await _finish_transition(SLEEP_FADE_IN_DURATION)


func _on_faint_triggered() -> void:
	recover_by_reason(GameState.RecoveryReason.LATE_FAINT)


func _on_health_depleted() -> void:
	recover_by_reason(GameState.RecoveryReason.HEALTH_FAINT)


func _finish_transition(fade_in_duration: float = FADE_IN_DURATION) -> void:
	await _fade_to(0.0, fade_in_duration)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	GameClock.set_pause_source("scene_transition", false)
	GameState.set_pause_source("scene_transition", false)
	_is_transitioning = false


func apply_pending_spawn(scene_root: Node) -> void:
	if scene_root != null:
		GameClock.apply_scene_time_mode(scene_root)
	if not _has_pending_spawn or scene_root == null:
		return

	var marker_name: String = _pending_spawn_marker
	var facing: String = _pending_facing
	_clear_pending_spawn()

	var player: Player = scene_root.get_node_or_null("player") as Player
	if player == null:
		player = get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return

	if _preserved_inv != null:
		player.inv = _preserved_inv

	var inv_ui: Node = player.get_node_or_null("Inv_UI")
	if inv_ui != null:
		if inv_ui.has_method("update_slots"):
			inv_ui.update_slots()
		if inv_ui.has_method("close"):
			inv_ui.close()

	if not marker_name.is_empty():
		var marker: Marker2D = scene_root.find_child(marker_name, true, false) as Marker2D
		if marker != null:
			player.global_position = marker.global_position
		else:
			push_warning("SceneTransition: spawn marker '%s' not found in '%s'." % [marker_name, scene_root.name])

	if facing in ["f", "b", "l", "r"]:
		player.last_direction = facing
		player.update_animation(Vector2.ZERO)

	var camera: PlayerCamera = player.get_node_or_null("Camera2D") as PlayerCamera
	if camera != null:
		camera.snap_to_target()


func _capture_player_state() -> void:
	var player: Player = get_tree().get_first_node_in_group("player") as Player
	if player == null:
		return

	if player.inv != null:
		_preserved_inv = player.inv

	var inv_ui: Node = player.get_node_or_null("Inv_UI")
	if inv_ui != null and inv_ui.has_method("close"):
		inv_ui.close()

	player.velocity = Vector2.ZERO
	player.set_physics_process(false)


func _clear_pending_spawn() -> void:
	_has_pending_spawn = false
	_pending_spawn_marker = ""
	_pending_facing = ""


func _fade_to(target_alpha: float, duration: float) -> void:
	var tween: Tween = create_tween()
	tween.tween_property(_fade_rect, "color:a", target_alpha, duration)
	await tween.finished
