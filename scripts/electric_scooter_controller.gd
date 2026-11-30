extends CharacterBody3D
## Electric standing kick-scooter controller. No seat; rider stands on the deck.
## Input is intentionally exposed through setters so the shared interaction/HUD
## layer can own mounting and dismounting without scooter-specific action buttons.

@export var max_speed: float = 9.0
@export var acceleration: float = 7.0
@export var braking: float = 14.0
@export var steering_speed: float = 1.45
@export var gravity: float = 20.0

var mobile_move: Vector2 = Vector2.ZERO
var mobile_sprint := false

func _physics_process(delta: float) -> void:
	# The scooter keeps its heading: forward/backward changes signed speed,
	# while left/right applies a gradual steering turn instead of rotating
	# the scooter to face the joystick vector.
	var input_vector := mobile_move
	if input_vector.length() > 1.0:
		input_vector = input_vector.normalized()

	var forward_input := clampf(-input_vector.y, 0.0, 1.0)
	var steering_input := clampf(input_vector.x, -1.0, 1.0)
	var target_speed := 7.5 if mobile_sprint and forward_input > 0.0 else 5.0
	var signed_speed := forward_input * target_speed

	# Continuous steering: holding left/right keeps rotating the heading,
	# allowing a complete 360-degree turn while the scooter moves forward.
	if forward_input > 0.08 and absf(steering_input) > 0.08:
		rotate_y(-steering_input * steering_speed * delta)

	var forward := -global_transform.basis.z
	var desired := forward * signed_speed
	velocity.x = move_toward(velocity.x, desired.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, desired.z, acceleration * delta)

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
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
