extends Node
## Central autoload orchestrating persistent Living NPC identities and GameClock-driven daily schedules (GOAL 18).

signal schedules_updated()
signal npc_schedule_changed(npc_id: StringName, state: Dictionary)

enum ScheduleState {
	AT_DESTINATION,
	MOVING_LOCAL,
	MOVING_TO_EXIT,
	UNAVAILABLE_FALLBACK,
}

const DEFAULT_PROFILE_PATHS: Array[String] = [
	"res://resources/npcs/profiles/bu_sari.tres",
	"res://resources/npcs/profiles/raka.tres",
	"res://resources/npcs/profiles/syera.tres",
]
const DEFAULT_STATIC_NPCS: Array[Dictionary] = [
	{
		"npc_id": &"bang_hendra",
		"display_name": "Bang Hendra",
		"scene_path": "res://scenes/world.tscn",
		"story_available": true,
	},
	{
		"npc_id": &"pak_danu",
		"display_name": "Pak Danu",
		"scene_path": "res://scenes/world.tscn",
		"story_available": true,
	},
]
const MINUTES_PER_DAY: int = 1440
const LARGE_JUMP_THRESHOLD_MINUTES: int = 15

var _profiles: Dictionary = {}
var _states: Dictionary = {}
var _static_npcs: Dictionary = {} # StringName -> Dictionary
var _last_sync_total_minutes: int = -1
var _last_sync_day_index: int = -1


func _ready() -> void:
	load_default_profiles()
	load_default_static_npcs()
	if GameClock.has_signal("time_changed"):
		GameClock.time_changed.connect(_on_clock_time_changed)
	if GameClock.has_signal("day_phase_changed"):
		GameClock.day_phase_changed.connect(_on_day_phase_changed)
	if GameClock.has_signal("date_changed"):
		GameClock.date_changed.connect(_on_date_changed)
	if get_tree() != null and get_tree().has_signal("scene_changed"):
		get_tree().scene_changed.connect(_on_scene_changed)
	call_deferred(&"sync_all_schedules", true)


func load_default_profiles() -> void:
	for path in DEFAULT_PROFILE_PATHS:
		if ResourceLoader.exists(path):
			var profile := load(path) as NpcProfile
			if profile != null:
				register_profile(profile)


func register_profile(profile: NpcProfile) -> void:
	if profile == null or profile.npc_id == &"":
		return
	_profiles[profile.npc_id] = profile
	if not _states.has(profile.npc_id):
		_states[profile.npc_id] = _create_empty_state(profile)
	else:
		_states[profile.npc_id]["profile"] = profile


func load_default_static_npcs() -> void:
	for entry: Dictionary in DEFAULT_STATIC_NPCS:
		register_static_npc(
			StringName(entry.get("npc_id", &"")),
			String(entry.get("display_name", "")),
			String(entry.get("scene_path", "res://scenes/world.tscn")),
			bool(entry.get("story_available", true))
		)


## Registers a lightweight static NPC (without schedule/friendship/reputation overhead) for service requests and availability checks.
func register_static_npc(
	npc_id: StringName,
	display_name: String,
	scene_path: String = "res://scenes/world.tscn",
	story_available: bool = true
) -> void:
	if npc_id.is_empty():
		return
	_static_npcs[npc_id] = {
		"npc_id": npc_id,
		"display_name": display_name if not display_name.strip_edges().is_empty() else String(npc_id),
		"scene_path": scene_path,
		"story_available": story_available,
	}


func unregister_static_npc(npc_id: StringName) -> void:
	_static_npcs.erase(npc_id)


func clear_static_npcs() -> void:
	_static_npcs.clear()


func has_npc_registered(npc_id: StringName) -> bool:
	return not npc_id.is_empty() and (_profiles.has(npc_id) or _static_npcs.has(npc_id))


func get_npc_display_name(npc_id: StringName) -> String:
	if _profiles.has(npc_id):
		var prof: NpcProfile = _profiles[npc_id] as NpcProfile
		if prof != null and not prof.display_name.is_empty():
			return prof.display_name
	if _static_npcs.has(npc_id):
		var info: Dictionary = _static_npcs[npc_id] as Dictionary
		var d_name: String = String(info.get("display_name", ""))
		if not d_name.is_empty():
			return d_name
	return String(npc_id)


