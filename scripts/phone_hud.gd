class_name PhoneHud
extends CanvasLayer
## Persistent bottom-left Phone access HUD & non-blocking Jasa Warga discovery toast (Milestone C).

const CategoryDef := preload("res://scripts/service_app/service_request_category.gd")
const TOAST_DURATION_SEC: float = 3.2
const TOAST_NORMAL_COLOR: Color = Color(0.12, 0.14, 0.16, 1.0)
const TOAST_ACCENT_COLOR: Color = Color(0.10, 0.36, 0.52, 1.0)
const TOAST_SPECIAL_COLOR: Color = Color(0.56, 0.34, 0.06, 1.0)
const TOAST_COMMISSION_COLOR: Color = Color(0.10, 0.34, 0.62, 1.0)
const BADGE_ALERT_COLOR: Color = Color(0.76862746, 0.21960784, 0.19607843, 1.0)
const BADGE_READY_COLOR: Color = Color(0.12, 0.44, 0.20, 1.0)
const DEBUG_BTN_TEXT_COLOR: Color = Color(0.76, 0.12, 0.12, 1.0)

@onready var _root_ctrl: Control = $PhoneHudRoot
@onready var _phone_panel: NinePatchRect = $PhoneHudRoot/PhonePanel
@onready var _phone_button: Button = $PhoneHudRoot/PhonePanel/PhoneButton
@onready var _badge_rect: ColorRect = $PhoneHudRoot/PhonePanel/BadgeRect
@onready var _badge_label: Label = $PhoneHudRoot/PhonePanel/BadgeRect/BadgeLabel
@onready var _discovery_toast: NinePatchRect = $PhoneHudRoot/DiscoveryToast
@onready var _toast_label: Label = $PhoneHudRoot/DiscoveryToast/ToastLabel
@onready var _toast_timer: Timer = $ToastTimer


func _ready() -> void:
	layer = 2
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_to_group(&"gameplay_hud")

	if _root_ctrl != null:
		_root_ctrl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _phone_panel != null:
		_phone_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	if _phone_button != null:
		_phone_button.focus_mode = Control.FOCUS_NONE
		_phone_button.pressed.connect(_on_phone_button_pressed)
	if _discovery_toast != null:
		_discovery_toast.visible = false
	if _toast_timer != null:
		_toast_timer.one_shot = true
		_toast_timer.wait_time = TOAST_DURATION_SEC
		_toast_timer.timeout.connect(_on_toast_timeout)

	if _toast_label != null:
		_toast_label.clip_text = true
		_toast_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	if GameState != null:
		GameState.service_request_discovered.connect(_on_service_request_discovered)
		GameState.service_state_changed.connect(_on_service_state_changed)
		GameState.service_request_ready.connect(_on_service_request_ready)
		GameState.service_request_completed.connect(_on_service_request_completed)
		GameState.service_daily_reset.connect(_on_service_daily_reset)

	_refresh_debug_cue()
	_refresh_badge()
	_sync_visibility()


func _exit_tree() -> void:
	if GameState == null:
		return
	if GameState.service_request_discovered.is_connected(_on_service_request_discovered):
		GameState.service_request_discovered.disconnect(_on_service_request_discovered)
	if GameState.service_state_changed.is_connected(_on_service_state_changed):
		GameState.service_state_changed.disconnect(_on_service_state_changed)
	if GameState.service_request_ready.is_connected(_on_service_request_ready):
		GameState.service_request_ready.disconnect(_on_service_request_ready)
	if GameState.service_request_completed.is_connected(_on_service_request_completed):
		GameState.service_request_completed.disconnect(_on_service_request_completed)
	if GameState.service_daily_reset.is_connected(_on_service_daily_reset):
		GameState.service_daily_reset.disconnect(_on_service_daily_reset)


func _process(_delta: float) -> void:
	_sync_visibility()


func _input(event: InputEvent) -> void:
	if OS.is_debug_build() and event.is_action_pressed("debug_phone_preview"):
		if GameState != null:
			GameState.toggle_debug_phone_preview()
		get_viewport().set_input_as_handled()
		return
	if not event.is_action_pressed("phone_app"):
		return
	if GameState == null or not GameState.has_service_phone():
		return
	if GameState.is_phone_open():
		GameState.close_phone_ui()
		get_viewport().set_input_as_handled()
		return
	if _can_toggle_open():
		if GameState.open_phone_ui():
			get_viewport().set_input_as_handled()


