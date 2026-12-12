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

	var target := station.global_position + Vector3(0.0, 2.5, 0.0)
	var camera := Camera3D.new()
	camera.name = "HorusInCityCaptureCamera"
	camera.fov = 38.0
	city.add_child(camera)
	camera.global_position = station.global_position + Vector3(18.0, 9.0, -22.0)
	camera.look_at(target, Vector3.UP)
	camera.make_current()
	for _i in range(16):
		await process_frame
	RenderingServer.force_draw(false)
	await process_frame
	if not _save_view("artifacts/horus_gas_station_front_three_quarter.png"):
		quit(1)
		return

	camera.fov = 28.0
	camera.global_position = station.global_position + Vector3(0.0, 23.0, 0.01)
	camera.look_at(station.global_position, Vector3.FORWARD)
	for _i in range(12):
		await process_frame
	RenderingServer.force_draw(false)
	await process_frame
	if not _save_view("artifacts/horus_gas_station_top_view.png"):
		quit(1)
		return

	print("HORUS_IN_CITY_SCREENSHOT status=passed views=front_three_quarter,top")
	quit(0)

func _save_view(path: String) -> bool:
	var image := root.get_texture().get_image()
	if image.is_empty():
		push_error("Rendered city viewport is empty")
		return false
	DirAccess.make_dir_recursive_absolute("artifacts")
	var error := image.save_png(path)
	if error != OK:
		push_error("Could not save screenshot %s: %s" % [path, error])
		return false
	return true

func _find_named(node: Node, target: String) -> Node3D:
	if node.name == target and node is Node3D:
		return node as Node3D
	for child in node.get_children():
		var found := _find_named(child, target)
		if found != null:
			return found
	return null
