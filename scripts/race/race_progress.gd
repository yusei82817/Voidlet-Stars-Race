extends Node
class_name RaceProgress

signal lap_changed(current_lap: int, total_laps: int)
signal racer_completed

@export var total_laps: int = 3
@export var checkpoint_count: int = 1

var current_lap: int = 1
var next_checkpoint: int = 0
var completed: bool = false
var _last_checkpoint: int = -1

func pass_checkpoint(checkpoint_index: int) -> void:
	if completed or checkpoint_count <= 0:
		return
	if checkpoint_index != next_checkpoint:
		return

	_last_checkpoint = checkpoint_index
	next_checkpoint += 1
	if next_checkpoint >= checkpoint_count:
		next_checkpoint = 0
		current_lap += 1
		if current_lap > total_laps:
			completed = true
			racer_completed.emit()
		else:
			lap_changed.emit(current_lap, total_laps)

func get_progress_score() -> float:
	if completed:
		return float(total_laps + 1)
	return float(current_lap) + float(next_checkpoint) / float(maxi(checkpoint_count, 1))
