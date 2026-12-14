class_name WaiterMinigameScene
extends Node2D
## Self-contained real-time Restaurant Waiter minigame (GOAL 15) integrated with GOAL 14 shift completion.

const SHIFT_DURATION_SECONDS: float = 90.0
const COOK_DURATION_SECONDS: float = 2.8
const CUSTOMER_PATIENCE_SECONDS: float = 28.0
const ARRIVAL_INTERVAL_MIN: float = 4.5
const ARRIVAL_INTERVAL_MAX: float = 7.0
const ARRIVAL_CUTOFF_SECONDS: float = 16.0
const MAX_SIMULTANEOUS_CUSTOMERS: int = 3

const POINTS_PER_DELIVERY: int = 100
const MAX_SPEED_BONUS_POINTS: int = 20
const WALKOUT_SCORE_PENALTY: int = 25

const THRESHOLD_FULL_PAY: int = 75
const THRESHOLD_REDUCED_PAY: int = 45
const THRESHOLD_NO_PAY: int = 25
const THRESHOLD_WARNING: int = 10

const MENU_ITEMS: Array[Dictionary] = [
	{"id": &"nasi_goreng", "name": "Nasi Goreng", "atlas": Vector2i(4, 2)},
	{"id": &"mie_goreng", "name": "Mie Goreng", "atlas": Vector2i(5, 2)},
	{"id": &"soto_ayam", "name": "Soto Ayam", "atlas": Vector2i(6, 2)},
	{"id": &"es_teh", "name": "Es Teh", "atlas": Vector2i(7, 2)},
]

@export var room_bounds: Rect2i = Rect2i(-32, 0, 352, 224)
@export var time_mode: GameClock.TimeMode = GameClock.TimeMode.INDOOR

var time_remaining: float = SHIFT_DURATION_SECONDS
var shift_finished: bool = false
var _owns_summary_pause: bool = false
var _continue_submitted: bool = false

var total_orders_generated: int = 0
var served_count: int = 0
var missed_count: int = 0
var raw_score: int = 0
var _arrival_timer: float = 0.5
var _customer_variant_counter: int = 0

var pending_orders: Array[Dictionary] = []
var cooking_orders: Array[Dictionary] = []
var ready_dishes: Array[Dictionary] = []
var carried_dish: Dictionary = {}

var _tables: Array[WaiterTable] = []
var _pass_station: WaiterStation = null
var _trash_station: WaiterStation = null
var _computed_outcome: GameState.ShiftOutcome = GameState.ShiftOutcome.NO_PAY
var _computed_performance_pct: int = 0

@onready var _timer_label: Label = $WaiterHud/TopBar/TimerLabel
@onready var _score_label: Label = $WaiterHud/TopBar/ScoreLabel
@onready var _queue_label: Label = $WaiterHud/StatusStrip/QueueLabel
@onready var _carry_label: Label = $WaiterHud/StatusStrip/CarryLabel
@onready var _feedback_label: Label = $WaiterHud/FeedbackBar/FeedbackLabel

@onready var _summary_root: Control = $SummaryHud/SummaryRoot
@onready var _summary_served_label: Label = $SummaryHud/SummaryRoot/Panel/VBox/ServedLabel
@onready var _summary_missed_label: Label = $SummaryHud/SummaryRoot/Panel/VBox/MissedLabel
@onready var _summary_perf_label: Label = $SummaryHud/SummaryRoot/Panel/VBox/PerfLabel
@onready var _summary_outcome_label: Label = $SummaryHud/SummaryRoot/Panel/VBox/OutcomeLabel
@onready var _summary_pay_label: Label = $SummaryHud/SummaryRoot/Panel/VBox/PayLabel
@onready var _continue_button: Button = $SummaryHud/SummaryRoot/Panel/VBox/ContinueButton


func _ready() -> void:
	GameClock.apply_scene_time_mode(self)
	var camera: PlayerCamera = get_node_or_null("player/Camera2D") as PlayerCamera
	if camera != null:
		camera.set_bounds(room_bounds)
	SceneTransition.apply_pending_spawn(self)

	_collect_stations()
	if _continue_button != null:
		_continue_button.pressed.connect(_on_continue_pressed)
	if _summary_root != null:
		_summary_root.visible = false

	_set_feedback("Take orders at tables, send to Kitchen Pass, and serve!")
	_refresh_hud()


func _process(delta: float) -> void:
	if shift_finished or get_tree().paused:
		return

	time_remaining = maxf(0.0, time_remaining - delta)
	_tick_cooking(delta)
	_tick_arrivals(delta)

	if time_remaining <= 0.0:
		finish_shift()
		return

	_refresh_hud()


