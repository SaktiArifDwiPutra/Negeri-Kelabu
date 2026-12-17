extends Control
## Centered Physical Phone Upgrade Counter UI running inside GameState's PhoneCounterHud CanvasLayer (Milestone E3).
## Uses RCH-only sequential purchase and free owned-tier switching APIs from GameState (never discount vouchers).

const NORMAL_TEXT_COLOR: Color = Color(0.12, 0.14, 0.16, 1.0)
const SUBTLE_TEXT_COLOR: Color = Color(0.28, 0.30, 0.34, 1.0)
const SUCCESS_TEXT_COLOR: Color = Color(0.12, 0.44, 0.20, 1.0)
const WARNING_TEXT_COLOR: Color = Color(0.76, 0.12, 0.12, 1.0)
const INFO_TEXT_COLOR: Color = Color(0.12, 0.34, 0.56, 1.0)
const ROW_BG_COLOR: Color = Color(0.92, 0.88, 0.82, 0.92)
const ROW_EQUIPPED_BG_COLOR: Color = Color(0.84, 0.91, 0.82, 0.96)
const DEFAULT_STATUS_TEXT: String = "Beli upgrade pakai RCH (tanpa voucher) atau ganti ponsel milikmu gratis."

var is_open: bool = false
var _owns_tree_pause: bool = false

@onready var _counter_root: Control = $CounterRoot
@onready var _title_label: Label = $CounterRoot/Panel/HeaderRow/TitleLabel
@onready var _balance_label: Label = $CounterRoot/Panel/HeaderRow/BalanceLabel
@onready var _close_button: Button = $CounterRoot/Panel/HeaderRow/CloseButton
@onready var _active_tier_label: Label = $CounterRoot/Panel/InfoBar/ActiveTierLabel
@onready var _tier_vbox: VBoxContainer = $CounterRoot/Panel/ScrollContainer/TierVBox
@onready var _status_label: Label = $CounterRoot/Panel/StatusBar/StatusLabel


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	if _close_button != null:
		_close_button.pressed.connect(close)
		_close_button.add_theme_font_size_override(&"font_size", 6)
	if _title_label != null:
		_title_label.text = "Konter Ponsel Kelabu"
		_title_label.add_theme_font_size_override(&"font_size", 7)
		_title_label.add_theme_color_override(&"font_color", NORMAL_TEXT_COLOR)
	if _balance_label != null:
		_balance_label.add_theme_font_size_override(&"font_size", 7)
		_balance_label.add_theme_color_override(&"font_color", SUCCESS_TEXT_COLOR)
	if _active_tier_label != null:
		_active_tier_label.add_theme_font_size_override(&"font_size", 5)
		_active_tier_label.add_theme_color_override(&"font_color", SUBTLE_TEXT_COLOR)
	if _status_label != null:
		_status_label.add_theme_font_size_override(&"font_size", 5)
	if _tier_vbox != null:
		_tier_vbox.add_theme_constant_override(&"separation", 3)

	is_open = false
	_owns_tree_pause = false
	if _counter_root != null:
		_counter_root.visible = false
	_set_status(DEFAULT_STATUS_TEXT, NORMAL_TEXT_COLOR)


func _exit_tree() -> void:
	_disconnect_game_state_signals()
	if _owns_tree_pause and is_inside_tree() and get_tree() != null:
		_owns_tree_pause = false
		get_tree().paused = false


func _input(event: InputEvent) -> void:
	if not is_open:
		return
	if event.is_action_pressed("ui_cancel"):
		close()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if not is_open:
		return
	if event is InputEventKey or event is InputEventMouseButton or event.is_action("interact") or event.is_action("ui_accept"):
		get_viewport().set_input_as_handled()


func open_counter() -> bool:
	if is_open:
		return false
	if SceneTransition != null and SceneTransition.is_transitioning():
		return false
	if GameState == null or GameState.is_modal_open() or GameState.is_waiter_minigame_active() or get_tree().paused:
		return false

	_owns_tree_pause = true
	get_tree().paused = true
	is_open = true
	_connect_game_state_signals()
	_refresh_all()
	if not GameState.has_real_service_phone():
		_set_status("Belum memiliki ponsel awal Jasa Warga (preview F9 tidak berlaku).", WARNING_TEXT_COLOR)
	else:
		_set_status(DEFAULT_STATUS_TEXT, NORMAL_TEXT_COLOR)

	if _counter_root != null:
		_counter_root.visible = true
	return true


func close() -> void:
	_disconnect_game_state_signals()
	if not is_open:
		if _counter_root != null:
			_counter_root.visible = false
		return

	is_open = false
	if _counter_root != null:
		_counter_root.visible = false
	if _owns_tree_pause and is_inside_tree() and get_tree() != null:
		_owns_tree_pause = false
		get_tree().paused = false


