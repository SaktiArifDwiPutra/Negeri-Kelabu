class_name AmbientNpcSpawnPoint
extends Marker2D
## District spawn configuration marker consumed by AmbientNpcSpawner (GOAL 17).

@export var variant_id: StringName = &"variant_01"
@export_enum("Wander", "Stand") var move_mode: int = 0
@export var initial_facing: StringName = &"f"
@export var roam_bounds: Rect2 = Rect2()
@export var variation_indices: Array[int] = []
