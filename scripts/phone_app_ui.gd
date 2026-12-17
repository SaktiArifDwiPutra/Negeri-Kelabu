extends Control
## Centered Phone Shell & Jasa Warga Application UI running inside GameState's PhoneAppHud (Milestone C).

const RewardDef := preload("res://scripts/service_app/service_reward_data.gd")
const CategoryDef := preload("res://scripts/service_app/service_request_category.gd")
const EngineDef := preload("res://scripts/service_app/service_discovery_engine.gd")

const NORMAL_TEXT_COLOR: Color = Color(0.12, 0.14, 0.16, 1.0)
const SUBTLE_TEXT_COLOR: Color = Color(0.28, 0.30, 0.34, 1.0)
const SUCCESS_TEXT_COLOR: Color = Color(0.12, 0.44, 0.20, 1.0)
const WARNING_TEXT_COLOR: Color = Color(0.76, 0.12, 0.12, 1.0)
const AMBER_WARNING_COLOR: Color = Color(0.64, 0.38, 0.04, 1.0)
const INFO_TEXT_COLOR: Color = Color(0.12, 0.34, 0.56, 1.0)
const ROW_BG_COLOR: Color = Color(0.92, 0.88, 0.82, 0.92)
const SPECIAL_REQ_BG: Color = Color(0.95, 0.90, 0.78, 0.96)
const SPECIAL_REQ_BORDER: Color = Color(0.68, 0.46, 0.14, 0.85)
const SPECIAL_REQ_TEXT: Color = Color(0.56, 0.34, 0.06, 1.0)
const SPECIAL_COMM_BG: Color = Color(0.87, 0.90, 0.96, 0.96)
const SPECIAL_COMM_BORDER: Color = Color(0.22, 0.42, 0.68, 0.90)
const TAB_ACTIVE_COLOR: Color = Color(0.84, 0.78, 0.68, 1.0)
const TAB_IDLE_COLOR: Color = Color(0.74, 0.70, 0.64, 0.85)
const DEFAULT_STATUS_TEXT: String = "Pilih tab untuk melihat atau mengelola Jasa Warga."

enum AppTab {
	TERSEDIA,
	AKTIF,
	RIWAYAT,
}

var is_open: bool = false
var _owns_tree_pause: bool = false
var _active_tab: AppTab = AppTab.TERSEDIA

@onready var _app_root: Control = $PhoneAppRoot
@onready var _title_label: Label = $PhoneAppRoot/Panel/HeaderRow/TitleLabel
@onready var _tier_label: Label = $PhoneAppRoot/Panel/HeaderRow/TierLabel
@onready var _close_button: Button = $PhoneAppRoot/Panel/HeaderRow/CloseButton
@onready var _tersedia_btn: Button = $PhoneAppRoot/Panel/TabRow/TersediaBtn
@onready var _aktif_btn: Button = $PhoneAppRoot/Panel/TabRow/AktifBtn
@onready var _riwayat_btn: Button = $PhoneAppRoot/Panel/TabRow/RiwayatBtn
@onready var _info_label: Label = $PhoneAppRoot/Panel/InfoStrip/InfoLabel
@onready var _content_vbox: VBoxContainer = $PhoneAppRoot/Panel/ScrollContainer/ContentVBox
@onready var _status_label: Label = $PhoneAppRoot/Panel/StatusBar/StatusLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _close_button != null:
		_close_button.pressed.connect(close)
	if _tersedia_btn != null:
		_tersedia_btn.pressed.connect(func() -> void: set_active_tab(AppTab.TERSEDIA))
	if _aktif_btn != null:
		_aktif_btn.pressed.connect(func() -> void: set_active_tab(AppTab.AKTIF))
	if _riwayat_btn != null:
		_riwayat_btn.pressed.connect(func() -> void: set_active_tab(AppTab.RIWAYAT))

	is_open = false
	_owns_tree_pause = false
	if _app_root != null:
		_app_root.visible = false
	_set_status(DEFAULT_STATUS_TEXT, NORMAL_TEXT_COLOR)


