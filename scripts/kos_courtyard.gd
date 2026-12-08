class_name KosCourtyardScene
extends Node2D
## Shared Indonesian boarding-house (kos-kosan) courtyard scene with Kamar 01-05 and common facilities.

@export var courtyard_bounds: Rect2i = Rect2i(-48, 0, 352, 640)


func _ready() -> void:
	var camera: PlayerCamera = get_node_or_null("player/Camera2D") as PlayerCamera
	if camera != null:
		camera.set_bounds(courtyard_bounds)

	SceneTransition.apply_pending_spawn(self)

