extends CharacterBody3D
class_name KartController

signal speed_changed(speed: float)
signal drift_started
signal drift_ended

@export_group("Driving")
@export var acceleration: float = 22.0
@export var braking_power: float = 34.0
@export var reverse_speed: float = 9.0
@export var max_speed: float = 32.0
@export var steering_speed: float = 2.2
@export var coast_drag: float = 8.0
@export var lateral_grip: float = 7.0

@export_group("Drift")
@export var drift_grip: float = 2.2
@export var drift_turn_bonus: float = 1.25

var current_speed: float = 0.0
var steering_input: float = 0.0
var is_drifting: bool = false

func _physics_process(delta: float) -> void:
	_read_controls()
	_update_speed(delta)
	_update_steering(delta)
	_update_motion(delta)
	move_and_slide()
	speed_changed.emit(current_speed)

func _read_controls() -> void:
	steering_input = Input.get_axis("steer_left", "steer_right")
	var drift_now := Input.is_action_pressed("drift")
	if drift_now != is_drifting:
		is_drifting = drift_now
		if is_drifting:
			drift_started.emit()
		else:
			drift_ended.emit()

func _update_speed(delta: float) -> void:
	if Input.is_action_pressed("accelerate"):
		current_speed = move_toward(current_speed, max_speed, acceleration * delta)
	elif Input.is_action_pressed("brake"):
		if current_speed > 0.5:
			current_speed = move_toward(current_speed, 0.0, braking_power * delta)
		else:
			current_speed = move_toward(current_speed, -reverse_speed, acceleration * 0.55 * delta)
	else:
		current_speed = move_toward(current_speed, 0.0, coast_drag * delta)

func _update_steering(delta: float) -> void:
	var speed_factor := clampf(absf(current_speed) / max_speed, 0.0, 1.0)
	var turn_factor := lerpf(0.2, 1.0, speed_factor)
	if current_speed < 0.0:
		turn_factor *= -1.0
	var drift_factor := drift_turn_bonus if is_drifting else 1.0
	rotate_y(-steering_input * steering_speed * turn_factor * drift_factor * delta)

func _update_motion(delta: float) -> void:
	var forward := -global_transform.basis.z
	var desired_velocity := forward * current_speed
	var grip := drift_grip if is_drifting else lateral_grip
	velocity = velocity.move_toward(desired_velocity, grip * maxf(absf(current_speed), 4.0) * delta)

func get_progress_score() -> float:
	return global_position.z
