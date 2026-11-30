extends CharacterBody3D
## Electric standing kick-scooter controller. No seat; rider stands on the deck.
## Input is intentionally exposed through setters so the shared interaction/HUD
## layer can own mounting and dismounting without scooter-specific action buttons.

@export var max_speed: float = 9.0
@export var acceleration: float = 7.0
@export var braking: float = 14.0
@export var steering_speed: float = 1.45
@export var gravity: float = 20.0
@export var max_step_height: float = 0.38

var mobile_move: Vector2 = Vector2.ZERO
var mobile_sprint := false

func _physics_process(delta: float) -> void:
	# Forward throttle only: pulling the joystick backward never reverses the scooter.
	var input_vector := mobile_move
	if input_vector.length() > 1.0:
		input_vector = input_vector.normalized()

	var forward_input := clampf(-input_vector.y, 0.0, 1.0)
	var steering_input := clampf(input_vector.x, -1.0, 1.0)
	var target_speed := minf(7.5 if mobile_sprint else 5.0, max_speed)
	var desired_speed := forward_input * target_speed

	# Continuous steering supports full 360-degree turns, including at a standstill.
	if absf(steering_input) > 0.08:
		rotate_y(-steering_input * steering_speed * delta)

	var forward := -global_transform.basis.z
	var desired := forward * desired_speed
	var current_horizontal_speed := Vector2(velocity.x, velocity.z).length()
	var speed_change := braking if desired_speed < current_horizontal_speed else acceleration
	velocity.x = move_toward(velocity.x, desired.x, speed_change * delta)
	velocity.z = move_toward(velocity.z, desired.z, speed_change * delta)

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	_try_step_up(delta)
	move_and_slide()

func set_mobile_move(value: Vector2) -> void:
	mobile_move = value

func set_mobile_sprint(value: bool) -> void:
	mobile_sprint = value

func set_throttle(value: bool) -> void:
	# Compatibility with existing call sites; joystick remains the movement source.
	if not value:
		mobile_move = Vector2.ZERO

func set_brake(value: bool) -> void:
	if value:
		mobile_move = Vector2.ZERO

func set_steering(value: float) -> void:
	mobile_move.x = clampf(value, -1.0, 1.0)

func clear_controls() -> void:
	mobile_move = Vector2.ZERO
	mobile_sprint = false



func _try_step_up(delta: float) -> void:
	# Allows the scooter to climb low sidewalk curbs without passing through tall obstacles.
	if not is_on_floor() or Vector2(velocity.x, velocity.z).length() < 0.15:
		return
	var horizontal_motion := Vector3(velocity.x, 0.0, velocity.z) * maxf(delta, 0.001)
	if not test_move(global_transform, horizontal_motion):
		return
	var raised := global_transform
	raised.origin.y += max_step_height
	if test_move(raised, horizontal_motion):
		return
	var landing := KinematicCollision3D.new()
	if not test_move(raised, horizontal_motion + Vector3.DOWN * (max_step_height + 0.16), landing):
		return
	if landing.get_normal(0).angle_to(Vector3.UP) > deg_to_rad(50.0):
		return
	var step_height := clampf(max_step_height + landing.get_travel().y, 0.0, max_step_height)
	if step_height > 0.01:
		global_position.y += step_height
