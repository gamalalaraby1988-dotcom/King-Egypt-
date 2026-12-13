extends SceneTree

func _initialize() -> void:
	call_deferred("_run_contract")

func _run_contract() -> void:
	var packed := load("res://scenes/shop_vehicle_showroom.tscn") as PackedScene
	if packed == null:
		_fail("vehicle showroom scene did not load")
		return
	var showroom := packed.instantiate()
	root.add_child(showroom)
	await process_frame
	await process_frame
	var camera := showroom.get_node_or_null("VehicleShowroomCamera") as Camera3D
	if not is_instance_valid(camera) or not camera.current:
		_fail("vehicle showroom camera is missing or not current")
		return
	if showroom.get_node_or_null("RoyalVehiclePlatform") == null:
		_fail("royal vehicle platform is missing")
		return
	var ids: Array[String] = [
		"volkswagen_beetle_1963_ivory",
		"volkswagen_beetle_1963_blue",
		"volkswagen_beetle_1963_red",
		"volkswagen_beetle_1963_mint",
		"jeep_compass_2021",
		"jeep_renegade_2016"
	]
	for vehicle_id in ids:
		var loaded: bool = await showroom.select_vehicle_for_preview(vehicle_id)
		if not loaded:
			_fail("vehicle model failed to load: " + vehicle_id)
			return
		var vehicle_root := showroom.get_node_or_null("VehiclePreview_" + vehicle_id)
		if vehicle_root == null:
			_fail("vehicle preview root is missing: " + vehicle_id)
			return
		var mesh_count := _count_meshes(vehicle_root)
		print("VEHICLE_DIAGNOSTIC id=", vehicle_id, " root_type=", vehicle_root.get_class(), " meshes=", mesh_count, " children=", vehicle_root.get_child_count())
		if mesh_count < 1:
			_dump_tree(vehicle_root, 0)
			_fail("vehicle preview has no renderable mesh instances: " + vehicle_id)
			return
	print("SHOP_VEHICLE_SHOWROOM_RESULT status=passed vehicles=", ids.size())
	quit(0)

func _count_meshes(node: Node) -> int:
	var count := 1 if node is MeshInstance3D and (node as MeshInstance3D).mesh != null else 0
	for child in node.get_children():
		count += _count_meshes(child)
	return count

func _dump_tree(node: Node, depth: int) -> void:
	print("VEHICLE_NODE ", " ".repeat(depth), node.name, " class=", node.get_class())
	for child in node.get_children():
		_dump_tree(child, depth + 1)

func _fail(reason: String) -> void:
	push_error("SHOP_VEHICLE_SHOWROOM_RESULT status=failed reason=" + reason)
	quit(1)
