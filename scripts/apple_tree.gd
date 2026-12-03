extends Node2D

var state: String = "no apples"
var apple: PackedScene = preload("res://scenes/apple_collectable.tscn")

@onready var pickable_area: Interactable = $pickable_area as Interactable


func _ready() -> void:
	if pickable_area != null:
		if pickable_area.prompt_text == "Interact":
			pickable_area.prompt_text = "Pick Apple"
		pickable_area.prompt_offset = Vector2(0, -26)
		pickable_area.availability_check = _has_apples
		pickable_area.interacted.connect(_on_pickable_interacted)
	if state == "no apples":
		$growth_timer.start()


func _process(_delta: float) -> void:
	if state == "no apples":
		$AnimatedSprite2D.play("no apples")
	elif state == "apples":
		$AnimatedSprite2D.play("apples")


func _has_apples() -> bool:
	return state == "apples"


func _on_pickable_interacted(_actor: Node2D) -> void:
	if state != "apples":
		return
	state = "no apples"
	drop_apple()


func _on_growth_timer_timeout() -> void:
	if state == "no apples":
		state = "apples"


func drop_apple() -> void:
	var apple_instance: Node2D = apple.instantiate()
	apple_instance.global_position = $Marker2D.global_position
	get_parent().add_child(apple_instance)

	await get_tree().create_timer(3).timeout
	$growth_timer.start()
