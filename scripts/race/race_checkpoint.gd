extends Area3D
class_name RaceCheckpoint

@export_range(0, 99, 1) var checkpoint_index: int = 0

signal racer_passed(racer: Node, checkpoint_index: int)

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if body is KartController:
		racer_passed.emit(body, checkpoint_index)
