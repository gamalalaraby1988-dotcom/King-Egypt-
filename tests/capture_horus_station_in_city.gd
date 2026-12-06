extends SceneTree

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	if packed == null:
		push_error("Could not load production main scene")
		quit(1)
		return
	root.size = Vector2i(1600, 900)
	var city := packed.instantiate()
	root.add_child(city)
	current_scene = city
	for _i in range(18):
		await process_frame

	var station := _find_named(city, "HorusGasStationGLB")
	if station == null:
		push_error("HorusGasStationGLB is missing from production city scene")
		quit(1)
		return

	for layer in city.find_children("*", "CanvasLayer", true, false):
		(layer as CanvasLayer).visible = false

	var camera := Camera3D.new()
	camera.name = "HorusInCityCaptureCamera"
	camera.fov = 48.0
	city.add_child(camera)
	camera.global_position = Vector3(-119.0, 20.0, 91.0)
	camera.look_at(Vector3(-148.0, 3.5, 57.0), Vector3.UP)
	camera.make_current()
	for _i in range(16):
		await process_frame
	RenderingServer.force_draw(false)
	await process_frame

	var image := root.get_texture().get_image()
	if image.is_empty():
		push_error("Rendered city viewport is empty")
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute("artifacts")
	var error := image.save_png("artifacts/horus_gas_station_inside_city.png")
	if error != OK:
		push_error("Could not save in-city screenshot: %s" % error)
		quit(1)
		return
	print("HORUS_IN_CITY_SCREENSHOT status=passed size=", image.get_width(), "x", image.get_height())
	quit(0)

func _find_named(node: Node, target: String) -> Node3D:
	if node.name == target and node is Node3D:
		return node as Node3D
	for child in node.get_children():
		var found := _find_named(child, target)
		if found != null:
			return found
	return null
