extends Node
class_name RaceManager

signal race_started
signal race_finished(results: Array)
signal race_state_changed(new_state: State)
signal countdown_changed(seconds_left: int)

enum State { READY, COUNTDOWN, RACING, FINISHED }

@export_range(1, 10, 1) var countdown_seconds: int = 3

var state: State = State.READY
var elapsed_time: float = 0.0
var racers: Array[Node] = []
var _finish_order: Array[Node] = []
var _completion_callbacks: Dictionary = {}
var _progress_nodes: Dictionary = {}
var _countdown_remaining: int = 0
var _countdown_timer: Timer

func _ready() -> void:
	_countdown_timer = Timer.new()
	_countdown_timer.one_shot = true
	_countdown_timer.wait_time = 1.0
	_countdown_timer.timeout.connect(_on_countdown_timeout)
	add_child(_countdown_timer)

func register_racer(racer: Node) -> bool:
	if racer == null or not is_instance_valid(racer):
		return false
	if racers.has(racer) or state != State.READY:
		return false
	var progress := _find_race_progress(racer)
	if progress == null:
		push_warning("RaceManager: racer must contain a RaceProgress node.")
		return false
	if progress.is_completed():
		push_warning("RaceManager: cannot register a racer whose race progress is already completed.")
		return false

	racers.append(racer)
	_progress_nodes[racer] = progress
	var callback := _on_racer_completed.bind(racer)
	_completion_callbacks[racer] = callback
	progress.racer_completed.connect(callback)
	return true

func unregister_racer(racer: Node) -> void:
	if not racers.has(racer):
		return

	var progress: RaceProgress = _progress_nodes.get(racer)
	var callback: Callable = _completion_callbacks.get(racer, Callable())
	if progress != null and is_instance_valid(progress) and callback.is_valid():
		if progress.racer_completed.is_connected(callback):
			progress.racer_completed.disconnect(callback)

	_completion_callbacks.erase(racer)
	_progress_nodes.erase(racer)
	racers.erase(racer)
	_finish_order.erase(racer)
	_try_finish_race()

func start_race() -> void:
	if state != State.READY or racers.is_empty():
		return
	_set_state(State.COUNTDOWN)
	_countdown_remaining = maxi(countdown_seconds, 0)
	countdown_changed.emit(_countdown_remaining)
	if _countdown_remaining == 0:
		_begin_racing()
	else:
		_countdown_timer.start()

func _on_countdown_timeout() -> void:
	if state != State.COUNTDOWN:
		return
	_countdown_remaining -= 1
	countdown_changed.emit(_countdown_remaining)
	if _countdown_remaining <= 0:
		_begin_racing()
	else:
		_countdown_timer.start()

func _begin_racing() -> void:
	if state != State.COUNTDOWN:
		return
	_set_state(State.RACING)
	race_started.emit()

func _on_racer_completed(racer: Node) -> void:
	if state != State.RACING or not racers.has(racer) or _finish_order.has(racer):
		return
	_finish_order.append(racer)
	_try_finish_race()

func _try_finish_race() -> void:
	if state == State.RACING and not racers.is_empty() and _finish_order.size() >= racers.size():
		finish_race()

func finish_race() -> void:
	if state != State.RACING:
		return
	_countdown_timer.stop()
	_set_state(State.FINISHED)
	race_finished.emit(get_ranked_results())

func get_ranked_results() -> Array:
	var results: Array = racers.duplicate()
	results.sort_custom(func(a: Node, b: Node) -> bool:
		var a_finished := _finish_order.find(a)
		var b_finished := _finish_order.find(b)
		if a_finished >= 0 or b_finished >= 0:
			if a_finished < 0:
				return false
			if b_finished < 0:
				return true
			return a_finished < b_finished
		return _progress_score(a) > _progress_score(b)
	)
	return results

func _progress_score(racer: Node) -> float:
	var progress: RaceProgress = _progress_nodes.get(racer)
	if progress != null and is_instance_valid(progress):
		return progress.get_progress_score()
	return 0.0

func _find_race_progress(racer: Node) -> RaceProgress:
	if racer is RaceProgress:
		return racer
	for child in racer.get_children():
		if child is RaceProgress:
			return child
	return null

func _process(delta: float) -> void:
	if state == State.RACING:
		elapsed_time += delta

func _set_state(next_state: State) -> void:
	if state == next_state:
		return
	state = next_state
	race_state_changed.emit(state)
