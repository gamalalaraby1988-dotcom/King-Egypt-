extends SceneTree

const OUTPUT := "artifacts/modern_four_lane_road_test.png"

func _initialize() -> void:
	call_deferred("_build_preview")

func _build_preview() -> void:
	var color_path := OS.get_environment("ASPHALT_COLOR_PATH")
	var normal_path := OS.get_environment("ASPHALT_NORMAL_PATH")
	var roughness_path := OS.get_environment("ASPHALT_ROUGHNESS_PATH")
	if color_path.is_empty() or normal_path.is_empty() or roughness_path.is_empty():
		push_error("MODERN_FOUR_LANE_ROAD_PREVIEW failed: Asphalt032 texture paths are missing")
		quit(1)
		return

	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color("#A0A4A6")
	asphalt.albedo_texture = _load_texture(color_path)
	asphalt.normal_enabled = true
	asphalt.normal_texture = _load_texture(normal_path)
	asphalt.normal_scale = 0.16
	asphalt.roughness = 0.96
	asphalt.roughness_texture = _load_texture(roughness_path)
	asphalt.uv1_scale = Vector3(7.0, 32.0, 1.0)

	var world := Node3D.new()
	world.name = "ModernFourLaneRoadTest"
	root.add_child(world)

	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.69, 0.75, 0.79)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.81, 0.83)
	env.ambient_light_energy = 0.8
	environment.environment = env
	world.add_child(environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.15
	world.add_child(sun)

	var sidewalk := _material(Color("#C8B99F"), 0.92)
	var curb := _material(Color("#E1D5C1"), 0.88)
	var marking := _material(Color("#F4F1E9"), 0.86)
	var median_mat := _material(Color("#B6A58A"), 0.9)
	var dark_median := _material(Color("#59635B"), 0.95)
	var ground := _material(Color("#A9A397"), 1.0)
	_box(world, "PreviewGround", Vector3(120.0, 0.16, 112.0), Vector3(0.0, -0.25, 0.0), ground)
	_box(world, "AsphaltFourLaneCarriageway", Vector3(15.2, 0.18, 76.0), Vector3(0, 0.0, 0), asphalt)
	_box(world, "LeftSidewalk", Vector3(3.0, 0.28, 76.0), Vector3(-9.1, 0.02, 0), sidewalk)
	_box(world, "RightSidewalk", Vector3(3.0, 0.28, 76.0), Vector3(9.1, 0.02, 0), sidewalk)
	_box(world, "LeftCurb", Vector3(0.22, 0.32, 76.0), Vector3(-7.6, 0.08, 0), curb)
	_box(world, "RightCurb", Vector3(0.22, 0.32, 76.0), Vector3(7.6, 0.08, 0), curb)
	_box(world, "CentralMedian", Vector3(1.15, 0.32, 76.0), Vector3(0, 0.18, 0), median_mat)
	_box(world, "MedianInset", Vector3(0.72, 0.035, 70.0), Vector3(0, 0.36, 0), dark_median)

	for lane_x in [-4.1, 4.1]:
		for dash_index in range(15):
			var z := -34.0 + float(dash_index) * 4.8
			_box(world, "DashedLaneMarking", Vector3(0.12, 0.025, 2.5), Vector3(lane_x, 0.105, z), marking)
	for edge_x in [-7.25, 7.25]:
		_box(world, "SolidRoadEdgeLine", Vector3(0.14, 0.025, 76.0), Vector3(edge_x, 0.105, 0), marking)

	for crossing_z in [-20.0, 20.0]:
		for stripe_index in range(12):
			var x := -6.65 + float(stripe_index) * 1.2
			_box(world, "PedestrianCrossingStripe", Vector3(0.72, 0.028, 3.0), Vector3(x, 0.11, crossing_z), marking)

	for side in [-1.0, 1.0]:
		for joint_index in range(19):
			var z := -36.0 + float(joint_index) * 4.0
			_box(world, "SidewalkJoint", Vector3(2.75, 0.012, 0.035), Vector3(side * 9.1, 0.17, z), curb)

	var camera := Camera3D.new()
	camera.name = "RoadPreviewCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 105.0
	world.add_child(camera)
	camera.global_position = Vector3(34.0, 58.0, 62.0)
	camera.look_at(Vector3(0.0, 0.0, 0.0), Vector3.UP)
	camera.current = true

	await process_frame
	await process_frame
	DirAccess.make_dir_recursive_absolute("artifacts")
	var image := get_root().get_texture().get_image()
	if image == null or image.is_empty():
		push_error("MODERN_FOUR_LANE_ROAD_PREVIEW failed: viewport image is empty")
		quit(1)
		return
	var save_error := image.save_png(OUTPUT)
	if save_error != OK:
		push_error("MODERN_FOUR_LANE_ROAD_PREVIEW failed: save_png error %s" % save_error)
		quit(1)
		return
	print("MODERN_FOUR_LANE_ROAD_PREVIEW status=passed lanes=4 asphalt=Asphalt032 maps=Color+NormalGL+Roughness")
	quit(0)

func _load_texture(path: String) -> Texture2D:
	var image := Image.new()
	var error := image.load(path)
	if error != OK:
		push_error("Could not load asphalt texture: %s" % path)
		quit(1)
		return null
	return ImageTexture.create_from_image(image)

func _material(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material

func _box(parent: Node3D, label: String, dimensions: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(instance)
	return instance
