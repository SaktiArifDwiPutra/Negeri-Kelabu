class_name KosMcRoomScene
extends Node2D
## Modest private early-game boarding room (Kamar 03) belonging to the MC.

@export var room_bounds: Rect2i = Rect2i(-48, -16, 384, 288)


func _ready() -> void:
	var camera: PlayerCamera = get_node_or_null("player/Camera2D") as PlayerCamera
	if camera != null:
		camera.set_bounds(room_bounds)

	SceneTransition.apply_pending_spawn(self)