func _exit_tree() -> void:
	_disconnect_game_state_signals()
	if _owns_tree_pause and is_inside_tree() and get_tree() != null:
		_owns_tree_pause = false
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("ui_cancel") or event.is_action_pressed("phone_app"):
		close()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey or event is InputEventMouseButton or event.is_action("interact") or event.is_action("ui_accept"):
		get_viewport().set_input_as_handled()


func open_phone() -> bool:
	if is_open:
		return false
	if GameState == null or not GameState.has_service_phone():
		return false
	if SceneTransition != null and SceneTransition.is_transitioning():
		return false
	if GameState.is_modal_open() or GameState.is_waiter_minigame_active() or get_tree().paused:
		return false

	_owns_tree_pause = true
	get_tree().paused = true
	is_open = true
	_connect_game_state_signals()
	_active_tab = _pick_initial_tab()
	_refresh_all()
	_set_status(DEFAULT_STATUS_TEXT, NORMAL_TEXT_COLOR)

	if _app_root != null:
		_app_root.visible = true
	return true


func close() -> void:
	_disconnect_game_state_signals()
	if not is_open:
		if _app_root != null:
			_app_root.visible = false
		return

	is_open = false
	if _app_root != null:
		_app_root.visible = false
	if _owns_tree_pause:
		_owns_tree_pause = false
		if is_inside_tree() and get_tree() != null:
			get_tree().paused = false


func set_active_tab(tab: AppTab) -> void:
	_active_tab = tab
	_refresh_all()


func _pick_initial_tab() -> AppTab:
	if not GameState.get_service_requests_by_state(EngineDef.STATE_READY_TO_CLAIM).is_empty():
		return AppTab.AKTIF
	if not GameState.get_service_requests_by_state(EngineDef.STATE_DISCOVERED).is_empty():
		return AppTab.TERSEDIA
	if not GameState.get_service_requests_by_state(EngineDef.STATE_ACCEPTED).is_empty():
		return AppTab.AKTIF
	return AppTab.TERSEDIA


func _connect_game_state_signals() -> void:
	if GameState == null:
		return
	if not GameState.service_state_changed.is_connected(_on_service_data_changed):
		GameState.service_state_changed.connect(_on_service_data_changed)
	if not GameState.service_discounts_changed.is_connected(_on_service_data_changed):
		GameState.service_discounts_changed.connect(_on_service_data_changed)
	if not GameState.service_access_vouchers_changed.is_connected(_on_service_data_changed):
		GameState.service_access_vouchers_changed.connect(_on_service_data_changed)
	if not GameState.inventory_changed.is_connected(_on_service_data_changed):
		GameState.inventory_changed.connect(_on_service_data_changed)
	if not GameState.hotbar_changed.is_connected(_on_service_data_changed):
		GameState.hotbar_changed.connect(_on_service_data_changed)
	if not GameState.money_changed.is_connected(_on_money_changed):
		GameState.money_changed.connect(_on_money_changed)


func _disconnect_game_state_signals() -> void:
	if GameState == null:
		return
	if GameState.service_state_changed.is_connected(_on_service_data_changed):
		GameState.service_state_changed.disconnect(_on_service_data_changed)
	if GameState.service_discounts_changed.is_connected(_on_service_data_changed):
		GameState.service_discounts_changed.disconnect(_on_service_data_changed)
	if GameState.service_access_vouchers_changed.is_connected(_on_service_data_changed):
		GameState.service_access_vouchers_changed.disconnect(_on_service_data_changed)
	if GameState.inventory_changed.is_connected(_on_service_data_changed):
		GameState.inventory_changed.disconnect(_on_service_data_changed)
	if GameState.hotbar_changed.is_connected(_on_service_data_changed):
		GameState.hotbar_changed.disconnect(_on_service_data_changed)
	if GameState.money_changed.is_connected(_on_money_changed):
		GameState.money_changed.disconnect(_on_money_changed)


func _on_service_data_changed() -> void:
	if is_open:
		_refresh_all()


func _on_money_changed(_new_amt: int) -> void:
	if is_open:
		_refresh_all()


func _refresh_all() -> void:
	if GameState == null:
		return
	_refresh_header()
	_refresh_tabs()
	_rebuild_content()


