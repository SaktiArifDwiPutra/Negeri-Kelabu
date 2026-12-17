class_name ServiceDiscoveryTrigger
extends Area2D
## Scene exploration trigger point forwarding qualifying player visits to GameState's ServiceDiscoveryEngine (Milestone A).

@export var trigger_id: StringName = &""
@export var region_id: StringName = &""
@export var trigger_tags: Array[StringName] = []
@export_range(0.0, 10.0, 0.05) var local_chance_multiplier: float = 1.0
## Set >= 0 to override the region's trigger_cooldown_minutes for this specific trigger.
@export var cooldown_override_minutes: int = -1


func _ready() -> void:
	# Detect the player body (physics layer 2) without interfering with InteractionDetector (layer 32).
	collision_layer = 0
	collision_mask = 2
	monitorable = false
	monitoring = true
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node) -> void:
	if not _is_player_body(body):
		return
	var gs: Node = _get_game_state()
	if gs != null and gs.has_method("evaluate_service_trigger"):
		gs.call(
			"evaluate_service_trigger",
			trigger_id,
			region_id,
			trigger_tags,
			local_chance_multiplier,
			cooldown_override_minutes
		)


func _on_body_exited(body: Node) -> void:
	if not _is_player_body(body):
		return
	var gs: Node = _get_game_state()
	if gs != null and gs.has_method("notify_service_trigger_exited"):
		gs.call("notify_service_trigger_exited", trigger_id, region_id)


func _get_game_state() -> Node:
	if get_tree() == null or get_tree().root == null:
		return null
	return get_tree().root.get_node_or_null("GameState")


func _is_player_body(body: Node) -> bool:
	return body != null and (body.is_in_group(&"player") or body.get_script() != null and String(body.get_script().get_global_name()) == "Player")
