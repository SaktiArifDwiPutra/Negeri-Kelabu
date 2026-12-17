class_name ServiceObjectiveInteractable
extends Interactable
## Reusable world-space objective target for Jasa Warga REPAIR_OBJECT and FIND_MISSING requests (Milestone D).

const EngineDef := preload("res://scripts/service_app/service_discovery_engine.gd")

@export var objective_target_id: StringName = &""
@export var required_objective_type: StringName = &"repair_object"
@export var marker_style: StringName = &"wrench" # &"wrench" | &"key" | &"note"
@export var feedback_prefix: String = ""

var _sprite: Sprite2D = null
var _bob_phase: float = 0.0
var _base_sprite_y: float = -4.0


func _ready() -> void:
	super._ready()
	collision_layer = 32
	collision_mask = 0
	monitorable = true
	availability_check = _can_interact_objective
	if not interacted.is_connected(_on_objective_interacted):
		interacted.connect(_on_objective_interacted)

	_ensure_visual()
	if GameState != null and GameState.has_signal("service_state_changed"):
		if not GameState.service_state_changed.is_connected(_refresh_visibility):
			GameState.service_state_changed.connect(_refresh_visibility)
	if GameClock != null and GameClock.has_signal("date_changed"):
		if not GameClock.date_changed.is_connected(_on_date_changed):
			GameClock.date_changed.connect(_on_date_changed)
	_refresh_visibility()


func _process(delta: float) -> void:
	if _sprite == null or not visible:
		return
	_bob_phase += delta * 2.5
	_sprite.position.y = _base_sprite_y + sin(_bob_phase) * 1.1


func _on_date_changed(_day: int, _month: int, _year: int) -> void:
	_refresh_visibility()


func _ensure_visual() -> void:
	if _sprite != null:
		return
	_sprite = Sprite2D.new()
	_sprite.name = "MarkerIcon"
	_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_sprite.position = Vector2(0.0, _base_sprite_y)
	_sprite.texture = _build_marker_texture()
	add_child(_sprite)


func _build_marker_texture() -> ImageTexture:
	var img: Image = Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var outline: Color = Color(0.10, 0.11, 0.15, 1.0)
	if marker_style == &"key":
		var brass: Color = Color(0.92, 0.74, 0.24, 1.0)
		var brass_hi: Color = Color(1.0, 0.90, 0.48, 1.0)
		_fill_rect(img, 3, 5, 5, 5, outline)
		_fill_rect(img, 4, 6, 3, 3, brass)
		img.set_pixel(5, 7, outline)
		img.set_pixel(4, 6, brass_hi)
		_fill_rect(img, 8, 6, 5, 3, outline)
		_fill_rect(img, 8, 7, 4, 1, brass)
		_fill_rect(img, 10, 9, 3, 2, outline)
		img.set_pixel(11, 9, brass)
	elif marker_style == &"note":
		var paper: Color = Color(0.95, 0.91, 0.80, 1.0)
		var ink: Color = Color(0.32, 0.36, 0.48, 1.0)
		_fill_rect(img, 3, 2, 10, 12, outline)
		_fill_rect(img, 4, 3, 8, 10, paper)
		_fill_rect(img, 5, 5, 6, 1, ink)
		_fill_rect(img, 5, 7, 5, 1, ink)
		_fill_rect(img, 5, 9, 4, 1, ink)
	else:
		# Tool / repair badge
		var steel: Color = Color(0.76, 0.80, 0.86, 1.0)
		var warm: Color = Color(0.88, 0.62, 0.24, 1.0)
		_fill_rect(img, 2, 2, 12, 12, outline)
		_fill_rect(img, 3, 3, 10, 10, Color(0.20, 0.24, 0.30, 0.95))
		_fill_rect(img, 5, 4, 6, 3, steel)
		_fill_rect(img, 6, 5, 4, 1, Color(0.20, 0.24, 0.30, 1.0))
		_fill_rect(img, 7, 7, 2, 5, warm)
	return ImageTexture.create_from_image(img)


func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	for py: int in range(y0, y0 + h):
		for px: int in range(x0, x0 + w):
			if px >= 0 and px < img.get_width() and py >= 0 and py < img.get_height():
				img.set_pixel(px, py, col)


func _find_matching_accepted_request() -> Dictionary:
	if GameState == null or objective_target_id.is_empty():
		return {}
	var target_str: String = String(objective_target_id)
	var type_str: String = String(required_objective_type).to_lower()
	var accepted: Array[Dictionary] = GameState.get_service_requests_by_state(EngineDef.STATE_ACCEPTED)
	for rec: Dictionary in accepted:
		if String(rec.get("objective_target_id", "")) != target_str:
			continue
		if not type_str.is_empty() and String(rec.get("objective_type", "")).to_lower() != type_str:
			continue
		var req_qty: int = maxi(1, int(rec.get("objective_quantity", 1)))
		var cur_prog: int = int(rec.get("progress", 0))
		if cur_prog < req_qty:
			return rec
	return {}


func _can_interact_objective() -> bool:
	if SceneTransition != null and SceneTransition.is_transitioning():
		return false
	if GameState == null or GameState.is_modal_open() or get_tree().paused:
		return false
	return not _find_matching_accepted_request().is_empty()


func _refresh_visibility() -> void:
	var active_rec: Dictionary = _find_matching_accepted_request()
	var is_active: bool = not active_rec.is_empty()
	visible = is_active
	enabled = is_active
	if _sprite != null:
		_sprite.visible = is_active


func _on_objective_interacted(_actor: Node2D) -> void:
	attempt_complete_step()


func attempt_complete_step() -> bool:
	if not _can_interact_objective():
		return false
	var rec: Dictionary = _find_matching_accepted_request()
	if rec.is_empty():
		return false
	var instance_id: String = String(rec.get("instance_id", ""))
	var cur_prog: int = int(rec.get("progress", 0))
	var res: Dictionary = GameState.update_service_request_progress(instance_id, cur_prog + 1, false)
	if not bool(res.get("ok", false)):
		return false

	_refresh_visibility()
	var requester_name: String = _resolve_requester_name(StringName(rec.get("requester_npc_id", "")))
	var prefix: String = feedback_prefix.strip_edges()
	if prefix.is_empty():
		prefix = "Barang ditemukan!" if String(required_objective_type).to_lower() == "find_missing" else "Perbaikan selesai!"
	GameState.pickup_feedback.emit("%s Temui %s." % [prefix, requester_name], false)
	return true


func _resolve_requester_name(npc_id: StringName) -> String:
	if NpcManager != null and NpcManager.has_method("get_npc_profile"):
		var prof: Variant = NpcManager.call("get_npc_profile", npc_id)
		if prof != null and not String(prof.get("display_name")).is_empty():
			return String(prof.get("display_name"))
	return String(npc_id).capitalize()