func _connect_game_state_signals() -> void:
	if GameState == null:
		return
	if not GameState.money_changed.is_connected(_on_money_changed):
		GameState.money_changed.connect(_on_money_changed)
	if not GameState.service_state_changed.is_connected(_on_service_state_changed):
		GameState.service_state_changed.connect(_on_service_state_changed)


func _disconnect_game_state_signals() -> void:
	if GameState == null:
		return
	if GameState.money_changed.is_connected(_on_money_changed):
		GameState.money_changed.disconnect(_on_money_changed)
	if GameState.service_state_changed.is_connected(_on_service_state_changed):
		GameState.service_state_changed.disconnect(_on_service_state_changed)


func _on_money_changed(_new_money: int) -> void:
	if is_open:
		_refresh_all()


func _on_service_state_changed() -> void:
	if is_open:
		_refresh_all()


func _refresh_all() -> void:
	_refresh_balance()
	_refresh_active_tier()
	_rebuild_rows()


func _refresh_balance() -> void:
	if _balance_label != null and GameState != null:
		_balance_label.text = "%d RCH" % int(GameState.get_money())


func _refresh_active_tier() -> void:
	if _active_tier_label == null or GameState == null:
		return
	if not GameState.has_real_service_phone():
		_active_tier_label.text = "Status: Belum memiliki ponsel Jasa Warga."
		return
	var eng = GameState.get_service_engine()
	var equipped: PhoneTierData = eng.get_equipped_phone_tier() if eng != null else null
	if equipped != null:
		_active_tier_label.text = "Ponsel Aktif: %s (Tier %d)" % [equipped.display_name, equipped.tier_level]
	else:
		_active_tier_label.text = "Ponsel Aktif: -"


func _rebuild_rows() -> void:
	if _tier_vbox == null:
		return
	for child: Node in _tier_vbox.get_children():
		child.queue_free()

	if GameState == null:
		return
	var tiers: Array[PhoneTierData] = GameState.get_registered_phone_tiers()
	if tiers.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "Tidak ada daftar ponsel terdaftar."
		empty_lbl.add_theme_font_size_override(&"font_size", 5)
		empty_lbl.add_theme_color_override(&"font_color", SUBTLE_TEXT_COLOR)
		_tier_vbox.add_child(empty_lbl)
		return

	var has_real: bool = GameState.has_real_service_phone()
	var eng = GameState.get_service_engine()
	var equipped: PhoneTierData = eng.get_equipped_phone_tier() if (has_real and eng != null) else null
	var equipped_id: StringName = equipped.tier_id if equipped != null else &""

	for tier: PhoneTierData in tiers:
		if tier == null:
			continue
		_tier_vbox.add_child(_build_tier_card(tier, has_real, equipped_id))


func _build_tier_card(tier: PhoneTierData, has_real: bool, equipped_id: StringName) -> Control:
	var is_owned: bool = GameState.is_phone_tier_owned(tier.tier_id)
	var is_equipped: bool = has_real and not equipped_id.is_empty() and tier.tier_id == equipped_id

	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var sb := StyleBoxFlat.new()
	sb.bg_color = ROW_EQUIPPED_BG_COLOR if is_equipped else ROW_BG_COLOR
	sb.content_margin_left = 4
	sb.content_margin_right = 4
	sb.content_margin_top = 3
	sb.content_margin_bottom = 3
	sb.set_corner_radius_all(2)
	card.add_theme_stylebox_override(&"panel", sb)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override(&"separation", 4)
	card.add_child(hbox)

	var info_col := VBoxContainer.new()
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_col.add_theme_constant_override(&"separation", 1)
	hbox.add_child(info_col)

	var name_lbl := Label.new()
	var label_name: String = tier.display_name if not tier.display_name.is_empty() else String(tier.tier_id)
	name_lbl.text = "%s (Tier %d)" % [label_name, tier.tier_level]
	name_lbl.add_theme_font_size_override(&"font_size", 6)
	name_lbl.add_theme_color_override(&"font_color", NORMAL_TEXT_COLOR)
	info_col.add_child(name_lbl)

	var stats_lbl := Label.new()
	stats_lbl.text = _format_tier_summary(tier)
	stats_lbl.add_theme_font_size_override(&"font_size", 5)
	stats_lbl.add_theme_color_override(&"font_color", SUBTLE_TEXT_COLOR)
	stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info_col.add_child(stats_lbl)

	var action_col := VBoxContainer.new()
	action_col.alignment = BoxContainer.ALIGNMENT_CENTER
	action_col.add_theme_constant_override(&"separation", 2)
	hbox.add_child(action_col)

	var badge_lbl := Label.new()
	badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	badge_lbl.add_theme_font_size_override(&"font_size", 5)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(40, 12)
	btn.focus_mode = Control.FOCUS_NONE
	btn.add_theme_font_size_override(&"font_size", 5)
	btn.add_theme_color_override(&"font_disabled_color", Color(0.20, 0.24, 0.26, 0.9))

	if not has_real:
		badge_lbl.text = "Terkunci" if tier.is_starter else "%d RCH" % tier.buy_price
		badge_lbl.add_theme_color_override(&"font_color", SUBTLE_TEXT_COLOR)
		btn.text = "Terkunci"
		btn.disabled = true
	elif is_equipped:
		badge_lbl.text = "Aktif"
		badge_lbl.add_theme_color_override(&"font_color", SUCCESS_TEXT_COLOR)
		btn.text = "Dipakai"
		btn.disabled = true
	elif is_owned:
		badge_lbl.text = "Milik • Gratis"
		badge_lbl.add_theme_color_override(&"font_color", INFO_TEXT_COLOR)
		btn.text = "Pakai"
		btn.pressed.connect(_on_switch_pressed.bind(tier.tier_id))
	elif tier.is_starter:
		badge_lbl.text = "Starter"
		badge_lbl.add_theme_color_override(&"font_color", SUBTLE_TEXT_COLOR)
		btn.text = "Terkunci"
		btn.disabled = true
	else:
		badge_lbl.text = "%d RCH" % tier.buy_price
		badge_lbl.add_theme_color_override(&"font_color", NORMAL_TEXT_COLOR)
		btn.text = "Beli"
		btn.pressed.connect(_on_buy_pressed.bind(tier.tier_id))

	action_col.add_child(badge_lbl)
	action_col.add_child(btn)
	return card


