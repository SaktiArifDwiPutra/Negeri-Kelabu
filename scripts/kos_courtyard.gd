class_name KosCourtyardScene
extends Node2D
## Shared Indonesian boarding-house (kos-kosan) courtyard scene with Kamar 01-05 and common facilities.

@export var courtyard_bounds: Rect2i = Rect2i(-48, 0, 352, 640)
@export var time_mode: GameClock.TimeMode = GameClock.TimeMode.OUTDOOR


func _ready() -> void:
	GameClock.apply_scene_time_mode(self)
	var camera: PlayerCamera = get_node_or_null("player/Camera2D") as PlayerCamera
	if camera != null:
		camera.set_bounds(courtyard_bounds)

	SceneTransition.apply_pending_spawn(self)

