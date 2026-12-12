extends SceneTree

const OUTPUT := "artifacts/modern_four_lane_road_scene.png"

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var packed := load("res://scenes/roads/modern_four_lane_road.tscn") as PackedScene
	if packed == null:
		push_error("ROAD_SCENE_PREVIEW failed: scene could not load")
		quit(1)
		return

	var viewport := SubViewport.new()
	viewport.size = Vector2i(1280, 720)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(viewport)

	var world := Node3D.new()
	viewport.add_child(world)

	var environment_node := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.69, 0.75, 0.79)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.81, 0.83)
	env.ambient_light_energy = 0.8
	environment_node.environment = env
	world.add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -28.0, 0.0)
	sun.light_energy = 1.15
	world.add_child(sun)

	var ground_mesh := MeshInstance3D.new()
	var ground_box := BoxMesh.new()
	ground_box.size = Vector3(120.0, 0.16, 112.0)
	ground_mesh.mesh = ground_box
	ground_mesh.position = Vector3(0.0, -0.25, 0.0)
	var ground_material := StandardMaterial3D.new()
	ground_material.albedo_color = Color("#A9A397")
	ground_material.roughness = 1.0
	ground_mesh.material_override = ground_material
	world.add_child(ground_mesh)

	var road := packed.instantiate()
	world.add_child(road)
	await process_frame
	if road.get_child_count() < 20:
		push_error("ROAD_SCENE_PREVIEW failed: road geometry did not build; children=%d" % road.get_child_count())
		quit(1)
		return

	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 58.0
	camera.position = Vector3(0.0, 62.0, 0.0)
	camera.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	world.add_child(camera)
	camera.make_current()

	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var viewport_image := viewport.get_texture().get_image()
	if viewport_image == null or viewport_image.is_empty():
		push_error("ROAD_SCENE_PREVIEW failed: empty subviewport")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("artifacts")
	var err := viewport_image.save_png(OUTPUT)
	if err != OK:
		push_error("ROAD_SCENE_PREVIEW failed: PNG save error %s" % err)
		quit(1)
		return
	print("ROAD_SCENE_PREVIEW road_children=%d camera_current=%s image=%s" % [road.get_child_count(), camera.is_current(), viewport_image.get_size()])
	print("ROAD_SCENE_PREVIEW status=passed source=scenes/roads/modern_four_lane_road.tscn")
	quit(0)