func _unhandled_input(event: InputEvent) -> void:
	if not shift_finished:
		return
	if event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		_on_continue_pressed()
		get_viewport().set_input_as_handled()


func spawn_customer_at_table(table: WaiterTable, menu_index: int = -1) -> bool:
	if shift_finished or table == null or table.has_active_customer:
		return false
	var idx: int = menu_index if (menu_index >= 0 and menu_index < MENU_ITEMS.size()) else (randi() % MENU_ITEMS.size())
	var item: Dictionary = MENU_ITEMS[idx]
	_customer_variant_counter += 1
	total_orders_generated += 1
	table.seat_customer(
		StringName(item["id"]),
		String(item["name"]),
		item["atlas"] as Vector2i,
		_customer_variant_counter,
		CUSTOMER_PATIENCE_SECONDS
	)
	table.refresh_prompt_for_carry(carried_dish)
	_refresh_hud()
	return true


func try_interact_table(table: WaiterTable) -> Dictionary:
	if shift_finished or table == null or not table.has_active_customer:
		return {"ok": false, "reason": "no_customer"}

	if not carried_dish.is_empty():
		return _attempt_delivery(table)

	if table.state == WaiterTable.TableState.WAITING_TO_ORDER:
		table.mark_order_taken()
		pending_orders.append({
			"table_id": table.table_id,
			"dish_id": table.requested_dish_id,
			"dish_name": table.requested_dish_name,
		})
		_set_feedback("Took order: %s (Table %d). Send to Kitchen Pass!" % [table.requested_dish_name, table.table_id])
		_refresh_hud()
		return {"ok": true, "action": "order_taken"}

	_set_feedback("Table %d order already queued or cooking!" % table.table_id)
	return {"ok": false, "reason": "already_ordered"}


func try_interact_kitchen_pass() -> Dictionary:
	if shift_finished:
		return {"ok": false, "reason": "shift_finished"}

	if not pending_orders.is_empty():
		var sent_count: int = pending_orders.size()
		for order: Dictionary in pending_orders:
			cooking_orders.append({
				"table_id": int(order["table_id"]),
				"dish_id": StringName(order["dish_id"]),
				"dish_name": String(order["dish_name"]),
				"remaining": COOK_DURATION_SECONDS,
			})
		pending_orders.clear()
		_set_feedback("Sent %d order(s) to kitchen!" % sent_count)
		_refresh_hud()
		return {"ok": true, "action": "sent_to_kitchen", "count": sent_count}

	if not carried_dish.is_empty():
		_set_feedback("Hands full carrying %s! Serve or discard it." % String(carried_dish["dish_name"]))
		return {"ok": false, "reason": "hands_full"}

	if not ready_dishes.is_empty():
		carried_dish = ready_dishes.pop_front()
		_set_feedback("Picked up %s for Table %d!" % [String(carried_dish["dish_name"]), int(carried_dish["table_id"])])
		_refresh_hud()
		return {"ok": true, "action": "picked_up"}

	if not cooking_orders.is_empty():
		_set_feedback("Kitchen is still cooking (%d order(s))..." % cooking_orders.size())
		return {"ok": false, "reason": "cooking"}

	_set_feedback("No pending or ready orders at Kitchen Pass.")
	return {"ok": false, "reason": "empty"}


func try_discard_carried_dish() -> Dictionary:
	if shift_finished or carried_dish.is_empty():
		_set_feedback("Nothing to discard.")
		return {"ok": false, "reason": "nothing_carried"}

	var dish_name: String = String(carried_dish["dish_name"])
	var orig_table_id: int = int(carried_dish["table_id"])
	carried_dish.clear()

	# Allow re-taking order if that customer is still waiting at the table.
	for t: WaiterTable in _tables:
		if t.table_id == orig_table_id and t.has_active_customer:
			t.reopen_order_waiting()
			break

	_set_feedback("Discarded %s." % dish_name)
	_refresh_hud()
	return {"ok": true, "action": "discarded"}


func advance_cooking_for_test(seconds: float) -> void:
	_tick_cooking(seconds)
	_refresh_hud()


func compute_performance_percentage() -> int:
	if total_orders_generated <= 0:
		return 100 if served_count > 0 else 0
	var base_pct: float = (float(served_count) / float(total_orders_generated)) * 100.0
	var walkout_penalty_pct: float = float(missed_count) * 4.0
	var max_possible_score: float = float(total_orders_generated * POINTS_PER_DELIVERY)
	var speed_bonus_pct: float = 0.0
	if max_possible_score > 0.0 and raw_score > served_count * POINTS_PER_DELIVERY:
		var bonus_pts: float = float(raw_score - served_count * POINTS_PER_DELIVERY)
		speed_bonus_pct = minf(5.0, (bonus_pts / max_possible_score) * 100.0)
	return clampi(roundi(base_pct + speed_bonus_pct - walkout_penalty_pct), 0, 100)


