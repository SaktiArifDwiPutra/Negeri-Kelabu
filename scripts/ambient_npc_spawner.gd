class_name AmbientNpcSpawner
extends Node2D
## Per-district Ambient NPC spawner enforcing a configurable population density cap (GOAL 17).

const DEFAULT_NPC_SCENE: PackedScene = preload("res://scenes/ambient_npc.tscn")
const AmbientNpcScript := preload("res://scripts/ambient_npc.gd")
const SpawnPointScript := preload("res://scripts/ambient_npc_spawn_point.gd")

@export var npc_scene: PackedScene = DEFAULT_NPC_SCENE
@export var max_npcs: int = 3
@export var auto_spawn: bool = true
@export var min_spawn_spacing: float = 48.0
## Forbidden areas (doorways, entrance portals, player spawns) that ambient NPCs cannot spawn or walk into.
@export var excluded_zones: Array[Rect2] = []

var _spawned_npcs: Array[Node2D] = []
var _has_spawned: bool = false


func _ready() -> void:
	if auto_spawn:
		call_deferred(&"spawn_npcs")


## Spawns ambient NPCs from child AmbientNpcSpawnPoint nodes up to max_npcs.
func spawn_npcs() -> Array[Node2D]:
	if _has_spawned:
		return get_spawned_npcs()
	_has_spawned = true

	if npc_scene == null or max_npcs <= 0:
		return []

	var spawn_parent: Node = get_parent() if get_parent() != null else self
	var points: Array[Marker2D] = []
	for child in get_children():
		if is_instance_of(child, SpawnPointScript):
			points.append(child as Marker2D)

	for point in points:
		if _spawned_npcs.size() >= max_npcs:
			break
		var pos: Vector2 = point.global_position
		if _is_position_blocked(pos):
			continue
		if _is_too_close_to_existing(pos):
			continue

		var instance := npc_scene.instantiate() as CharacterBody2D
		if instance == null or not is_instance_of(instance, AmbientNpcScript):
			continue

		instance.name = "AmbientNPC_%d" % (_spawned_npcs.size() + 1)
		instance.set("variant_id", point.get("variant_id"))
		instance.set("move_mode", int(point.get("move_mode")))
		instance.set("facing", point.get("initial_facing"))
		instance.set("roam_bounds", point.get("roam_bounds"))
		instance.set("excluded_zones", excluded_zones.duplicate())
		var var_indices: Array = point.get("variation_indices")
		instance.set("variation_indices", var_indices.duplicate())
		spawn_parent.add_child(instance)
		instance.global_position = pos
		_spawned_npcs.append(instance)

	return get_spawned_npcs()


## Removes all spawned NPCs managed by this spawner and resets spawn state.
func clear_spawned_npcs() -> void:
	for npc in _spawned_npcs:
		if is_instance_valid(npc):
			npc.queue_free()
	_spawned_npcs.clear()
	_has_spawned = false


func get_spawned_npcs() -> Array[Node2D]:
	var alive: Array[Node2D] = []
	for npc in _spawned_npcs:
		if is_instance_valid(npc) and not npc.is_queued_for_deletion():
			alive.append(npc)
	_spawned_npcs = alive
	return alive


func get_spawned_count() -> int:
	return get_spawned_npcs().size()


func _is_position_blocked(pos: Vector2) -> bool:
	var sprite_rect := Rect2(pos.x - 6.0, pos.y - 20.0, 12.0, 24.0)
	for zone in excluded_zones:
		if zone.intersects(sprite_rect, true):
			return true
	return false


func _is_too_close_to_existing(pos: Vector2) -> bool:
	if min_spawn_spacing <= 0.0:
		return false
	for npc in _spawned_npcs:
		if is_instance_valid(npc) and npc.global_position.distance_to(pos) < min_spawn_spacing:
			return true
	return false
