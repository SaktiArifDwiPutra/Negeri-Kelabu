class_name StarterWorld
extends Node2D

@export var world_bounds: Rect2i = Rect2i(0, 0, 960, 576)
@export var time_mode: GameClock.TimeMode = GameClock.TimeMode.OUTDOOR


func _ready() -> void:
	GameClock.apply_scene_time_mode(self)
	var camera: PlayerCamera = get_node_or_null("player/Camera2D") as PlayerCamera
	if camera != null:
		camera.set_bounds(world_bounds)

	SceneTransition.apply_pending_spawn(self)
