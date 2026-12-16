class_name InteractionDetector
extends Area2D
## Detects nearby Interactables, selects the single best target, and drives the prompt UI.

const EQUAL_DISTANCE_EPSILON: float = 4.0
const SWITCH_HYSTERESIS: float = 4.0

@export var action_label: String = "E"

@onready var prompt_panel: NinePatchRect = $InteractionPrompt
@onready var prompt_label: Label = $InteractionPrompt/Label

var _actor: Node2D = null
var _overlapping: Array[Interactable] = []
var _current_target: Interactable = null


func _ready() -> void:
	_actor = get_parent() as Node2D
	collision_layer = 0
	collision_mask = 32
	monitoring = true
	monitorable = false

	area_entered.connect(_on_area_entered)
	area_exited.connect(_on_area_exited)

	if prompt_panel != null:
		prompt_panel.top_level = true
		prompt_panel.z_index = 100
		prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		prompt_panel.visible = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_clear_target()


func _physics_process(_delta: float) -> void:
	_refresh_target()


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if not event.is_action_pressed("interact"):
		return
	_refresh_target()
	if _current_target == null:
		return
	var target: Interactable = _current_target
	target.interact(_actor)
	get_viewport().set_input_as_handled()
	_refresh_target()


func get_current_target() -> Interactable:
	return _current_target


func is_interactable_in_range(interactable: Interactable) -> bool:
	if interactable == null or not is_instance_valid(interactable):
		return false
	if _overlapping.has(interactable) or overlaps_area(interactable):
		return true
	return false


func _on_area_entered(area: Area2D) -> void:
	if area is Interactable and not _overlapping.has(area):
		_overlapping.append(area as Interactable)


func _on_area_exited(area: Area2D) -> void:
	if area is Interactable:
		_overlapping.erase(area as Interactable)


func _refresh_target() -> void:
	if get_tree().paused:
		_clear_target()
		return

	var valid_targets: Array[Interactable] = []
	var stale: Array[Interactable] = []
	for item in _overlapping:
		if not is_instance_valid(item):
			stale.append(item)
			continue
		if item.can_interact(_actor):
			valid_targets.append(item)

	for item in stale:
		_overlapping.erase(item)

	if valid_targets.is_empty():
		_clear_target()
		return

	var chosen: Interactable = _select_best_target(valid_targets)
	_current_target = chosen
	_update_prompt(chosen)


func _select_best_target(candidates: Array[Interactable]) -> Interactable:
	var best: Interactable = candidates[0]
	var best_dist: float = global_position.distance_to(best.global_position)

	for i in range(1, candidates.size()):
		var cand: Interactable = candidates[i]
		var cand_dist: float = global_position.distance_to(cand.global_position)
		if absf(cand_dist - best_dist) <= EQUAL_DISTANCE_EPSILON:
			if cand.interaction_priority > best.interaction_priority:
				best = cand
				best_dist = cand_dist
		elif cand_dist < best_dist:
			best = cand
			best_dist = cand_dist

	# Apply hysteresis if current target is still valid in range so overlapping targets do not flicker.
	if _current_target != null and _current_target != best and candidates.has(_current_target):
		var curr_dist: float = global_position.distance_to(_current_target.global_position)
		if absf(best_dist - curr_dist) <= EQUAL_DISTANCE_EPSILON:
			if best.interaction_priority <= _current_target.interaction_priority:
				return _current_target
		elif best.interaction_priority <= _current_target.interaction_priority and best_dist > curr_dist - SWITCH_HYSTERESIS:
			return _current_target

	return best


func _clear_target() -> void:
	_current_target = null
	if prompt_panel != null:
		prompt_panel.visible = false


func _update_prompt(target: Interactable) -> void:
	if prompt_panel == null or prompt_label == null:
		return
	prompt_label.text = "[%s] %s" % [action_label, target.get_prompt_text()]
	var text_size: Vector2 = prompt_label.get_minimum_size()
	var box_size: Vector2 = (text_size + Vector2(10.0, 4.0)).ceil()
	prompt_panel.size = box_size
	prompt_label.position = Vector2.ZERO
	prompt_label.size = box_size
	var anchor: Vector2 = target.get_prompt_global_position()
	prompt_panel.global_position = Vector2(
		roundf(anchor.x - box_size.x * 0.5),
		roundf(anchor.y - box_size.y)
	)
	prompt_panel.visible = true
