extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var hud_path := "res://scripts/city_hud.gd"
	var hud_script := load(hud_path) as Script
	if hud_script == null:
		_fail("Vehicle store HUD script could not be parsed.")
		return
	var hud_source := FileAccess.get_file_as_string(hud_path)
	for required_ui_token in ["ألوان Suzuki Carry", "_select_suzuki_carry_color_from_phone", "VehicleStoreManager.select_suzuki_carry_color", "get_selected_suzuki_carry_color"]:
		if not hud_source.contains(required_ui_token):
			_fail("Suzuki Carry color store UI is missing: " + required_ui_token)
			return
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
		"S_Boya.001",
		"S_Boya.002"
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
	if not collision.shape is BoxShape3D:
		_fail("Suzuki Carry fitted collision is not a BoxShape3D.")
		return
	var fitted_size := (collision.shape as BoxShape3D).size
	if fitted_size.is_equal_approx(Vector3(2.0, 1.0, 4.0)):
		_fail("Suzuki Carry still uses the generic vehicle collision dimensions.")
		return
	if fitted_size.x < 0.6 or fitted_size.x > 3.6 or fitted_size.y < 0.5 or fitted_size.y > 3.6 or fitted_size.z < 1.0 or fitted_size.z > 7.0:
		_fail("Suzuki Carry fitted collision dimensions are outside safe limits: " + str(fitted_size))
		return

	var body_paint_surfaces := 0
	var lamp_material_names := ["SuzukiCarry_Realistic_White_Headlamp", "SuzukiCarry_Realistic_Amber_Signal", "SuzukiCarry_Realistic_Red_TailLamp"]
	for mesh in runtime_meshes:
		if mesh.mesh == null:
			continue
		for surface_index in range(mesh.mesh.get_surface_count()):
			var material := mesh.get_active_material(surface_index)
			if material != null and material.resource_name in ["S_Boya.001", "S_Boya.002"]:
				body_paint_surfaces += 1
	if body_paint_surfaces == 0:
		_fail("Suzuki Carry body paint surface was not found at runtime.")
		return
	if not vehicle.call("set_suzuki_carry_color", "burgundy"):
		_fail("Suzuki Carry burgundy body color could not be applied.")
		return
	var burgundy_surfaces := 0
	for mesh in runtime_meshes:
		if mesh.mesh == null:
			continue
		for surface_index in range(mesh.mesh.get_surface_count()):
			var source_material := mesh.mesh.surface_get_material(surface_index)
			if source_material != null and source_material.resource_name in ["S_Boya.001", "S_Boya.002"]:
				var override_material := mesh.get_surface_override_material(surface_index) as StandardMaterial3D
				if override_material != null and override_material.albedo_color.is_equal_approx(Color(0.32, 0.018, 0.065, 1.0)) and override_material.albedo_texture == null:
					burgundy_surfaces += 1
	if burgundy_surfaces == 0:
		_fail("Burgundy body color was not applied to S Boya surfaces.")
		return
	if not vehicle.call("set_suzuki_carry_color", "white"):
		_fail("Suzuki Carry white body color could not be applied.")
		return
	var white_surfaces := 0
	for mesh in runtime_meshes:
		if mesh.mesh == null:
			continue
		for surface_index in range(mesh.mesh.get_surface_count()):
			var source_material := mesh.mesh.surface_get_material(surface_index)
			if source_material != null and source_material.resource_name in ["S_Boya.001", "S_Boya.002"]:
				var white_override := mesh.get_surface_override_material(surface_index) as StandardMaterial3D
				if white_override != null and white_override.albedo_color.is_equal_approx(Color(0.92, 0.92, 0.88, 1.0)) and white_override.albedo_texture == null:
					white_surfaces += 1
	if white_surfaces == 0:
		_fail("Suzuki Carry white paint did not clear the baked blue albedo texture.")
		return
	for material_name in lamp_material_names:
		var lamp_found := false
		for mesh in runtime_meshes:
			if mesh.mesh == null:
				continue
			for surface_index in range(mesh.mesh.get_surface_count()):
				var material := mesh.get_active_material(surface_index)
				if material != null and material.resource_name == material_name:
					lamp_found = true
		if not lamp_found:
			_fail("Lamp material disappeared after burgundy paint: " + material_name)
			return
	print("SUZUKI_CARRY_CONTRACT_RESULT glb=loaded materials=passed runtime_model=loaded collision=fitted white_paint=passed burgundy_option=passed lamps=preserved mesh_count=", runtime_meshes.size(), " status=passed")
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
