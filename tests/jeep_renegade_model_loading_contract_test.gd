extends SceneTree

func _initialize() -> void:
	call_deferred("_run_jeep_model_loading_contract")

func _run_jeep_model_loading_contract() -> void:
	var failures: Array[String] = []
	const MODEL_PATH := "res://assets/models/jeep-renegade-2016.glb"
	if not FileAccess.file_exists(MODEL_PATH):
		push_error("Jeep model loading contract: source GLB is missing.")
		quit(1)
		return
	var packed := load("res://scenes/vehicle.tscn") as PackedScene
	if packed == null:
		push_error("Jeep model loading contract: vehicle scene failed to load.")
		quit(1)
		return
	var vehicle := packed.instantiate() as CharacterBody3D
	if vehicle == null:
		push_error("Jeep model loading contract: vehicle root is not CharacterBody3D.")
		quit(1)
		return
	root.add_child(vehicle)
	await process_frame

	if not vehicle.has_method("set_vehicle_model"):
		failures.append("Vehicle controller does not expose set_vehicle_model.")
	else:
		vehicle.call("set_vehicle_model", "jeep_renegade_2016")
		await process_frame

	var imported_root := vehicle.get_node_or_null("ImportedVehicleModel") as Node3D
	if imported_root == null:
		failures.append("ImportedVehicleModel root was not created.")
	elif _count_mesh_instances(imported_root) == 0:
		failures.append("Jeep GLB loaded without any MeshInstance3D nodes.")
	if str(vehicle.get("_active_vehicle_model_id")) != "jeep_renegade_2016":
		failures.append("Active vehicle model ID was not set to jeep_renegade_2016.")

	var collision := vehicle.get_node_or_null("CollisionShape3D") as CollisionShape3D
	var box := collision.shape as BoxShape3D if is_instance_valid(collision) else null
	if box == null:
		failures.append("Jeep collision box was not assigned.")
	elif box.size.distance_to(Vector3(2.30, 2.03, 4.93)) > 0.01:
		failures.append("Jeep collision box dimensions differ from the configured dimensions.")

	var placeholder_names := ["Body", "CabinRoof", "CabinPillarFrontLeft", "CabinPillarFrontRight", "CabinPillarRearLeft", "CabinPillarRearRight", "SideGlassLeft", "SideGlassRight", "FrontWindshield", "RearWindow"]
	for mesh_name in placeholder_names:
		var placeholder := vehicle.get_node_or_null(mesh_name) as MeshInstance3D
		if placeholder == null:
			failures.append("Missing procedural placeholder mesh: %s." % mesh_name)
		elif placeholder.visible:
			failures.append("Procedural placeholder remained visible after Jeep model load: %s." % mesh_name)

	vehicle.queue_free()
	if failures.is_empty():
		print("JEEP_RENEGADE_MODEL_LOADING_RESULT glb=loaded meshes=present collision=configured placeholders=hidden status=passed")
		quit(0)
	else:
		for failure in failures:
			push_error("Jeep model loading contract: " + failure)
		push_error("Jeep model loading contract failed: %d assertion(s)." % failures.size())
		quit(1)

func _count_mesh_instances(node: Node) -> int:
	var count := 1 if node is MeshInstance3D else 0
	for child in node.get_children():
		count += _count_mesh_instances(child)
	return count
