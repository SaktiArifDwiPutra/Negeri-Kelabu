class_name StarterWorld
extends Node2D

@export var world_bounds: Rect2i = Rect2i(0, 0, 960, 576)


func _ready() -> void:
	var camera: PlayerCamera = get_node_or_null("player/Camera2D") as PlayerCamera
	if camera != null:
		camera.set_bounds(world_bounds)

	SceneTransition.apply_pending_spawn(self)