static func evaluate_outcome(performance_pct: int) -> GameState.ShiftOutcome:
	if performance_pct >= THRESHOLD_FULL_PAY:
		return GameState.ShiftOutcome.FULL_PAY
	if performance_pct >= THRESHOLD_REDUCED_PAY:
		return GameState.ShiftOutcome.REDUCED_PAY
	if performance_pct >= THRESHOLD_NO_PAY:
		return GameState.ShiftOutcome.NO_PAY
	if performance_pct >= THRESHOLD_WARNING:
		return GameState.ShiftOutcome.WARNING
	return GameState.ShiftOutcome.FIRED


func finish_shift() -> void:
	if shift_finished:
		return
	shift_finished = true
	time_remaining = 0.0

	_computed_performance_pct = compute_performance_percentage()
	_computed_outcome = evaluate_outcome(_computed_performance_pct)

	_owns_summary_pause = true
	get_tree().paused = true
	_populate_summary()
	_refresh_hud()


func _attempt_delivery(table: WaiterTable) -> Dictionary:
	var target_tid: int = int(carried_dish.get("table_id", -1))
	var dish_id: StringName = StringName(carried_dish.get("dish_id", &""))
	var dish_name: String = String(carried_dish.get("dish_name", ""))

	if table.table_id != target_tid or table.requested_dish_id != dish_id:
		_set_feedback("Wrong table! %s is for Table %d." % [dish_name, target_tid])
		return {"ok": false, "reason": "wrong_table"}

	var bonus: int = roundi(table.get_patience_ratio() * float(MAX_SPEED_BONUS_POINTS))
	var earned_pts: int = POINTS_PER_DELIVERY + bonus
	raw_score += earned_pts
	served_count += 1
	carried_dish.clear()
	table.clear_table()
	_set_feedback("Served %s to Table %d! (+%d pts)" % [dish_name, table.table_id, earned_pts])
	_refresh_hud()
	return {"ok": true, "action": "delivered", "points": earned_pts}


func _tick_cooking(delta: float) -> void:
	if cooking_orders.is_empty():
		return
	var still_cooking: Array[Dictionary] = []
	var newly_ready: int = 0
	for order: Dictionary in cooking_orders:
		order["remaining"] = float(order["remaining"]) - delta
		if float(order["remaining"]) <= 0.0:
			ready_dishes.append({
				"table_id": int(order["table_id"]),
				"dish_id": StringName(order["dish_id"]),
				"dish_name": String(order["dish_name"]),
			})
			newly_ready += 1
		else:
			still_cooking.append(order)
	cooking_orders = still_cooking
	if newly_ready > 0:
		_set_feedback("%d dish(es) ready at Kitchen Pass!" % newly_ready)


func _tick_arrivals(delta: float) -> void:
	if time_remaining <= ARRIVAL_CUTOFF_SECONDS:
		return
	_arrival_timer -= delta
	if _arrival_timer > 0.0:
		return

	_arrival_timer = randf_range(ARRIVAL_INTERVAL_MIN, ARRIVAL_INTERVAL_MAX)
	var occupied: int = 0
	var empty_tables: Array[WaiterTable] = []
	for t: WaiterTable in _tables:
		if t.has_active_customer:
			occupied += 1
		else:
			empty_tables.append(t)

	if occupied >= MAX_SIMULTANEOUS_CUSTOMERS or empty_tables.is_empty():
		return
	var chosen: WaiterTable = empty_tables[randi() % empty_tables.size()]
	spawn_customer_at_table(chosen)


func _on_table_interacted(table: WaiterTable) -> void:
	try_interact_table(table)


func _on_customer_walked_out(table: WaiterTable) -> void:
	missed_count += 1
	raw_score = maxi(0, raw_score - WALKOUT_SCORE_PENALTY)
	_remove_table_orders(table.table_id)
	_set_feedback("Table %d walked out! (-%d pts)" % [table.table_id, WALKOUT_SCORE_PENALTY])
	_refresh_hud()


func _on_station_interacted(station: WaiterStation) -> void:
	if station.station_kind == WaiterStation.StationKind.KITCHEN_PASS:
		try_interact_kitchen_pass()
	else:
		try_discard_carried_dish()


