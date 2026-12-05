extends CharacterBody3D
## تحكم أولي بمركبة: ضغط مستمر للقيادة، سحب لأسفل للرجوع، وفرامل مستقلة.
## لا يعتمد نظام القيادة على مارة أو سيارات مرور؛ تحكم المركبة مستقل.

@export var forward_speed: float = 18.0
@export var reverse_speed: float = 7.0
@export var acceleration: float = 10.0
@export var braking: float = 28.0
@export var steering_speed: float = 1.8
@export var gravity: float = 20.0
@export var max_step_height: float = 0.42

var drive_pressed := false
var brake_pressed := false
var reverse_requested := false
var steering_input := 0.0

var _active_vehicle_model_id := ""
var _imported_vehicle_model_root: Node3D = null

func set_vehicle_model(vehicle_id: String) -> void:
	if vehicle_id == _active_vehicle_model_id and is_instance_valid(_imported_vehicle_model_root):
		return
	if is_instance_valid(_imported_vehicle_model_root):
		_imported_vehicle_model_root.queue_free()
		_imported_vehicle_model_root = null
	_active_vehicle_model_id = vehicle_id
	var collision := get_node_or_null("CollisionShape3D") as CollisionShape3D
	if vehicle_id in ["suzuki_carry", "jeep_compass_2021", "jeep_renegade_2016", "volkswagen_beetle_1963_ivory", "volkswagen_beetle_1963_blue", "volkswagen_beetle_1963_red", "volkswagen_beetle_1963_mint"]:
		var model_path := ""
		match vehicle_id:
			"suzuki_carry":
				model_path = "res://assets/models/suzuki-carry.glb"
			"jeep_compass_2021":
				model_path = "res://assets/models/jeep-compass-2021.glb"
			"jeep_renegade_2016":
				model_path = "res://assets/models/jeep-renegade-2016.glb"
			"volkswagen_beetle_1963_ivory":
				model_path = "res://assets/models/volkswagen-beetle-1963-classic-ivory.glb"
			"volkswagen_beetle_1963_blue":
				model_path = "res://assets/models/volkswagen-beetle-1963-pastel-blue.glb"
			"volkswagen_beetle_1963_red":
				model_path = "res://assets/models/volkswagen-beetle-1963-cherry-red.glb"
			"volkswagen_beetle_1963_mint":
				model_path = "res://assets/models/volkswagen-beetle-1963-mint-green.glb"
		var packed := load(model_path) as PackedScene
		if packed == null:
			push_error("Jeep model is missing: " + model_path)
			_active_vehicle_model_id = ""
			return
		for child in get_children():
			if child is MeshInstance3D:
				(child as MeshInstance3D).visible = false
		_imported_vehicle_model_root = Node3D.new()
		_imported_vehicle_model_root.name = "ImportedVehicleModel"
		_imported_vehicle_model_root.position.y = 0.7273
		add_child(_imported_vehicle_model_root)
		_imported_vehicle_model_root.add_child(packed.instantiate())
		if vehicle_id == "suzuki_carry":
			_fit_suzuki_carry_collision(collision)
			var selected_color := "white"
			if VehicleStoreManager.has_method("get_selected_suzuki_carry_color"):
				selected_color = str(VehicleStoreManager.call("get_selected_suzuki_carry_color"))
			set_suzuki_carry_color(selected_color)
		if is_instance_valid(collision) and vehicle_id != "suzuki_carry":
			var jeep_shape := BoxShape3D.new()
			jeep_shape.size = Vector3(2.30, 2.03, 4.93)
			collision.shape = jeep_shape
			collision.position = Vector3(0.0, 1.015, 0.0)
	else:
		for child in get_children():
			if child is MeshInstance3D:
				(child as MeshInstance3D).visible = true
		if is_instance_valid(collision):
			var default_shape := BoxShape3D.new()
			default_shape.size = Vector3(2.0, 1.0, 4.0)
			collision.shape = default_shape
			collision.position = Vector3(0.0, 0.65, 0.0)


