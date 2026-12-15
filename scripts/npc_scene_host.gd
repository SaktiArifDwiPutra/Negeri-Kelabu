class_name NpcSceneHost
extends Node2D
## Hosts Living NPC instances in the active scene based on NpcManager schedules and NpcAnchor markers (GOAL 18).

const DEFAULT_LIVING_NPC_SCENE: PackedScene = preload("res://scenes/living_npc.tscn")
const LivingNpcScript := preload("res://scripts/living_npc.gd")
const AnchorScript := preload("res://scripts/npc_anchor.gd")

@export var living_npc_scene: PackedScene = DEFAULT_LIVING_NPC_SCENE
@export var excluded_zones: Array[Rect2] = []

var _anchors: Dictionary = {}
var _default_fallback_anchor: Marker2D = null
var _spawned_npcs: Dictionary = {}
var _scene_path: String = ""
var _syncing: bool = false


func _ready() -> void:
	var owner_scene: Node = get_parent() if get_parent() != null else self
	_scene_path = owner_scene.scene_file_path
	if _scene_path.is_empty() and get_tree() != null and get_tree().current_scene != null:
		_scene_path = get_tree().current_scene.scene_file_path

	_index_anchors(owner_scene)
	NpcManager.sync_all_schedules(true)

	if not NpcManager.schedules_updated.is_connected(_on_schedules_updated):
		NpcManager.schedules_updated.connect(_on_schedules_updated)
	if not NpcManager.npc_schedule_changed.is_connected(_on_npc_schedule_changed):
		NpcManager.npc_schedule_changed.connect(_on_npc_schedule_changed)

	call_deferred(&"sync_scene_npcs")


func _exit_tree() -> void:
	if NpcManager.schedules_updated.is_connected(_on_schedules_updated):
		NpcManager.schedules_updated.disconnect(_on_schedules_updated)
	if NpcManager.npc_schedule_changed.is_connected(_on_npc_schedule_changed):
		NpcManager.npc_schedule_changed.disconnect(_on_npc_schedule_changed)


func sync_scene_npcs() -> void:
	if _syncing or not is_inside_tree() or _scene_path.is_empty() or living_npc_scene == null:
		return
	var spawn_parent: Node = get_parent() if get_parent() != null else self
	if not spawn_parent.is_node_ready():
		call_deferred(&"sync_scene_npcs")
		return

	_syncing = true
	var expected_list: Array[Dictionary] = NpcManager.get_npcs_in_scene(_scene_path)
	var expected_by_id: Dictionary = {}
	for st in expected_list:
		var nid: StringName = StringName(st.get("npc_id", &""))
		if nid != &"":
			expected_by_id[nid] = st

	# Despawn Living NPCs that no longer belong to this scene.
	for existing_id in _spawned_npcs.keys():
		if not expected_by_id.has(existing_id):
			var node: Node = _spawned_npcs[existing_id] as Node
			_spawned_npcs.erase(existing_id)
			if is_instance_valid(node):
				node.queue_free()

	for npc_id in expected_by_id.keys():
		var st: Dictionary = expected_by_id[npc_id] as Dictionary
		var profile: NpcProfile = st.get("profile") as NpcProfile
		var entry: NpcScheduleEntry = st.get("active_entry") as NpcScheduleEntry
		if profile == null or entry == null:
			continue

		var sched_state: int = int(st.get("schedule_state", NpcManager.ScheduleState.AT_DESTINATION))
		var target_anchor: Marker2D = _resolve_target_anchor(entry, sched_state)
		if target_anchor == null:
			if sched_state == NpcManager.ScheduleState.MOVING_TO_EXIT:
				NpcManager.complete_scene_exit(npc_id)
			else:
				push_warning("NpcSceneHost(%s): no valid NpcAnchor for '%s' (target='%s')." % [_scene_path, npc_id, entry.anchor_id])
				NpcManager.mark_unavailable_fallback(npc_id)
			continue

		var resolved_anchor_id: StringName = StringName(target_anchor.get("anchor_id"))
		if sched_state == NpcManager.ScheduleState.AT_DESTINATION and resolved_anchor_id != entry.anchor_id:
			sched_state = NpcManager.ScheduleState.UNAVAILABLE_FALLBACK
			NpcManager.mark_unavailable_fallback(npc_id, resolved_anchor_id)

		var existing_node: CharacterBody2D = _spawned_npcs.get(npc_id, null) as CharacterBody2D
		if existing_node == null or not is_instance_valid(existing_node) or existing_node.is_queued_for_deletion():
			var pre_existing: CharacterBody2D = spawn_parent.get_node_or_null("LivingNPC_%s" % String(npc_id)) as CharacterBody2D
			if pre_existing != null and is_instance_valid(pre_existing) and not pre_existing.is_queued_for_deletion():
				existing_node = pre_existing
				_spawned_npcs[npc_id] = existing_node
		var is_new_spawn: bool = existing_node == null or not is_instance_valid(existing_node) or existing_node.is_queued_for_deletion()
		if is_new_spawn:
			existing_node = living_npc_scene.instantiate() as CharacterBody2D
			if existing_node == null or not is_instance_of(existing_node, LivingNpcScript):
				continue
			existing_node.name = "LivingNPC_%s" % String(npc_id)
			spawn_parent.add_child(existing_node)
			if bool(st.get("has_live_position", false)):
				existing_node.global_position = st.get("current_position", target_anchor.global_position)
			else:
				existing_node.global_position = target_anchor.global_position
			_spawned_npcs[npc_id] = existing_node
		elif sched_state == NpcManager.ScheduleState.AT_DESTINATION and not bool(st.get("has_live_position", false)):
			existing_node.global_position = target_anchor.global_position

		var desired_facing: StringName = entry.facing if entry.facing != &"" else StringName(target_anchor.get("default_facing"))
		var anchor_roam: Rect2 = target_anchor.get("stroll_bounds") if target_anchor.get("stroll_bounds") is Rect2 else Rect2()
		existing_node.call(
			"apply_schedule_state",
			profile,
			entry,
			_scene_path,
			sched_state,
			resolved_anchor_id,
			target_anchor.global_position,
			desired_facing,
			anchor_roam,
			excluded_zones
		)
	_syncing = false


