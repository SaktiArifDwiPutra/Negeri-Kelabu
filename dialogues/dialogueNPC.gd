extends CanvasLayer

signal dialogue_finished

@export_file("*.json") var d_file
var dialogue = []
var current_dialogue_id = 0
var d_active = false

func _ready():
	# Jadikan kebal dari pause agar input klik/spasi tetap terbaca
	process_mode = Node.PROCESS_MODE_ALWAYS
	$NinePatchRect.visible = false

func start():
	if d_active:
		return
	start_lines(load_dialogue())


## Starts a linear dialogue directly from an array of `{ "name": String, "text": String }` entries.
func start_lines(lines: Array) -> void:
	if d_active or lines.is_empty():
		return
	d_active = true
	$NinePatchRect.visible = true

	# Hentikan waktu dunia saat dialog baru mulai
	get_tree().paused = true

	dialogue = lines.duplicate(true)
	current_dialogue_id = -1
	next_script()

func load_dialogue():
	if FileAccess.file_exists(d_file):
		var file = FileAccess.open(d_file, FileAccess.READ)
		var json_string = file.get_as_text()
		var parsed_result = JSON.parse_string(json_string)
		return parsed_result
	else:
		print("File JSON tidak ditemukan!")
		return []

func _input(event):
	if not d_active or not $NinePatchRect.visible:
		return
	
	# Ini mendeteksi tombol ui_accept atau klik kiri mouse di layar
	if event.is_action_pressed("ui_accept") or (event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed):
		next_script()
		get_viewport().set_input_as_handled()

func next_script():
	current_dialogue_id += 1
	if current_dialogue_id >= len(dialogue):
		# Kembalikan waktu ke normal SEBELUM timer menyala
		get_tree().paused = false 
		
		$Timer.start()
		$NinePatchRect.visible = false
		dialogue_finished.emit()
		return
	
	$NinePatchRect/name.text = dialogue[current_dialogue_id]["name"]
	$NinePatchRect/chat.text = dialogue[current_dialogue_id]["text"]

func _on_timer_timeout() -> void:
	d_active = false