func _format_tier_summary(tier: PhoneTierData) -> String:
	var parts: Array[String] = []
	var pct: int = roundi(tier.discovery_chance_modifier * 100.0)
	if pct > 0:
		parts.append("+%d%% Peluang" % pct)
	if tier.bonus_daily_capacity > 0:
		parts.append("+%d Kapasitas" % tier.bonus_daily_capacity)
	parts.append("Kualitas %d" % tier.max_quality_tier)
	if tier.tier_level == 1:
		parts.append("+Khusus")
	elif tier.tier_level >= 2:
		parts.append("+Komisi Khusus")
	return " • ".join(parts)


func _on_buy_pressed(tier_id: StringName) -> void:
	if not is_open or GameState == null:
		return
	var res: Dictionary = GameState.purchase_phone_tier(tier_id)
	if bool(res.get("ok", false)):
		var disp: String = _get_tier_display_name(tier_id)
		_set_status("%s dibeli (%d RCH) dan langsung dipakai!" % [disp, int(res.get("price", 0))], SUCCESS_TEXT_COLOR)
		_refresh_all()
	else:
		_set_status(_format_error_reason(String(res.get("reason", ""))), WARNING_TEXT_COLOR)


func _on_switch_pressed(tier_id: StringName) -> void:
	if not is_open or GameState == null:
		return
	var res: Dictionary = GameState.switch_owned_phone_tier(tier_id)
	if bool(res.get("ok", false)):
		var disp: String = _get_tier_display_name(tier_id)
		_set_status("Beralih ke %s (Gratis, 0 RCH)." % disp, INFO_TEXT_COLOR)
		_refresh_all()
	else:
		_set_status(_format_error_reason(String(res.get("reason", ""))), WARNING_TEXT_COLOR)


func _get_tier_display_name(tier_id: StringName) -> String:
	if GameState == null:
		return String(tier_id)
	for tier: PhoneTierData in GameState.get_registered_phone_tiers():
		if tier != null and tier.tier_id == tier_id:
			return tier.display_name if not tier.display_name.is_empty() else String(tier_id)
	return String(tier_id)


func _format_error_reason(reason: String) -> String:
	match reason:
		"no_real_phone":
			return "Kamu belum memiliki ponsel awal Jasa Warga."
		"prerequisite_tier_missing":
			return "Beli upgrade tier sebelumnya lebih dulu."
		"insufficient_funds":
			return "RCH tidak cukup untuk upgrade ini."
		"already_owned":
			return "Ponsel ini sudah kamu miliki."
		"cannot_purchase_starter_tier":
			return "Ponsel awal tidak dijual terpisah."
		"tier_not_owned":
			return "Kamu belum memiliki tier ponsel tersebut."
		"tier_not_registered", "invalid_tier_data":
			return "Data ponsel tidak valid."
		_:
			return "Transaksi gagal (%s)." % reason


func _set_status(msg: String, color: Color) -> void:
	if _status_label != null:
		_status_label.text = msg
		_status_label.add_theme_color_override(&"font_color", color)
