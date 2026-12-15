class_name NpcAnchor
extends Marker2D
## Named destination anchor in a district or courtyard scene for Living NPC schedules (GOAL 18).

@export var anchor_id: StringName = &""
@export var default_facing: StringName = &"f"
## Optional local stroll rectangle (world coordinates) when behavior is STROLL_NEAR_ANCHOR.
@export var stroll_bounds: Rect2 = Rect2()
@export var is_default_fallback: bool = false