func _refresh_header() -> void:
	if _title_label != null:
		_title_label.text = "Jasa Warga"
	var eng: EngineDef = GameState.get_service_engine()
	var tier: PhoneTierData = eng.get_equipped_phone_tier()
	var is_debug_only: bool = GameState.is_debug_phone_preview_enabled() and not GameState.has_real_service_phone()
	var tier_name: String = tier.display_name if tier != null and not tier.display_name.is_empty() else "Ponsel"
	if _tier_label != null:
		_tier_label.text = ("[%s • F9]" % tier_name) if is_debug_only else ("[%s]" % tier_name)
		_tier_label.add_theme_color_override("font_color", WARNING_TEXT_COLOR if is_debug_only else SUBTLE_TEXT_COLOR)
	_refresh_progression_strip(eng, tier, is_debug_only)


func _refresh_progression_strip(eng: EngineDef, tier: PhoneTierData, is_debug_only: bool) -> void:
	if _info_label == null:
		return
	var reg: ServiceRegionData = _resolve_current_region(eng)
	var reg_part: String = "Dalam Ruangan"
	if reg != null:
		var reg_name: String = reg.display_name if not reg.display_name.is_empty() else String(reg.region_id).capitalize()
		var used: int = eng.get_region_daily_count(reg.region_id)
		var cap: int = eng.get_region_effective_cap(reg.region_id)
		reg_part = "%s %d/%d" % [reg_name, used, cap]

	if is_debug_only:
		_info_label.text = "Preview F9 • %s • Khusus/Komisi: Terkunci" % reg_part
		_info_label.add_theme_color_override("font_color", WARNING_TEXT_COLOR)
		return
	if tier == null or not GameState.has_real_service_phone():
		_info_label.text = "%s • Khusus/Komisi: Terkunci" % reg_part
		_info_label.add_theme_color_override("font_color", SUBTLE_TEXT_COLOR)
		return

	var can_sp_req: bool = tier.allows_category(CategoryDef.Category.SPECIAL_REQUEST)
	var can_sp_comm: bool = tier.tier_level >= EngineDef.COMMISSION_MIN_PHONE_TIER_LEVEL and tier.allows_category(CategoryDef.Category.SPECIAL_COMMISSION)
	if not can_sp_req and not can_sp_comm:
		_info_label.text = "Tier %d • %s • Khusus/Komisi: Terkunci" % [tier.tier_level, reg_part]
		_info_label.add_theme_color_override("font_color", SUBTLE_TEXT_COLOR)
		return

	var sp_req_txt: String = ("Khusus %d/%d" % [eng.get_daily_special_requests_remaining(), EngineDef.MAX_DAILY_SPECIAL_REQUESTS]) if can_sp_req else "Khusus: T1+"
	var sp_comm_txt: String = ("Komisi %d/%d" % [eng.get_daily_special_commissions_remaining(), EngineDef.MAX_DAILY_SPECIAL_COMMISSIONS]) if can_sp_comm else "Komisi: T2"
	_info_label.text = "Tier %d • %s • %s • %s" % [tier.tier_level, reg_part, sp_req_txt, sp_comm_txt]
	_info_label.add_theme_color_override("font_color", NORMAL_TEXT_COLOR)


func _resolve_current_region(eng: EngineDef) -> ServiceRegionData:
	if eng == null or not is_inside_tree() or get_tree() == null or get_tree().current_scene == null:
		return null
	var scene_path: String = String(get_tree().current_scene.scene_file_path)
	if scene_path.is_empty():
		return null
	return eng.get_region_by_scene_path(scene_path)


func _refresh_tabs() -> void:
	var disc_count: int = GameState.get_service_requests_by_state(EngineDef.STATE_DISCOVERED).size()
	var acc_list: Array = GameState.get_service_requests_by_state(EngineDef.STATE_ACCEPTED)
	var ready_list: Array = GameState.get_service_requests_by_state(EngineDef.STATE_READY_TO_CLAIM)
	var active_count: int = acc_list.size() + ready_list.size()
	var history_count: int = _get_history_requests().size() + GameState.get_active_shop_discounts().size() + GameState.get_active_access_vouchers().size()

	_update_tab_button(_tersedia_btn, "Tersedia (%d)" % disc_count, _active_tab == AppTab.TERSEDIA)
	_update_tab_button(_aktif_btn, "Aktif (%d)" % active_count, _active_tab == AppTab.AKTIF)
	_update_tab_button(_riwayat_btn, "Riwayat (%d)" % history_count, _active_tab == AppTab.RIWAYAT)


