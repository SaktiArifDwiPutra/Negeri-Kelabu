class_name PhoneOperatorNpc
extends CharacterBody2D
## Dedicated static Operator NPC ("Bang Hendra") standing at Konter Ponsel Kelabu (Milestone E3).
## Basic interaction and dialogue only; intentionally excludes scheduling, friendship, and reputation.

const DEFAULT_DIALOGUE_PATH: String = "res://dialogues/json/phone_operator_hendra.json"

@export var npc_id: StringName = &"bang_hendra"
@export var display_name: String = "Bang Hendra"
@export_file("*.json") var dialogue_path: String = DEFAULT_DIALOGUE_PATH
@export var facing: StringName = &"f":
	set(value):
		facing = _normalize_facing(value)
		_update_idle_animation()

@onready var _sprite: AnimatedSprite2D = get_node_or_null("AnimatedSprite2D") as AnimatedSprite2D
@onready var _dialogue: CanvasLayer = get_node_or_null("dialogue") as CanvasLayer


func _ready() -> void:
	add_to_group(&"phone_counter_npcs")
	facing = _normalize_facing(facing)
	_update_idle_animation()
	if _dialogue != null:
		if _dialogue.has_signal("choice_selected") and not _dialogue.is_connected("choice_selected", Callable(self, "_on_choice_selected")):
			_dialogue.connect("choice_selected", Callable(self, "_on_choice_selected"))
		if _dialogue.has_signal("conversation_completed") and not _dialogue.is_connected("conversation_completed", Callable(self, "_on_conversation_completed")):
			_dialogue.connect("conversation_completed", Callable(self, "_on_conversation_completed"))


func _exit_tree() -> void:
	if _dialogue != null:
		if _dialogue.has_signal("choice_selected") and _dialogue.is_connected("choice_selected", Callable(self, "_on_choice_selected")):
			_dialogue.disconnect("choice_selected", Callable(self, "_on_choice_selected"))
		if _dialogue.has_signal("conversation_completed") and _dialogue.is_connected("conversation_completed", Callable(self, "_on_conversation_completed")):
			_dialogue.disconnect("conversation_completed", Callable(self, "_on_conversation_completed"))


func get_npc_id() -> StringName:
	return npc_id


func get_display_name() -> String:
	return display_name if not display_name.is_empty() else "Bang Hendra"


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
	var has_voucher: bool = (
		GameState != null
		and GameState.has_method("has_active_access_voucher")
		and bool(GameState.call("has_active_access_voucher", &"vch_lencana_kelabu", &"lencana_kelabu"))
	)
	if not has_voucher:
		return {
			"source": dialogue_path,
			"entry_node": &"start",
			"context": {},
		}

	var f := FileAccess.open(dialogue_path, FileAccess.READ)
	if f == null:
		return {"source": dialogue_path, "entry_node": &"start", "context": {}}
	var parsed: Variant = JSON.parse_string(f.get_as_text())
	if not (parsed is Dictionary):
		return {"source": dialogue_path, "entry_node": &"start", "context": {}}

	var runtime_dict: Dictionary = (parsed as Dictionary).duplicate(true)
	var nodes_dict: Dictionary = runtime_dict.get("nodes", {}) as Dictionary
	var start_node: Dictionary = nodes_dict.get("start", {}) as Dictionary
	var choices: Array = (start_node.get("choices", []) as Array).duplicate(true)
	var price: int = GameState.LENCANA_KELABU_REDEEM_PRICE if GameState != null else 120
	var redeem_choice: Dictionary = {
		"id": "redeem_lencana",
		"label": "Tukar Lencana Kelabu (%d RCH)" % price,
		"next": "redeem_lencana_reply",
		"outcome_id": "redeem_lencana_kelabu",
	}
	var insert_at: int = mini(1, choices.size())
	choices.insert(insert_at, redeem_choice)
	start_node["choices"] = choices
	nodes_dict["start"] = start_node
	nodes_dict["redeem_lencana_reply"] = {
		"type": "automatic",
		"lines": [
			{"name": "Bang Hendra", "text": "Ini Lencana Kelabu-nya!"},
			{"name": "Bang Hendra", "text": "Voucher khususmu sudah dipakai ya."},
		],
	}
	runtime_dict["nodes"] = nodes_dict
	return {
		"source": runtime_dict,
		"entry_node": &"start",
		"context": {},
	}


func _on_choice_selected(_choice_id: StringName, outcome_id: StringName, _node_id: StringName) -> void:
	if outcome_id != &"redeem_lencana_kelabu":
		return
	if GameState == null or not GameState.has_method("redeem_access_voucher"):
		return
	var res: Dictionary = GameState.call("redeem_access_voucher", &"vch_lencana_kelabu", &"lencana_kelabu", npc_id)
	if _dialogue == null or not _dialogue.has_method("override_node_lines"):
		return
	if bool(res.get("ok", false)):
		var price: int = int(res.get("price", GameState.LENCANA_KELABU_REDEEM_PRICE))
		_dialogue.call("override_node_lines", &"redeem_lencana_reply", [
			{"name": "Bang Hendra", "text": "Sip, %d RCH diterima!" % price},
			{"name": "Bang Hendra", "text": "Ini Lencana Kelabu eksklusif buatmu."},
			{"name": "Bang Hendra", "text": "Voucher khususmu sudah terpakai ya."},
		])
	else:
		var reason: String = String(res.get("reason", ""))
		var err_lines: Array[Dictionary] = [{"name": "Bang Hendra", "text": "Maaf, penukaran voucher belum berhasil."}]
		match reason:
			"insufficient_funds":
				err_lines = [
					{"name": "Bang Hendra", "text": "Uangmu masih kurang %d RCH." % int(res.get("price", 120))},
					{"name": "Bang Hendra", "text": "Vouchermu tetap aman kok."},
				]
			"backpack_full":
				err_lines = [
					{"name": "Bang Hendra", "text": "Tas dan Hotbar-mu lagi penuh!"},
					{"name": "Bang Hendra", "text": "Kosongkan satu slot dulu ya."},
				]
			"missing_or_expired_access_voucher":
				err_lines = [
					{"name": "Bang Hendra", "text": "Voucher khususmu sudah terpakai"},
					{"name": "Bang Hendra", "text": "atau masa berlakunya habis."},
				]
		_dialogue.call("override_node_lines", &"redeem_lencana_reply", err_lines)


func _on_conversation_completed(_last_node_id: StringName, selected_outcomes: Array[StringName]) -> void:
	if &"open_phone_counter" in selected_outcomes and GameState != null and GameState.has_method("open_phone_counter_ui"):
		GameState.call("open_phone_counter_ui")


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