func should_be_visible() -> bool:
	if not is_inside_tree() or get_tree() == null:
		return false
	if GameState == null or not GameState.has_service_phone():
		return false
	if get_tree().paused:
		return false
	if GameState.is_modal_open() or GameState.is_waiter_minigame_active():
		return false
	if SceneTransition != null and SceneTransition.is_transitioning():
		return false
	return true


func get_unread_count() -> int:
	if GameState == null or not GameState.has_service_phone():
		return 0
	var discovered: Array = GameState.get_service_requests_by_state(ServiceDiscoveryEngine.STATE_DISCOVERED)
	var ready_list: Array = GameState.get_service_requests_by_state(ServiceDiscoveryEngine.STATE_READY_TO_CLAIM)
	return discovered.size() + ready_list.size()


func _can_toggle_open() -> bool:
	return visible and should_be_visible()


func _sync_visibility() -> void:
	var target_visible: bool = should_be_visible()
	if visible != target_visible:
		visible = target_visible
	_refresh_debug_cue()
	if not visible and _discovery_toast != null and _discovery_toast.visible:
		_discovery_toast.visible = false
		if _toast_timer != null:
			_toast_timer.stop()


func _on_phone_button_pressed() -> void:
	if not _can_toggle_open():
		return
	GameState.open_phone_ui()


func _on_service_request_discovered(record: Dictionary) -> void:
	_refresh_badge()
	var title: String = String(record.get("title", ""))
	if title.is_empty():
		title = String(record.get("request_id", "Permintaan Baru"))
	var cat_val: int = int(record.get("category", 0))
	var clean_title: String = title
	if cat_val == CategoryDef.Category.SPECIAL_COMMISSION:
		if clean_title.begins_with("Komisi: "):
			clean_title = clean_title.substr(8).strip_edges()
		_show_toast("Komisi Khusus: %s" % clean_title, true, TOAST_COMMISSION_COLOR)
	elif cat_val == CategoryDef.Category.SPECIAL_REQUEST:
		if clean_title.begins_with("Khusus: "):
			clean_title = clean_title.substr(8).strip_edges()
		_show_toast("Jasa Khusus: %s" % clean_title, true, TOAST_SPECIAL_COLOR)
	else:
		_show_toast("Info Jasa: %s" % title, true, TOAST_ACCENT_COLOR)


func _on_service_state_changed() -> void:
	_refresh_debug_cue()
	_refresh_badge()
	_sync_visibility()


func _on_service_request_ready(_record: Dictionary) -> void:
	_refresh_badge()


func _on_service_request_completed(_record: Dictionary, _claim_res: Dictionary) -> void:
	_refresh_badge()


func _on_service_daily_reset(_day_idx: int) -> void:
	_refresh_badge()


func _refresh_debug_cue() -> void:
	if _phone_button == null or GameState == null:
		return
	var is_debug_only: bool = GameState.is_debug_phone_preview_enabled() and not GameState.has_real_service_phone()
	_phone_button.text = "Ponsel* [P]" if is_debug_only else "Ponsel [P]"
	if is_debug_only:
		_phone_button.add_theme_color_override("font_color", DEBUG_BTN_TEXT_COLOR)
	else:
		_phone_button.remove_theme_color_override("font_color")


func _refresh_badge() -> void:
	var count: int = get_unread_count()
	if _badge_rect != null:
		_badge_rect.visible = count > 0
		if count > 0 and GameState != null:
			var has_ready: bool = not GameState.get_service_requests_by_state(ServiceDiscoveryEngine.STATE_READY_TO_CLAIM).is_empty()
			_badge_rect.color = BADGE_READY_COLOR if has_ready else BADGE_ALERT_COLOR
	if _badge_label != null:
		_badge_label.text = str(mini(99, count))


func _show_toast(message: String, accent: bool, accent_color_override: Color = TOAST_ACCENT_COLOR) -> void:
	if _discovery_toast == null or _toast_label == null or not should_be_visible():
		return
	_toast_label.text = message
	_toast_label.add_theme_color_override("font_color", accent_color_override if accent else TOAST_NORMAL_COLOR)
	_discovery_toast.visible = true
	if _toast_timer != null:
		_toast_timer.start(TOAST_DURATION_SEC)


func _on_toast_timeout() -> void:
	if _discovery_toast != null:
		_discovery_toast.visible = false
