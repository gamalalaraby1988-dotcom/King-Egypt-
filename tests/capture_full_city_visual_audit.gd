extends SceneTree

const OUTPUT_DIR := "artifacts/city_visual_audit"

func _initialize() -> void:
	call_deferred("_capture_city")

func _capture_city() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("Could not load production main scene")
		quit(1)
		return

	root.size = Vector2i(1600, 900)
	var city := packed.instantiate()
	root.add_child(city)
	current_scene = city

	for _i in range(24):
		await process_frame

	for layer in city.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false

	var camera := Camera3D.new()
	camera.name = "CityVisualAuditCamera"
	camera.fov = 60.0
	city.add_child(camera)
	camera.make_current()

	var views := [
		{
			"name": "01_city_aerial_overview",
			"position": Vector3(0.0, 185.0, 190.0),
			"target": Vector3(0.0, 0.0, 45.0),
			"fov": 62.0
		},
		{
			"name": "02_royal_city_ground_level",
			"position": Vector3(0.0, 13.0, 35.0),
			"target": Vector3(0.0, 2.0, -105.0),
			"fov": 68.0
		},
		{
			"name": "03_northern_beach_and_sea",
			"position": Vector3(0.0, 5.0, -510.0),
			"target": Vector3(0.0, -0.05, -660.0),
			"fov": 58.0
		},
		{
			"name": "04_main_road_surface",
			"position": Vector3(-28.0, 4.5, -292.0),
			"target": Vector3(28.0, 0.0, -315.0),
			"fov": 58.0
		},
		{
			"name": "05_sand_and_terrain_detail",
			"position": Vector3(72.0, 3.5, 250.0),
			"target": Vector3(92.0, 0.0, 290.0),
			"fov": 58.0
		},
		{
			"name": "06_sky_and_horizon",
			"position": Vector3(0.0, 80.0, 0.0),
			"target": Vector3(0.0, 110.0, -200.0),
			"fov": 72.0
		}
	]

	DirAccess.make_dir_recursive_absolute(OUTPUT_DIR)
	for view in views:
		camera.fov = float(view["fov"])
		camera.global_position = view["position"]
		camera.look_at(view["target"], Vector3.UP)
		camera.make_current()
		for _i in range(18):
			await process_frame
		RenderingServer.force_draw(false)
		await process_frame
		var image := root.get_texture().get_image()
		if image.is_empty():
			push_error("Empty viewport for audit view: " + str(view["name"]))
			quit(1)
			return
		var path := OUTPUT_DIR + "/" + str(view["name"]) + ".png"
		var error := image.save_png(path)
		if error != OK:
			push_error("Could not save audit view %s: %s" % [path, error])
			quit(1)
			return
		print("CITY_VISUAL_AUDIT_CAPTURE name=%s path=%s size=%sx%s" % [
			str(view["name"]), path, image.get_width(), image.get_height()
		])

	print("CITY_VISUAL_AUDIT status=passed views=%d" % views.size())
	quit(0)
