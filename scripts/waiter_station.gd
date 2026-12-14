class_name WaiterStation
extends Interactable
## Reusable Kitchen Pass or Trash Bin interactable for the Restaurant Waiter minigame (GOAL 15).

signal station_interacted(station: WaiterStation)

enum StationKind {
	KITCHEN_PASS,
	TRASH_BIN,
}

@export var station_kind: StationKind = StationKind.KITCHEN_PASS
var is_available_override: bool = true


func _ready() -> void:
	super._ready()
	availability_check = _can_use_station
	interacted.connect(_on_station_interacted)


func _can_use_station() -> bool:
	return is_available_override and not get_tree().paused


func _on_station_interacted(_actor: Node2D) -> void:
	station_interacted.emit(self)