func get_spawned_living_npcs() -> Array[CharacterBody2D]:
	var alive: Array[CharacterBody2D] = []
	for npc_id in _spawned_npcs.keys():
		var node: CharacterBody2D = _spawned_npcs[npc_id] as CharacterBody2D
		if is_instance_valid(node) and not node.is_queued_for_deletion():
			alive.append(node)
	return alive


func get_anchor(anchor_id: StringName) -> Marker2D:
	return _anchors.get(anchor_id, null) as Marker2D


func _index_anchors(root: Node) -> void:
	_anchors.clear()
	_default_fallback_anchor = null
	_scan_anchors_recursive(root)


func _scan_anchors_recursive(node: Node) -> void:
	if node == null:
		return
	if is_instance_of(node, AnchorScript):
		var marker := node as Marker2D
		var aid: StringName = StringName(marker.get("anchor_id"))
		if aid != &"":
			_anchors[aid] = marker
		if bool(marker.get("is_default_fallback")) and _default_fallback_anchor == null:
			_default_fallback_anchor = marker
	for child in node.get_children():
		_scan_anchors_recursive(child)


func _resolve_target_anchor(entry: NpcScheduleEntry, sched_state: int) -> Marker2D:
	if sched_state == NpcManager.ScheduleState.MOVING_TO_EXIT:
		if entry.portal_anchor_id != &"" and _anchors.has(entry.portal_anchor_id):
			return _anchors[entry.portal_anchor_id] as Marker2D
		if _anchors.has(&"default_portal_exit"):
			return _anchors[&"default_portal_exit"] as Marker2D
		return null

	if entry.anchor_id != &"" and _anchors.has(entry.anchor_id):
		return _anchors[entry.anchor_id] as Marker2D
	if entry.fallback_anchor_id != &"" and _anchors.has(entry.fallback_anchor_id):
		return _anchors[entry.fallback_anchor_id] as Marker2D
	if _anchors.has(&"default_npc_anchor"):
		return _anchors[&"default_npc_anchor"] as Marker2D
	return _default_fallback_anchor


func _on_schedules_updated() -> void:
	sync_scene_npcs()


func _on_npc_schedule_changed(_npc_id: StringName, _state: Dictionary) -> void:
	sync_scene_npcs()

