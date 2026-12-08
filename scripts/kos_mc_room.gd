class_name KosMcRoomScene
extends Node2D
## Modest private early-game boarding room (Kamar 03) belonging to the MC.

@export var room_bounds: Rect2i = Rect2i(-85, 3, 330, 186)
@export var time_mode: GameClock.TimeMode = GameClock.TimeMode.INDOOR


func _ready() -> void:
	GameClock.apply_scene_time_mode(self)
	var camera: PlayerCamera = get_node_or_null("player/Camera2D") as PlayerCamera
	if camera != null:
		camera.set_bounds(room_bounds)

	SceneTransition.apply_pending_spawn(self)