func _update_tab_button(btn: Button, label_text: String, is_selected: bool) -> void:
	if btn == null:
		return
	btn.text = label_text
	btn.button_pressed = is_selected
	btn.modulate = TAB_ACTIVE_COLOR if is_selected else TAB_IDLE_COLOR


func _rebuild_content() -> void:
	if _content_vbox == null:
		return
	for child: Node in _content_vbox.get_children():
		_content_vbox.remove_child(child)
		child.queue_free()

	match _active_tab:
		AppTab.TERSEDIA:
			_build_tersedia_list()
		AppTab.AKTIF:
			_build_aktif_list()
		AppTab.RIWAYAT:
			_build_riwayat_list()


func _build_tersedia_list() -> void:
	var items: Array = GameState.get_service_requests_by_state(EngineDef.STATE_DISCOVERED)
	if items.is_empty():
		_add_empty_message("Belum ada permintaan baru.\nJelajahi area kota untuk mencari jasa warga.")
		return
	for rec: Dictionary in items:
		_content_vbox.add_child(_create_request_card(rec, AppTab.TERSEDIA))


func _build_aktif_list() -> void:
	var ready_items: Array = GameState.get_service_requests_by_state(EngineDef.STATE_READY_TO_CLAIM)
	var acc_items: Array = GameState.get_service_requests_by_state(EngineDef.STATE_ACCEPTED)
	if ready_items.is_empty() and acc_items.is_empty():
		_add_empty_message("Belum ada permintaan aktif.\nTerima permintaan dari tab Tersedia.")
		return
	for rec: Dictionary in ready_items:
		_content_vbox.add_child(_create_request_card(rec, AppTab.AKTIF))
	for rec: Dictionary in acc_items:
		_content_vbox.add_child(_create_request_card(rec, AppTab.AKTIF))


func _build_riwayat_list() -> void:
	var vouchers: Array = GameState.get_active_shop_discounts()
	var access_vouchers: Array = GameState.get_active_access_vouchers()
	var history: Array = _get_history_requests()
	if vouchers.is_empty() and access_vouchers.is_empty() and history.is_empty():
		_add_empty_message("Belum ada riwayat jasa maupun voucher aktif.")
		return
	if not access_vouchers.is_empty():
		_add_section_heading("Voucher Khusus Aktif (%d)" % access_vouchers.size())
		for av: Dictionary in access_vouchers:
			_content_vbox.add_child(_create_access_voucher_card(av))
	if not vouchers.is_empty():
		_add_section_heading("Voucher Diskon Aktif (%d)" % vouchers.size())
		for v: Dictionary in vouchers:
			_content_vbox.add_child(_create_voucher_card(v))
	if not history.is_empty():
		_add_section_heading("Riwayat Permintaan (%d)" % history.size())
		for i: int in range(history.size() - 1, -1, -1):
			_content_vbox.add_child(_create_request_card(history[i], AppTab.RIWAYAT))


func _get_history_requests() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for rec: Dictionary in GameState.get_service_requests_by_state(""):
		var st: String = String(rec.get("state", ""))
		if st in [EngineDef.STATE_COMPLETED, EngineDef.STATE_EXPIRED, EngineDef.STATE_REJECTED, EngineDef.STATE_CANCELLED]:
			out.append(rec)
	return out


func _add_section_heading(text_val: String) -> void:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.add_theme_font_size_override("font_size", 6)
	lbl.add_theme_color_override("font_color", NORMAL_TEXT_COLOR)
	_content_vbox.add_child(lbl)


func _add_empty_message(text_val: String) -> void:
	var lbl := Label.new()
	lbl.text = text_val
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.add_theme_color_override("font_color", SUBTLE_TEXT_COLOR)
	_content_vbox.add_child(lbl)