func clear_profiles() -> void:
	_profiles.clear()
	_states.clear()
	_last_sync_total_minutes = -1
	_last_sync_day_index = -1


func reset_schedules() -> void:
	_states.clear()
	_last_sync_total_minutes = -1
	_last_sync_day_index = -1
	for npc_id in _profiles.keys():
		var profile: NpcProfile = _profiles[npc_id] as NpcProfile
		if profile != null:
			_states[npc_id] = _create_empty_state(profile)
	sync_all_schedules(true)


func get_registered_profiles() -> Array[NpcProfile]:
	var result: Array[NpcProfile] = []
	for npc_id in _profiles.keys():
		var profile: NpcProfile = _profiles[npc_id] as NpcProfile
		if profile != null:
			result.append(profile)
	return result


func get_npc_state(npc_id: StringName) -> Dictionary:
	if not _states.has(npc_id):
		return {}
	return (_states[npc_id] as Dictionary).duplicate(true)


func get_npcs_in_scene(scene_path: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	if scene_path.is_empty():
		return result
	for npc_id in _states.keys():
		var st: Dictionary = _states[npc_id] as Dictionary
		if String(st.get("current_scene_path", "")) == scene_path:
			result.append(st.duplicate(true))
	return result


## Evaluates every registered NPC against the current GameClock time.
## When `snap_immediately` is true (initial boot, sleep/faint wake-up, scene changes, large time skips),
## NPCs immediately assume their scheduled scene & anchor (`AT_DESTINATION`).
func sync_all_schedules(snap_immediately: bool = false) -> void:
	var hour: int = GameClock.get_hour()
	var minute: int = GameClock.get_minute()
	var now_total: int = hour * 60 + minute
	var now_day: int = GameClock.get_calendar_day_index()

	var is_jump: bool = snap_immediately or _is_large_time_jump(now_total, now_day) or SceneTransition.is_transitioning()
	_last_sync_total_minutes = now_total
	_last_sync_day_index = now_day

	var active_scene_path: String = _get_current_scene_path()
	var any_changed: bool = false

	for npc_id in _profiles.keys():
		var profile: NpcProfile = _profiles[npc_id] as NpcProfile
		if profile == null:
			continue
		var entry: NpcScheduleEntry = profile.resolve_entry_at(hour, minute)
		if entry == null:
			continue

		var st: Dictionary = _states.get(npc_id, _create_empty_state(profile))
		var prev_entry: NpcScheduleEntry = st.get("active_entry") as NpcScheduleEntry
		var entry_changed: bool = prev_entry != entry or String(st.get("target_scene_path", "")) != entry.scene_path or StringName(st.get("target_anchor_id", &"")) != entry.anchor_id

		if is_jump or st.get("active_entry") == null:
			var needs_update: bool = (
				entry_changed
				or String(st.get("current_scene_path", "")) != entry.scene_path
				or StringName(st.get("current_anchor_id", &"")) != entry.anchor_id
				or int(st.get("schedule_state", ScheduleState.AT_DESTINATION)) != ScheduleState.AT_DESTINATION
			)
			st["active_entry"] = entry
			st["current_scene_path"] = entry.scene_path
			st["current_anchor_id"] = entry.anchor_id
			st["target_scene_path"] = entry.scene_path
			st["target_anchor_id"] = entry.anchor_id
			st["schedule_state"] = ScheduleState.AT_DESTINATION
			st["has_live_position"] = false
			st["current_position"] = Vector2.ZERO
			_states[npc_id] = st
			if needs_update:
				any_changed = true
				npc_schedule_changed.emit(npc_id, st.duplicate(true))
			continue

		if not entry_changed:
			continue

		st["active_entry"] = entry
		st["target_scene_path"] = entry.scene_path
		st["target_anchor_id"] = entry.anchor_id

		var current_scene: String = String(st.get("current_scene_path", ""))
		if current_scene == entry.scene_path:
			if not active_scene_path.is_empty() and current_scene == active_scene_path:
				st["schedule_state"] = ScheduleState.MOVING_LOCAL
			else:
				st["current_anchor_id"] = entry.anchor_id
				st["schedule_state"] = ScheduleState.AT_DESTINATION
				st["has_live_position"] = false
		else:
			if not active_scene_path.is_empty() and current_scene == active_scene_path:
				st["schedule_state"] = ScheduleState.MOVING_TO_EXIT
			else:
				st["current_scene_path"] = entry.scene_path
				st["current_anchor_id"] = entry.anchor_id
				st["schedule_state"] = ScheduleState.AT_DESTINATION
				st["has_live_position"] = false

		_states[npc_id] = st
		any_changed = true
		npc_schedule_changed.emit(npc_id, st.duplicate(true))

	if any_changed:
		schedules_updated.emit()


func update_live_position(npc_id: StringName, scene_path: String, pos: Vector2) -> void:
	if not _states.has(npc_id):
		return
	var st: Dictionary = _states[npc_id] as Dictionary
	if String(st.get("current_scene_path", "")) != scene_path:
		return
	st["current_position"] = pos
	st["has_live_position"] = true
	_states[npc_id] = st


func mark_arrived_local(npc_id: StringName, anchor_id: StringName, pos: Vector2) -> void:
	if not _states.has(npc_id):
		return
	var st: Dictionary = _states[npc_id] as Dictionary
	st["current_anchor_id"] = anchor_id
	st["current_position"] = pos
	st["has_live_position"] = true
	st["schedule_state"] = ScheduleState.AT_DESTINATION
	_states[npc_id] = st
	npc_schedule_changed.emit(npc_id, st.duplicate(true))


func complete_scene_exit(npc_id: StringName) -> void:
	if not _states.has(npc_id):
		return
	var st: Dictionary = _states[npc_id] as Dictionary
	var entry: NpcScheduleEntry = st.get("active_entry") as NpcScheduleEntry
	if entry == null:
		return
	st["current_scene_path"] = entry.scene_path
	st["current_anchor_id"] = entry.anchor_id
	st["target_scene_path"] = entry.scene_path
	st["target_anchor_id"] = entry.anchor_id
	st["schedule_state"] = ScheduleState.AT_DESTINATION
	st["has_live_position"] = false
	st["current_position"] = Vector2.ZERO
	_states[npc_id] = st
	npc_schedule_changed.emit(npc_id, st.duplicate(true))
	schedules_updated.emit()


func mark_unavailable_fallback(npc_id: StringName, fallback_anchor_id: StringName = &"") -> void:
	if not _states.has(npc_id):
		return
	var st: Dictionary = _states[npc_id] as Dictionary
	st["schedule_state"] = ScheduleState.UNAVAILABLE_FALLBACK
	if fallback_anchor_id != &"":
		st["current_anchor_id"] = fallback_anchor_id
	_states[npc_id] = st
	npc_schedule_changed.emit(npc_id, st.duplicate(true))


func _create_empty_state(profile: NpcProfile) -> Dictionary:
	return {
		"npc_id": profile.npc_id,
		"profile": profile,
		"active_entry": null,
		"current_scene_path": "",
		"current_anchor_id": &"",
		"target_scene_path": "",
		"target_anchor_id": &"",
		"schedule_state": ScheduleState.AT_DESTINATION,
		"current_position": Vector2.ZERO,
		"has_live_position": false,
	}


func _is_large_time_jump(now_total: int, now_day: int) -> bool:
	if _last_sync_total_minutes < 0 or _last_sync_day_index < 0:
		return true
	var day_diff: int = now_day - _last_sync_day_index
	if day_diff < 0:
		return true
	var delta: int = day_diff * MINUTES_PER_DAY + (now_total - _last_sync_total_minutes)
	return delta < 0 or delta > LARGE_JUMP_THRESHOLD_MINUTES


func _get_current_scene_path() -> String:
	if get_tree() == null or get_tree().current_scene == null:
		return ""
	return get_tree().current_scene.scene_file_path


func _on_clock_time_changed(_hour: int, _minute: int) -> void:
	if SceneTransition.is_transitioning():
		return
	sync_all_schedules(false)


func _on_day_phase_changed(_new_phase: GameClock.DayPhase) -> void:
	if SceneTransition.is_transitioning():
		return
	sync_all_schedules(false)


func _on_date_changed(_day: int, _month: int, _year: int) -> void:
	if SceneTransition.is_transitioning():
		return
	sync_all_schedules(true)


## Centralized read-only availability query combining schedule state, scene presence,
## live LivingNPC interaction availability, and global modal/transition locks (Jasa Warga Milestone A).
func get_npc_availability(npc_id: StringName, required_scene_path: String = "") -> Dictionary:
	if npc_id.is_empty() or (not _profiles.has(npc_id) and not _static_npcs.has(npc_id)):
		return {
			"registered": false,
			"valid_identity": false,
			"has_active_entry": false,
			"story_available": false,
			"current_scene_path": "",
			"schedule_state": ScheduleState.UNAVAILABLE_FALLBACK,
			"in_target_scene": false,
			"scheduled_in_target_scene_today": false,
			"scene_is_loaded": false,
			"has_live_actor": false,
			"actor_available": false,
			"global_locks_clear": false,
		}

	var loaded_scene_path: String = _get_current_scene_path()
	var scene_is_loaded: bool = not required_scene_path.is_empty() and loaded_scene_path == required_scene_path
	var live_actor: Node = _find_live_npc_actor(npc_id)
	var has_live_actor: bool = live_actor != null and is_instance_valid(live_actor)
	var actor_available: bool = bool(live_actor.call("is_available_for_interaction")) if (has_live_actor and live_actor.has_method("is_available_for_interaction")) else true
	var global_locks_clear: bool = _are_global_locks_clear()

	if _static_npcs.has(npc_id) and not _profiles.has(npc_id):
		var info: Dictionary = _static_npcs[npc_id] as Dictionary
		var static_scene: String = String(info.get("scene_path", ""))
		var in_static_scene: bool = not required_scene_path.is_empty() and static_scene == required_scene_path
		var story_ok: bool = bool(info.get("story_available", true))
		return {
			"registered": true,
			"valid_identity": true,
			"has_active_entry": true,
			"story_available": story_ok,
			"current_scene_path": static_scene,
			"schedule_state": ScheduleState.AT_DESTINATION,
			"in_target_scene": in_static_scene,
			"scheduled_in_target_scene_today": in_static_scene,
			"scene_is_loaded": scene_is_loaded,
			"has_live_actor": has_live_actor,
			"actor_available": actor_available and global_locks_clear,
			"global_locks_clear": global_locks_clear,
			"is_static": true,
		}

	var prof: NpcProfile = _profiles[npc_id] as NpcProfile
	var st: Dictionary = _states.get(npc_id, {})
	var active_entry: NpcScheduleEntry = st.get("active_entry") as NpcScheduleEntry
	var current_scene: String = String(st.get("current_scene_path", ""))
	var sched_state: int = int(st.get("schedule_state", ScheduleState.AT_DESTINATION))

	var scheduled_in_target: bool = false
	if not required_scene_path.is_empty() and prof != null:
		for entry: NpcScheduleEntry in prof.schedule:
			if entry != null and entry.scene_path == required_scene_path:
				scheduled_in_target = true
				break

	return {
		"registered": true,
		"valid_identity": prof != null and not prof.npc_id.is_empty(),
		"has_active_entry": active_entry != null,
		"story_available": true,
		"current_scene_path": current_scene,
		"schedule_state": sched_state,
		"in_target_scene": not required_scene_path.is_empty() and current_scene == required_scene_path,
		"scheduled_in_target_scene_today": scheduled_in_target,
		"scene_is_loaded": scene_is_loaded,
		"has_live_actor": has_live_actor,
		"actor_available": actor_available and global_locks_clear,
		"global_locks_clear": global_locks_clear,
	}


func _are_global_locks_clear() -> bool:
	if get_tree() == null:
		return true
	var phone_only_pause: bool = GameState != null and GameState.has_method("is_only_phone_modal_pausing") and bool(GameState.call("is_only_phone_modal_pausing"))
	if get_tree().paused and not phone_only_pause:
		return false
	if GameState != null and GameState.is_waiter_minigame_active():
		return false
	if GameState != null and GameState.is_modal_open() and not phone_only_pause:
		return false
	if SceneTransition != null and SceneTransition.is_transitioning():
		return false
	return true


func _find_live_npc_actor(npc_id: StringName) -> Node:
	if get_tree() == null or npc_id.is_empty():
		return null
	for grp: StringName in [&"living_npcs", &"phone_counter_npcs", &"special_offer_npcs"]:
		for node: Node in get_tree().get_nodes_in_group(grp):
			if node != null and is_instance_valid(node) and node.has_method("get_npc_id") and StringName(node.call("get_npc_id")) == npc_id:
				return node
	return null


func _on_scene_changed() -> void:
	sync_all_schedules(true)

