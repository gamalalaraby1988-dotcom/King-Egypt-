extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var glb_path := "res://assets/models/suzuki-carry.glb"
	if not FileAccess.file_exists(glb_path):
		_fail("Suzuki Carry GLB file is missing.")
		return
	var packed_glb := load(glb_path) as PackedScene
	if packed_glb == null:
		_fail("Suzuki Carry GLB did not import as a PackedScene.")
		return
	var glb_root := packed_glb.instantiate()
	if glb_root == null:
		_fail("Suzuki Carry GLB could not be instantiated.")
		return
	var glb_meshes: Array[MeshInstance3D] = []
	_collect_meshes(glb_root, glb_meshes)
	if glb_meshes.is_empty():
		_fail("Suzuki Carry GLB contains no MeshInstance3D nodes.")
		return
	var required_materials := [
		"SuzukiCarry_Realistic_White_Headlamp",
		"SuzukiCarry_Realistic_Amber_Signal",
		"SuzukiCarry_Realistic_Red_TailLamp",
		"S Boya"
	]
	var found := {}
	for mesh in glb_meshes:
		if mesh.mesh == null:
			continue
		for surface_index in range(mesh.mesh.get_surface_count()):
			var material := mesh.get_active_material(surface_index)
			if material != null:
				found[material.resource_name] = true
	for material_name in required_materials:
		if not found.has(material_name):
			_fail("Suzuki Carry GLB is missing expected material: " + material_name)
			return
	glb_root.free()

	var vehicle_packed := load("res://scenes/vehicle.tscn") as PackedScene
	if vehicle_packed == null:
		_fail("Vehicle controller scene could not be loaded.")
		return
	var vehicle := vehicle_packed.instantiate() as CharacterBody3D
	if vehicle == null:
		_fail("Vehicle controller scene did not instantiate as CharacterBody3D.")
		return
	root.add_child(vehicle)
	vehicle.call("set_vehicle_model", "suzuki_carry")
	await process_frame
	var imported_root := vehicle.get_node_or_null("ImportedVehicleModel") as Node3D
	if imported_root == null:
		_fail("Vehicle controller did not create ImportedVehicleModel for Suzuki Carry.")
		return
	var runtime_meshes: Array[MeshInstance3D] = []
	_collect_meshes(imported_root, runtime_meshes)
	if runtime_meshes.is_empty():
		_fail("Suzuki Carry runtime model has no visible mesh instances.")
		return
	var collision := vehicle.get_node_or_null("CollisionShape3D") as CollisionShape3D
	if collision == null or collision.shape == null:
		_fail("Suzuki Carry vehicle has no collision shape.")
		return
	print("SUZUKI_CARRY_CONTRACT_RESULT glb=loaded materials=passed runtime_model=loaded collision=present mesh_count=", runtime_meshes.size(), " status=passed")
	vehicle.queue_free()
	quit(0)

func _collect_meshes(node: Node, output: Array[MeshInstance3D]) -> void:
	if node is MeshInstance3D:
		output.append(node as MeshInstance3D)
	for child in node.get_children():
		_collect_meshes(child, output)

func _fail(message: String) -> void:
	push_error(message)
	print("SUZUKI_CARRY_CONTRACT_RESULT status=failed reason=", message)
	quit(1)
