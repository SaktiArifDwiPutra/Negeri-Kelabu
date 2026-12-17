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

var _pending_redeem_outcomes: Dictionary = {} # StringName (outcome_id) -> Dictionary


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
	_pending_redeem_outcomes.clear()
	if dialogue_path.is_empty():
		return {}
	var redeemable: Array[Dictionary] = _collect_redeemable_exclusive_offers()
	if redeemable.is_empty():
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
	var insert_at: int = mini(1, choices.size())

	if redeemable.size() == 1:
		var single_offer: Dictionary = redeemable[0]
		var target_id: StringName = StringName(single_offer.get("target_id", &""))
		var disp_name: String = String(single_offer.get("display_name", String(target_id).capitalize()))
		var price: int = maxi(0, int(single_offer.get("price", 0)))
		var out_id: String = "redeem_lencana_kelabu" if target_id == &"lencana_kelabu" else "redeem_access::%s" % String(target_id)
		_pending_redeem_outcomes[StringName(out_id)] = single_offer
		choices.insert(insert_at, {
			"id": "redeem_%s" % String(target_id),
			"label": "Tukar %s (%d RCH)" % [disp_name, price],
			"next": "redeem_lencana_reply",
			"outcome_id": out_id,
		})
	else:
		choices.insert(insert_at, {
			"id": "open_exclusive_vouchers",
			"label": "Tukar Voucher Khusus (%d)" % redeemable.size(),
			"next": "exclusive_voucher_menu",
			"outcome_id": "open_exclusive_voucher_menu",
		})
		var menu_choices: Array[Dictionary] = []
		for offer: Dictionary in redeemable:
			var target_id: StringName = StringName(offer.get("target_id", &""))
			var disp_name: String = String(offer.get("display_name", String(target_id).capitalize()))
			var price: int = maxi(0, int(offer.get("price", 0)))
			var out_id: String = "redeem_access::%s" % String(target_id)
			_pending_redeem_outcomes[StringName(out_id)] = offer
			menu_choices.append({
				"id": "redeem_%s" % String(target_id),
				"label": "Tukar %s (%d RCH)" % [disp_name, price],
				"next": "redeem_lencana_reply",
				"outcome_id": out_id,
			})
		menu_choices.append({
			"id": "back_to_start",
			"label": "Kembali",
			"next": "start",
			"outcome_id": "back_from_exclusive_menu",
		})
		nodes_dict["exclusive_voucher_menu"] = {
			"type": "interactive",
			"lines": [
				{"name": "Bang Hendra", "text": "Kamu pegang %d voucher akses aktif." % redeemable.size()},
				{"name": "Bang Hendra", "text": "Mau tukar barang eksklusif yang mana?"},
			],
			"choices": menu_choices,
		}

	start_node["choices"] = choices
	nodes_dict["start"] = start_node
	nodes_dict["redeem_lencana_reply"] = {
		"type": "automatic",
		"lines": [
			{"name": "Bang Hendra", "text": "Ini barang eksklusifnya!"},
			{"name": "Bang Hendra", "text": "Voucher khususmu sudah dipakai ya."},
		],
	}
	runtime_dict["nodes"] = nodes_dict
	return {
		"source": runtime_dict,
		"entry_node": &"start",
		"context": {},
	}


func _collect_redeemable_exclusive_offers() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if GameState == null or not GameState.has_method("get_registered_exclusive_access_offers") or not GameState.has_method("has_active_access_voucher"):
		return out
	var offers: Array = GameState.call("get_registered_exclusive_access_offers") as Array
	for raw_offer: Variant in offers:
		if not (raw_offer is Dictionary):
			continue
		var offer: Dictionary = raw_offer as Dictionary
		if StringName(offer.get("vendor_id", &"")) != npc_id:
			continue
		var target_id: StringName = StringName(offer.get("target_id", &""))
		var voucher_id: StringName = StringName(offer.get("voucher_id", offer.get("required_access_voucher_id", &"")))
		if target_id.is_empty() or voucher_id.is_empty():
			continue
		if bool(GameState.call("has_active_access_voucher", voucher_id, target_id)):
			out.append(offer.duplicate())
	return out


func _on_choice_selected(_choice_id: StringName, outcome_id: StringName, _node_id: StringName) -> void:
	if GameState == null or not GameState.has_method("redeem_access_voucher"):
		return
	var selected_offer: Dictionary = _pending_redeem_outcomes.get(outcome_id, {}) as Dictionary
	if selected_offer.is_empty() and outcome_id == &"redeem_lencana_kelabu":
		selected_offer = GameState.call("get_exclusive_access_offer", &"lencana_kelabu") as Dictionary
	if selected_offer.is_empty():
		return

	var voucher_id: StringName = StringName(selected_offer.get("voucher_id", selected_offer.get("required_access_voucher_id", &"")))
	var target_id: StringName = StringName(selected_offer.get("target_id", &""))
	var disp_name: String = String(selected_offer.get("display_name", String(target_id).capitalize()))
	var res: Dictionary = GameState.call("redeem_access_voucher", voucher_id, target_id, npc_id)
	if _dialogue == null or not _dialogue.has_method("override_node_lines"):
		return
	if bool(res.get("ok", false)):
		var price: int = int(res.get("price", selected_offer.get("price", 0)))
		var ok_lines: Array[Dictionary] = [{"name": "Bang Hendra", "text": "Sip, %d RCH diterima!" % price}]
		for chunk: String in _split_npc_chunks("Ini %s eksklusif buatmu." % disp_name, 44):
			ok_lines.append({"name": "Bang Hendra", "text": chunk})
		ok_lines.append({"name": "Bang Hendra", "text": "Voucher khususmu sudah terpakai ya."})
		_dialogue.call("override_node_lines", &"redeem_lencana_reply", ok_lines)
	else:
		var reason: String = String(res.get("reason", ""))
		var err_lines: Array[Dictionary] = [{"name": "Bang Hendra", "text": "Maaf, penukaran voucher belum berhasil."}]
		match reason:
			"insufficient_funds":
				err_lines = [
					{"name": "Bang Hendra", "text": "Uangmu masih kurang %d RCH." % int(res.get("price", selected_offer.get("price", 0)))},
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
	_pending_redeem_outcomes.clear()
	if &"open_phone_counter" in selected_outcomes and GameState != null and GameState.has_method("open_phone_counter_ui"):
		GameState.call("open_phone_counter_ui")


func _split_npc_chunks(text: String, max_chars: int = 44) -> Array[String]:
	var clean: String = text.strip_edges()
	var out: Array[String] = []
	if clean.is_empty():
		return out
	var words: PackedStringArray = clean.split(" ", false)
	var current: String = ""
	for w: String in words:
		if current.is_empty():
			current = w
		elif current.length() + 1 + w.length() <= max_chars:
			current += " " + w
		else:
			out.append(current)
			current = w
	if not current.is_empty():
		out.append(current)
	return out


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