func _create_request_card(rec: Dictionary, tab: AppTab) -> Control:
	var instance_id: String = String(rec.get("instance_id", ""))
	var st: String = String(rec.get("state", ""))
	var cat_val: int = int(rec.get("category", 0))

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = ROW_BG_COLOR
	if cat_val == CategoryDef.Category.SPECIAL_REQUEST:
		style.bg_color = SPECIAL_REQ_BG
		style.border_color = SPECIAL_REQ_BORDER
		style.set_border_width_all(1)
	elif cat_val == CategoryDef.Category.SPECIAL_COMMISSION:
		style.bg_color = SPECIAL_COMM_BG
		style.border_color = SPECIAL_COMM_BORDER
		style.set_border_width_all(1)
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	card.add_theme_stylebox_override("panel", style)

	var vbox := VBoxContainer.new()
	vbox.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vbox.add_theme_constant_override("separation", 1)
	card.add_child(vbox)

	# Title + Category/State row
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 4)
	vbox.add_child(top_row)

	var title_lbl := Label.new()
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var req_title: String = String(rec.get("title", ""))
	title_lbl.text = req_title if not req_title.is_empty() else String(rec.get("request_id", "Permintaan"))
	title_lbl.add_theme_font_size_override("font_size", 6)
	title_lbl.add_theme_color_override("font_color", NORMAL_TEXT_COLOR)
	top_row.add_child(title_lbl)

	var badge_lbl := Label.new()
	badge_lbl.text = _format_state_or_category(rec, st, tab)
	badge_lbl.add_theme_font_size_override("font_size", 5)
	badge_lbl.add_theme_color_override("font_color", _get_badge_color(cat_val, st, tab))
	top_row.add_child(badge_lbl)

	# Meta line: NPC + Expiry + Objective
	var meta_lbl := Label.new()
	meta_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	meta_lbl.text = _format_request_meta(rec, tab)
	meta_lbl.add_theme_font_size_override("font_size", 5)
	meta_lbl.add_theme_color_override("font_color", _get_meta_expiry_color(rec, tab))
	vbox.add_child(meta_lbl)

	# Rewards summary line
	var rewards_str: String = _format_rewards_summary(rec.get("rewards", []))
	if not rewards_str.is_empty():
		var rw_lbl := Label.new()
		rw_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		rw_lbl.text = "Hadiah: %s" % rewards_str
		rw_lbl.add_theme_font_size_override("font_size", 5)
		rw_lbl.add_theme_color_override("font_color", INFO_TEXT_COLOR)
		vbox.add_child(rw_lbl)

	# Action buttons for Tersedia and Aktif
	if tab == AppTab.TERSEDIA:
		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 4)
		btn_row.alignment = BoxContainer.ALIGNMENT_END
		vbox.add_child(btn_row)

		var accept_btn := _make_action_button("Terima", "Accept_%s" % instance_id)
		accept_btn.pressed.connect(_on_accept_pressed.bind(instance_id))
		btn_row.add_child(accept_btn)

		var reject_btn := _make_action_button("Tolak", "Reject_%s" % instance_id)
		reject_btn.pressed.connect(_on_reject_pressed.bind(instance_id))
		btn_row.add_child(reject_btn)
	elif tab == AppTab.AKTIF:
		var btn_row := HBoxContainer.new()
		btn_row.add_theme_constant_override("separation", 4)
		btn_row.alignment = BoxContainer.ALIGNMENT_END
		vbox.add_child(btn_row)

		if st == EngineDef.STATE_READY_TO_CLAIM:
			var claim_btn := _make_action_button("Klaim", "Claim_%s" % instance_id)
			claim_btn.pressed.connect(_on_claim_pressed.bind(instance_id))
			btn_row.add_child(claim_btn)

		var cancel_btn := _make_action_button("Batal", "Cancel_%s" % instance_id)
		cancel_btn.pressed.connect(_on_cancel_pressed.bind(instance_id))
		btn_row.add_child(cancel_btn)

	return card