func _physics_process(delta: float) -> void:
	var target_speed := 0.0
	# الفرامل لها الأولوية دائمًا، حتى إذا ظل زر القيادة مضغوطًا.
	if brake_pressed:
		target_speed = 0.0
	elif drive_pressed:
		target_speed = -reverse_speed if reverse_requested else forward_speed

	var rate := braking if brake_pressed or not drive_pressed else acceleration
	# السرعة المحلية للأمام هي المحور -Z.
	var local_forward := -global_transform.basis.z
	var desired := local_forward * target_speed
	velocity.x = move_toward(velocity.x, desired.x, rate * delta)
	velocity.z = move_toward(velocity.z, desired.z, rate * delta)

	if abs(steering_input) > 0.01 and drive_pressed and not brake_pressed:
		rotation.y -= steering_input * steering_speed * delta

	if not is_on_floor():
		velocity.y -= gravity * delta
	else:
		velocity.y = 0.0
	_try_step_up(delta)
	move_and_slide()

func set_drive(value: bool) -> void:
	drive_pressed = value
	if not value:
		reverse_requested = false
		steering_input = 0.0

func set_brake(value: bool) -> void:
	brake_pressed = value
	if value:
		reverse_requested = false

func set_reverse(value: bool) -> void:
	reverse_requested = value

func set_steering(value: float) -> void:
	steering_input = clampf(value, -1.0, 1.0)


func _try_step_up(delta: float) -> void:
	# Lets the car roll onto low curbs while preserving collision with tall obstacles.
	if not is_on_floor() or Vector2(velocity.x, velocity.z).length() < 0.25:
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


func set_suzuki_carry_color(color_id: String) -> bool:
	if _active_vehicle_model_id != "suzuki_carry" or not is_instance_valid(_imported_vehicle_model_root):
		return false
	var paint_colors := {
		"white": Color(0.92, 0.92, 0.88, 1.0),
		"burgundy": Color(0.32, 0.018, 0.065, 1.0)
	}
	if not paint_colors.has(color_id):
		return false
	var changed := false
	var pending: Array[Node] = [_imported_vehicle_model_root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node is MeshInstance3D:
			var mesh_instance := node as MeshInstance3D
			if mesh_instance.mesh != null:
				for surface_index in range(mesh_instance.mesh.get_surface_count()):
					var original := mesh_instance.get_active_material(surface_index)
					if original != null and original.resource_name in ["S_Boya.001", "S_Boya.002"] and original is StandardMaterial3D:
						var paint := (original as StandardMaterial3D).duplicate() as StandardMaterial3D
							# The imported body-paint materials carry a baked blue albedo texture.
							# Remove only that base-color texture so the selected paint color is visible;
							# keep the original material's normal/roughness/metallic detail.
							paint.albedo_texture = null
							paint.vertex_color_use_as_albedo = false
							paint.albedo_color = paint_colors[color_id]
							mesh_instance.set_surface_override_material(surface_index, paint)
							changed = true
		for child in node.get_children():
			pending.append(child)
	return changed


func _fit_suzuki_carry_collision(collision: CollisionShape3D) -> bool:
	if not is_instance_valid(collision) or not is_instance_valid(_imported_vehicle_model_root):
		return false
	var has_bounds := false
	var model_bounds := AABB()
	var pending: Array[Node] = [_imported_vehicle_model_root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node is MeshInstance3D:
			var mesh_instance := node as MeshInstance3D
			if mesh_instance.mesh != null:
				var local_transform := global_transform.affine_inverse() * mesh_instance.global_transform
				var transformed_bounds: AABB = mesh_instance.get_aabb() * local_transform
				if not has_bounds:
					model_bounds = transformed_bounds
					has_bounds = true
				else:
					model_bounds = model_bounds.merge(transformed_bounds)
		for child in node.get_children():
			pending.append(child)
	if not has_bounds:
		return false
	var size := model_bounds.size
	if size.x < 0.5 or size.y < 0.5 or size.z < 1.0 or size.x > 4.0 or size.y > 4.0 or size.z > 8.0:
		push_warning("Suzuki Carry measured bounds are outside the expected vehicle range: " + str(size))
		return false
	var fitted := BoxShape3D.new()
	fitted.size = Vector3(maxf(0.6, size.x * 0.88), maxf(0.5, size.y * 0.82), maxf(1.0, size.z * 0.88))
	collision.shape = fitted
	collision.position = model_bounds.position + Vector3(size.x * 0.5, size.y * 0.5, size.z * 0.5)
	print("SUZUKI_CARRY_COLLISION_BOUNDS size=", size, " center=", collision.position, " fitted=", fitted.size)
	return true