func _on_continue_pressed() -> void:
	if _continue_submitted:
		return
	_continue_submitted = true
	if _continue_button != null:
		_continue_button.disabled = true
	if _owns_summary_pause:
		_owns_summary_pause = false
		get_tree().paused = false
	GameState.complete_shift(_computed_outcome, true)


func _remove_table_orders(tid: int) -> void:
	var kept_pending: Array[Dictionary] = []
	for o: Dictionary in pending_orders:
		if int(o["table_id"]) != tid:
			kept_pending.append(o)
	pending_orders = kept_pending

	var kept_cooking: Array[Dictionary] = []
	for o: Dictionary in cooking_orders:
		if int(o["table_id"]) != tid:
			kept_cooking.append(o)
	cooking_orders = kept_cooking

	var kept_ready: Array[Dictionary] = []
	for d: Dictionary in ready_dishes:
		if int(d["table_id"]) != tid:
			kept_ready.append(d)
	ready_dishes = kept_ready


func _collect_stations() -> void:
	_tables.clear()
	for child: Node in get_children():
		if child is WaiterTable:
			var t: WaiterTable = child as WaiterTable
			_tables.append(t)
			t.table_interacted.connect(_on_table_interacted)
			t.customer_walked_out.connect(_on_customer_walked_out)
		elif child is WaiterStation:
			var s: WaiterStation = child as WaiterStation
			s.station_interacted.connect(_on_station_interacted)
			if s.station_kind == WaiterStation.StationKind.KITCHEN_PASS:
				_pass_station = s
			else:
				_trash_station = s


func _refresh_hud() -> void:
	if _timer_label != null:
		var secs: int = ceili(time_remaining)
		@warning_ignore("integer_division")
		var mins: int = secs / 60
		_timer_label.text = "Shift Time: %02d:%02d" % [mins, secs % 60]
	if _score_label != null:
		_score_label.text = "Served: %d | Missed: %d" % [served_count, missed_count]
	if _queue_label != null:
		_queue_label.text = "Queued: %d | Cooking: %d | Ready: %d" % [pending_orders.size(), cooking_orders.size(), ready_dishes.size()]
	if _carry_label != null:
		if carried_dish.is_empty():
			_carry_label.text = "Carrying: None"
		else:
			_carry_label.text = "Carrying: %s (T%d)" % [String(carried_dish["dish_name"]), int(carried_dish["table_id"])]

	for t: WaiterTable in _tables:
		t.refresh_prompt_for_carry(carried_dish)
	if _pass_station != null:
		if not pending_orders.is_empty():
			_pass_station.prompt_text = "Send Orders (%d)" % pending_orders.size()
		elif carried_dish.is_empty() and not ready_dishes.is_empty():
			_pass_station.prompt_text = "Pick Up %s" % String(ready_dishes[0]["dish_name"])
		else:
			_pass_station.prompt_text = "Kitchen Pass"
	if _trash_station != null:
		_trash_station.is_available_override = not carried_dish.is_empty()
		if not carried_dish.is_empty():
			_trash_station.prompt_text = "Discard %s" % String(carried_dish["dish_name"])


func _populate_summary() -> void:
	var active_job: JobData = GameState.get_active_shift_job()
	var base_pay: int = active_job.base_pay if active_job != null else 40
	var outcome_name: String = ""
	var pay_amount: int = 0
	match _computed_outcome:
		GameState.ShiftOutcome.FULL_PAY:
			outcome_name = "Full Pay"
			pay_amount = base_pay
		GameState.ShiftOutcome.REDUCED_PAY:
			outcome_name = "Reduced Pay"
			pay_amount = floori(float(base_pay) * 0.5)
		GameState.ShiftOutcome.NO_PAY:
			outcome_name = "No Pay"
		GameState.ShiftOutcome.WARNING:
			outcome_name = "Warning (+1)"
		GameState.ShiftOutcome.FIRED:
			outcome_name = "Fired (Terminated)"

	if _summary_served_label != null:
		_summary_served_label.text = "Dishes Served: %d" % served_count
	if _summary_missed_label != null:
		_summary_missed_label.text = "Missed / Walkouts: %d" % missed_count
	if _summary_perf_label != null:
		_summary_perf_label.text = "Performance: %d%%" % _computed_performance_pct
	if _summary_outcome_label != null:
		_summary_outcome_label.text = "Outcome: %s" % outcome_name
	if _summary_pay_label != null:
		_summary_pay_label.text = "Pay: %d %s" % [pay_amount, GameState.CURRENCY_SYMBOL]
	if _summary_root != null:
		_summary_root.visible = true


func _set_feedback(msg: String) -> void:
	if _feedback_label != null:
		_feedback_label.text = msg
