extends Area3D
class_name RaceCheckpoint

@export_range(0, 99, 1) var checkpoint_index: int = 0

signal racer_passed(racer: Node, checkpoint_index: int)

func _ready() -> void:
	body_entered.connect(_on_body_entered)

func _on_body_entered(body: Node3D) -> void:
	if not body is KartController:
		return
	var progress := _find_race_progress(body)
	if progress == null:
		push_warning("RaceCheckpoint: KartController has no RaceProgress child.")
		return
	if progress.pass_checkpoint(checkpoint_index):
		racer_passed.emit(body, checkpoint_index)

func _find_race_progress(racer: Node) -> RaceProgress:
	for child in racer.get_children():
		if child is RaceProgress:
			return child
	return null
