extends Area2D

func _input(event):
	# Cek apakah tombol ditekan
	if event.is_action_pressed("ui_accept"):
		var bodies = get_overlapping_bodies()
		
		# Cek satu per satu objek apa saja yang ada di dalam area
		for body in bodies:
			# Pastikan yang masuk adalah Player (Sesuaikan nama ini dengan nama Node Player kamu)
			if body.name == "player": 
				use_dialogue()
				break # Stop pencarian kalau Player sudah ketemu

func use_dialogue():
	# Mencari node bernama "Dialogue" yang posisinya sejajar (kakak-adik) dengan Area2D
	var dialogue = get_parent().get_node("dialogue")
	
	if dialogue:
		dialogue.start()
	else:
		# Munculkan pesan error di menu Output bawah kalau node-nya salah tempat/nama
		print("Error: Node 'Dialogue' tidak ditemukan di scene!")
