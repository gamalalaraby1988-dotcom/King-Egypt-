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
	# Match the player's camera-relative joystick movement while mounted.
	var input_vector := mobile_move
	if input_vector.length() > 1.0:
		input_vector = input_vector.normalized()
	var rider := get_node_or_null("Player") as CharacterBody3D
	var camera_pivot := rider.get_node_or_null("CameraPivot") as Node3D if is_instance_valid(rider) else null
	var basis := camera_pivot.global_transform.basis if is_instance_valid(camera_pivot) else global_transform.basis
	var forward := -basis.z
	var right := basis.x
	forward.y = 0.0
	right.y = 0.0
	forward = forward.normalized()
	right = right.normalized()
	var direction := (right * input_vector.x + forward * -input_vector.y).normalized()
	var target_speed := 7.5 if mobile_sprint else 5.0
	var desired := direction * target_speed
	velocity.x = move_toward(velocity.x, desired.x, acceleration * delta)
	velocity.z = move_toward(velocity.z, desired.z, acceleration * delta)
	if direction.length() > 0.1:
		var target_angle := atan2(direction.x, direction.z)
		rotation.y = lerp_angle(rotation.y, target_angle, 10.0 * delta)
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
