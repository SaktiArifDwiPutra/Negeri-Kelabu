class_name KosKosanScene
extends Node2D
## Starting Indonesian boarding house (kos-kosan) compound with Kamar 03 and shared facilities.

@export var room_bounds: Rect2i = Rect2i(0, 0, 640, 416)


func _ready() -> void:
	var camera: PlayerCamera = get_node_or_null("player/Camera2D") as PlayerCamera
	if camera != null:
		camera.set_bounds(room_bounds)

	SceneTransition.apply_pending_spawn(self)
