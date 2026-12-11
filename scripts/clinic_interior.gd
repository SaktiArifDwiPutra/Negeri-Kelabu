class_name ClinicInteriorScene
extends Node2D
## Modest Indonesian neighborhood clinic interior (Klinik Kelabu) for healing and emergency recovery (GOAL 13).

@export var room_bounds: Rect2i = Rect2i(-32, 0, 352, 224)
@export var time_mode: GameClock.TimeMode = GameClock.TimeMode.INDOOR


func _ready() -> void:
	GameClock.apply_scene_time_mode(self)
	var camera: PlayerCamera = get_node_or_null("player/Camera2D") as PlayerCamera
	if camera != null:
		camera.set_bounds(room_bounds)

	SceneTransition.apply_pending_spawn(self)

