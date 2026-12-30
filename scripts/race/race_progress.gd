extends Node
class_name RaceProgress

signal lap_changed(current_lap: int, total_laps: int)
signal racer_completed

@export_range(1, 100, 1) var checkpoint_count: int = 1

var current_lap: int = 1
var next_checkpoint: int = 0
var completed: bool = false

func pass_checkpoint(checkpoint_index: int) -> bool:
	if completed:
		return false
	if checkpoint_count < RaceRules.MIN_CHECKPOINT_COUNT:
		push_warning("RaceProgress: checkpoint_count must be at least 1.")
		return false
	if checkpoint_index < 0 or checkpoint_index >= checkpoint_count:
		return false
	if checkpoint_index != next_checkpoint:
		return false

	next_checkpoint += 1
	if next_checkpoint < checkpoint_count:
		return true

	next_checkpoint = 0
	if current_lap >= RaceRules.TOTAL_LAPS:
		completed = true
		racer_completed.emit()
		return true

	current_lap += 1
	lap_changed.emit(current_lap, RaceRules.TOTAL_LAPS)
	return true

func get_progress_score() -> float:
	if completed:
		return float(RaceRules.TOTAL_LAPS + 1)
	return float(current_lap - 1) + float(next_checkpoint) / float(checkpoint_count)

func is_completed() -> bool:
	return completed