func _create_voucher_card(v: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = ROW_BG_COLOR
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	card.add_theme_stylebox_override("panel", style)

	var lbl := Label.new()
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var shop_name: String = String(v.get("shop_id", "")).capitalize()
	var target_cat: int = int(v.get("target_category", -1))
	var cat_suffix: String = (" [%s]" % _item_category_label(target_cat)) if target_cat >= 0 else ""
	var pct_int: int = roundi(float(v.get("discount_percent", 0.0)) * 100.0)
	var is_unlim: bool = bool(v.get("unlimited_uses", false))
	var uses_txt: String = "Tanpa batas" if is_unlim else "Sisa %dx" % int(v.get("remaining_uses", 0))
	var exp_day: int = int(v.get("expires_day_index", -1))
	var exp_txt: String = ("s.d. Hari %d" % exp_day) if exp_day > 0 else "Tanpa kedaluwarsa"
	lbl.text = "%s%s — Diskon %d%% (%s • %s)" % [shop_name, cat_suffix, pct_int, uses_txt, exp_txt]
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.add_theme_color_override("font_color", INFO_TEXT_COLOR)
	card.add_child(lbl)
	return card


func _create_access_voucher_card(av: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var style := StyleBoxFlat.new()
	style.bg_color = ROW_BG_COLOR
	style.content_margin_left = 4
	style.content_margin_right = 4
	style.content_margin_top = 3
	style.content_margin_bottom = 3
	card.add_theme_stylebox_override("panel", style)

	var lbl := Label.new()
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var target_name: String = _resolve_exclusive_target_name(StringName(av.get("target_id", "")))
	var exp_day: int = int(av.get("expires_day_index", -1))
	var exp_txt: String = ("s.d. Hari %d" % exp_day) if exp_day > 0 else "Tanpa kedaluwarsa"
	var uses_rem: int = int(av.get("uses_remaining", 0))
	lbl.text = "Akses Eksklusif: %s (Bang Hendra • Sisa %dx • %s)" % [target_name, uses_rem, exp_txt]
	lbl.add_theme_font_size_override("font_size", 5)
	lbl.add_theme_color_override("font_color", SUCCESS_TEXT_COLOR)
	card.add_child(lbl)
	return card


func _make_action_button(label_text: String, btn_name: String) -> Button:
	var btn := Button.new()
	btn.name = btn_name
	btn.text = label_text
	btn.focus_mode = Control.FOCUS_NONE
	btn.custom_minimum_size = Vector2(36, 13)
	btn.add_theme_font_size_override("font_size", 5)
	return btn


func _format_state_or_category(rec: Dictionary, st: String, tab: AppTab) -> String:
	var cat_val: int = int(rec.get("category", 0))
	if tab == AppTab.TERSEDIA:
		return _category_name(cat_val)
	var state_label: String = st.capitalize()
	match st:
		EngineDef.STATE_READY_TO_CLAIM:
			state_label = "Siap Klaim"
		EngineDef.STATE_ACCEPTED:
			state_label = "Aktif"
		EngineDef.STATE_COMPLETED:
			state_label = "Selesai"
		EngineDef.STATE_EXPIRED:
			state_label = "Kedaluwarsa"
		EngineDef.STATE_REJECTED:
			state_label = "Ditolak"
		EngineDef.STATE_CANCELLED:
			state_label = "Dibatalkan"
	if CategoryDef.is_special_category(cat_val):
		return "%s • %s" % [_category_name(cat_val), state_label]
	return state_label


func _get_badge_color(cat_val: int, st: String, tab: AppTab) -> Color:
	if tab == AppTab.TERSEDIA:
		if cat_val == CategoryDef.Category.SPECIAL_REQUEST:
			return SPECIAL_REQ_TEXT
		if cat_val == CategoryDef.Category.SPECIAL_COMMISSION:
			return INFO_TEXT_COLOR
		return SUBTLE_TEXT_COLOR
	return _get_state_color(st)


func _get_meta_expiry_color(rec: Dictionary, tab: AppTab) -> Color:
	if tab == AppTab.RIWAYAT:
		return SUBTLE_TEXT_COLOR
	var exp_day: int = int(rec.get("expires_day_index", -1))
	if exp_day <= 0 or GameState == null:
		return SUBTLE_TEXT_COLOR
	var rem_days: int = exp_day - GameState.get_current_day_index()
	if rem_days <= 0:
		return WARNING_TEXT_COLOR
	if rem_days == 1:
		return AMBER_WARNING_COLOR
	return SUBTLE_TEXT_COLOR


func _format_expiry_label(exp_day: int, tab: AppTab) -> String:
	if exp_day <= 0:
		return "Tanpa batas"
	if tab == AppTab.RIWAYAT or GameState == null:
		return "Batas Hari %d" % exp_day
	var rem_days: int = exp_day - GameState.get_current_day_index()
	if rem_days <= 0:
		return "Berakhir Hari Ini (H%d)" % exp_day
	if rem_days == 1:
		return "Besok (Batas H%d)" % exp_day
	return "Sisa %d hr (H%d)" % [rem_days, exp_day]


func _get_state_color(st: String) -> Color:
	match st:
		EngineDef.STATE_READY_TO_CLAIM, EngineDef.STATE_COMPLETED:
			return SUCCESS_TEXT_COLOR
		EngineDef.STATE_EXPIRED, EngineDef.STATE_REJECTED, EngineDef.STATE_CANCELLED:
			return WARNING_TEXT_COLOR
		_:
			return INFO_TEXT_COLOR


func _format_request_meta(rec: Dictionary, tab: AppTab) -> String:
	var npc_id: StringName = StringName(rec.get("requester_npc_id", ""))
	var npc_name: String = String(npc_id).capitalize()
	if NpcManager != null:
		if NpcManager.has_method("get_npc_display_name"):
			var mgr_name: String = String(NpcManager.call("get_npc_display_name", npc_id))
			if not mgr_name.is_empty():
				npc_name = mgr_name
		elif NpcManager.has_method("get_npc_profile"):
			var prof: Variant = NpcManager.call("get_npc_profile", npc_id)
			if prof != null and not String(prof.get("display_name")).is_empty():
				npc_name = String(prof.get("display_name"))

	var exp_day: int = int(rec.get("expires_day_index", -1))
	var exp_txt: String = _format_expiry_label(exp_day, tab)

	if tab == AppTab.AKTIF:
		var st: String = String(rec.get("state", ""))
		var instance_id: String = String(rec.get("instance_id", ""))
		var eval_res: Dictionary = GameState.evaluate_service_request_objective(instance_id, true)
		var prog: int = int(eval_res.get("progress", rec.get("progress", 0)))
		var req_qty: int = maxi(1, int(eval_res.get("required", rec.get("objective_quantity", 1))))
		var status_hint: String = "Siap diklaim" if st == EngineDef.STATE_READY_TO_CLAIM else ("Siap diserahkan ke warga" if bool(eval_res.get("ok", false)) else _reason_label_id(String(eval_res.get("reason", ""))))
		return "%s • Progres %d/%d (%s) • %s" % [npc_name, prog, req_qty, status_hint, exp_txt]

	var desc: String = String(rec.get("description", ""))
	if desc.is_empty():
		return "%s • %s" % [npc_name, exp_txt]
	return "%s • %s — %s" % [npc_name, exp_txt, desc]


func _reason_label_id(reason: String) -> String:
	match reason:
		"npc_not_in_designated_location":
			return "Temui di lokasi tugas"
		"npc_off_scene":
			return "Warga sedang tidak tersedia"
		"insufficient_objective_items":
			return "Bawa barang ke warga"
		"objective_incomplete":
			return "Belum selesai"
		_:
			return "Berlangsung"


func _format_rewards_summary(rewards_arr: Array) -> String:
	var parts: Array[String] = []
	for entry: Variant in rewards_arr:
		if not (entry is Dictionary):
			continue
		var r: Dictionary = entry as Dictionary
		var r_type: int = int(r.get("reward_type", -1))
		match r_type:
			RewardDef.RewardType.MONEY:
				var amt: int = int(r.get("amount", 0))
				if amt > 0:
					parts.append("%d %s" % [amt, GameState.CURRENCY_SYMBOL])
			RewardDef.RewardType.ITEM, RewardDef.RewardType.FOOD:
				var item_id: StringName = StringName(r.get("item_id", ""))
				var qty: int = int(r.get("item_quantity", 1))
				var item_res: ItemData = GameState.resolve_item(item_id)
				var item_label: String = item_res.display_name if item_res != null and not item_res.display_name.is_empty() else String(item_id).capitalize()
				parts.append("%s x%d" % [item_label, qty])
			RewardDef.RewardType.SHOP_DISCOUNT:
				var pct_int: int = roundi(float(r.get("discount_percent", 0.0)) * 100.0)
				var shop_name: String = String(r.get("discount_target_shop_id", "")).capitalize()
				var target_cat: int = int(r.get("discount_target_category", -1))
				if target_cat >= 0:
					parts.append("Diskon %d%% (%s [%s])" % [pct_int, shop_name, _item_category_label(target_cat)])
				else:
					parts.append("Diskon %d%% (%s)" % [pct_int, shop_name])
			RewardDef.RewardType.ACCESS_VOUCHER:
				var av_target: String = _resolve_exclusive_target_name(StringName(r.get("access_target_id", "")))
				parts.append("Voucher Akses (%s)" % av_target)
	return ", ".join(parts)


func _resolve_exclusive_target_name(target_id: StringName) -> String:
	if target_id.is_empty():
		return "Eksklusif"
	if GameState != null:
		if GameState.has_method("get_exclusive_access_offer"):
			var offer: Dictionary = GameState.call("get_exclusive_access_offer", target_id) as Dictionary
			var offer_name: String = String(offer.get("display_name", "")).strip_edges()
			if not offer_name.is_empty():
				return offer_name
		var item_res: ItemData = GameState.resolve_item(target_id)
		if item_res != null and not item_res.display_name.is_empty():
			return item_res.display_name
	return String(target_id).capitalize()


func _item_category_label(cat_id: int) -> String:
	match cat_id:
		ItemData.Category.FOOD:
			return "Makanan"
		ItemData.Category.GIFT:
			return "Hadiah"
		ItemData.Category.CLOTHING:
			return "Pakaian"
		ItemData.Category.KEY:
			return "Kunci"
		ItemData.Category.MATERIAL:
			return "Bahan"
	return "Kategori"


func _category_name(cat_val: int) -> String:
	match cat_val:
		CategoryDef.Category.PURCHASE_GOODS:
			return "Belanja"
		CategoryDef.Category.REPAIR_OBJECT:
			return "Perbaikan"
		CategoryDef.Category.FIND_MISSING:
			return "Cari Barang"
		CategoryDef.Category.DELIVER_ITEM:
			return "Antar"
		CategoryDef.Category.PERSONAL_ERRAND:
			return "Bantuan"
		CategoryDef.Category.SPECIAL_REQUEST:
			return "Khusus"
		CategoryDef.Category.SPECIAL_COMMISSION:
			return "Komisi Khusus"
	return "Jasa"


func _on_accept_pressed(instance_id: String) -> void:
	var res: Dictionary = GameState.accept_service_request(instance_id)
	if bool(res.get("ok", false)):
		_set_status("Permintaan diterima.", SUCCESS_TEXT_COLOR)
	else:
		_set_status("Gagal menerima permintaan.", WARNING_TEXT_COLOR)
	_refresh_all()


func _on_reject_pressed(instance_id: String) -> void:
	var res: Dictionary = GameState.reject_service_request(instance_id)
	if bool(res.get("ok", false)):
		_set_status("Permintaan ditolak.", SUBTLE_TEXT_COLOR)
	else:
		_set_status("Gagal menolak permintaan.", WARNING_TEXT_COLOR)
	_refresh_all()


func _on_claim_pressed(instance_id: String) -> void:
	var res: Dictionary = GameState.claim_service_request_rewards(instance_id)
	if bool(res.get("ok", false)):
		_set_status("Hadiah berhasil diklaim!", SUCCESS_TEXT_COLOR)
	elif String(res.get("reason", "")) == "backpack_full":
		_set_status("Tas & Hotbar penuh! Sisakan ruang untuk klaim.", WARNING_TEXT_COLOR)
	else:
		_set_status("Klaim hadiah gagal (%s)." % String(res.get("reason", "")), WARNING_TEXT_COLOR)
	_refresh_all()


func _on_cancel_pressed(instance_id: String) -> void:
	var res: Dictionary = GameState.cancel_service_request(instance_id)
	if bool(res.get("ok", false)):
		_set_status("Permintaan dibatalkan.", SUBTLE_TEXT_COLOR)
	else:
		_set_status("Gagal membatalkan permintaan.", WARNING_TEXT_COLOR)
	_refresh_all()


func _set_status(msg: String, color: Color) -> void:
	if _status_label != null:
		_status_label.text = msg
		_status_label.add_theme_color_override("font_color", color)
