class_name SpecialOfferNpc
extends CharacterBody2D
## Dedicated static Special Request NPC ("Pak Danu") placed at Starter Street (Milestone E4).
## Supports direct Jasa Warga Special Requests & turn-ins without schedule, friendship, or reputation overhead.

const DEFAULT_DIALOGUE_PATH: String = "res://dialogues/json/special_danu.json"

@export var npc_id: StringName = &"pak_danu"
@export var display_name: String = "Pak Danu"
@export_file("*.json") var dialogue_path: String = DEFAULT_DIALOGUE_PATH
@export var facing: StringName = &"f":
	set(value):
		facing = _normalize_facing(value)
		_update_idle_animation()

@onready var _sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
@onready var _dialogue: CanvasLayer = get_node_or_null("dialogue") as CanvasLayer


func _ready() -> void:
	add_to_group(&"special_offer_npcs")
	facing = _normalize_facing(facing)
	_update_idle_animation()


func get_npc_id() -> StringName:
	return npc_id


func get_display_name() -> String:
	return display_name if not display_name.is_empty() else String(npc_id).capitalize()


func is_available_for_interaction() -> bool:
	if _dialogue != null and bool(_dialogue.get("d_active")):
		return false
	return true


func face_toward(target_position: Vector2) -> void:
	var delta: Vector2 = target_position - global_position
	if delta.length_squared() <= 0.001:
		return
	if absf(delta.x) >= absf(delta.y):
		facing = &"r" if delta.x >= 0.0 else &"l"
	else:
		facing = &"f" if delta.y >= 0.0 else &"b"


func get_dialogue_request() -> Dictionary:
	if dialogue_path.is_empty():
		return {}
	return {
		"source": dialogue_path,
		"entry_node": &"start",
		"context": {},
	}


func _normalize_facing(dir_val: StringName) -> StringName:
	if dir_val == &"f" or dir_val == &"b" or dir_val == &"l" or dir_val == &"r":
		return dir_val
	return &"f"


func _update_idle_animation() -> void:
	if _sprite == null or _sprite.sprite_frames == null:
		return
	var anim_name: StringName = StringName("idle " + String(facing))
	if _sprite.sprite_frames.has_animation(anim_name):
		if _sprite.animation != anim_name or not _sprite.is_playing():
			_sprite.play(anim_name)

