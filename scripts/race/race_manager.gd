extends Node
class_name RaceManager

signal race_started
signal race_finished(results: Array)
signal race_state_changed(new_state: State)
signal countdown_changed(seconds_left: int)

enum State { READY, COUNTDOWN, RACING, FINISHED }

@export_range(1, 20, 1) var total_laps: int = 3
@export_range(1, 10, 1) var countdown_seconds: int = 3

var state: State = State.READY
var elapsed_time: float = 0.0
var racers: Array[Node] = []
var _countdown_timer: Timer

func _ready() -> void:
	_countdown_timer = Timer.new()
	_countdown_timer.one_shot = true
	_countdown_timer.timeout.connect(_on_countdown_timeout)
	add_child(_countdown_timer)

func register_racer(racer: Node) -> void:
	if racer != null and not racers.has(racer):
		racers.append(racer)

func unregister_racer(racer: Node) -> void:
	racers.erase(racer)

func start_race() -> void:
	if state != State.READY:
		return
	_set_state(State.COUNTDOWN)
	_run_countdown(countdown_seconds)

func _run_countdown(seconds_left: int) -> void:
	countdown_changed.emit(seconds_left)
	if seconds_left <= 0:
		_set_state(State.RACING)
		race_started.emit()
		return
	_countdown_timer.start(1.0)
	_countdown_timer.timeout.disconnect(_on_countdown_timeout)
	_countdown_timer.timeout.connect(func() -> void: _run_countdown(seconds_left - 1), CONNECT_ONE_SHOT)

func _on_countdown_timeout() -> void:
	_run_countdown(0)

func finish_race() -> void:
	if state != State.RACING:
		return
	_set_state(State.FINISHED)
	race_finished.emit(get_ranked_results())

func get_ranked_results() -> Array:
	var results: Array = racers.duplicate()
	results.sort_custom(func(a: Node, b: Node) -> bool:
		return _progress_score(a) > _progress_score(b)
	)
	return results

func _progress_score(racer: Node) -> float:
	if racer.has_method("get_progress_score"):
		return float(racer.get_progress_score())
	return 0.0

func _process(delta: float) -> void:
	if state == State.RACING:
		elapsed_time += delta

func _set_state(next_state: State) -> void:
	state = next_state
	race_state_changed.emit(state)
