# Captures the imported Jeep with the complete in-game Player scene seated in the driver position.
extends SceneTree
## Uses the same Player root and AvatarVisual hierarchy as the live city scene.
const OUTPUT_DIRECTORY := "res://artifacts"
const VEHICLE_SCENE := preload("res://scenes/vehicle.tscn")
const PLAYER_SCENE := preload("res://scenes/player.tscn")

func _initialize() -> void:
	call_deferred("_capture")

func _capture() -> void:
	root.size = Vector2i(1280, 900)
	var world := Node3D.new()
	world.name = "JeepDriverSeatPreviewWorld"
	root.add_child(world)

	var environment := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("#202733")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("#c8d2df")
	env.ambient_light_energy = 0.7
	environment.environment = env
	world.add_child(environment)

	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-35.0, -35.0, 0.0)
	key.light_energy = 1.6
	world.add_child(key)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-18.0, 145.0, 0.0)
	fill.light_energy = 0.8
	world.add_child(fill)

	var vehicle := VEHICLE_SCENE.instantiate() as CharacterBody3D
	if vehicle == null:
		push_error("Jeep driver preview: vehicle scene could not be instantiated.")
		quit(1)
		return
	world.add_child(vehicle)
	vehicle.call("set_vehicle_model", "jeep_renegade_2016")
	await process_frame
	var marker := vehicle.get_node_or_null("SeatMarkers/driver") as Marker3D
	if marker == null or vehicle.get_node_or_null("ImportedVehicleModel") == null:
		push_error("Jeep driver preview: driver marker or imported GLB is missing.")
		quit(1)
		return

	var player := PLAYER_SCENE.instantiate() as CharacterBody3D
	if player == null:
		push_error("Jeep driver preview: complete Player scene could not be instantiated.")
		quit(1)
		return
	player.name = "ActualGamePlayer"
	world.add_child(player)
	player.set_physics_process(false)
	player.collision_layer = 0
	player.collision_mask = 0
	player.global_transform = marker.global_transform
	var player_camera := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if is_instance_valid(player_camera):
		player_camera.current = false
	var avatar_visual := player.get_node_or_null("AvatarVisual") as Node3D
	if not is_instance_valid(avatar_visual):
		push_error("Jeep driver preview: Player scene has no AvatarVisual child.")
		quit(1)
		return
	if avatar_visual.has_method("set_motion_state"):
		avatar_visual.call("set_motion_state", "sit", 0.0)

	var camera := Camera3D.new()
	camera.fov = 42.0
	world.add_child(camera)
	camera.position = Vector3(5.8, 3.2, -7.2)
	camera.look_at(Vector3(0.0, 1.05, -0.05), Vector3.UP)
	camera.make_current()
	await _save_preview("jeep_renegade_driver_seat_exterior.png")
	if not is_inside_tree():
		return

	camera.position = Vector3(2.0, 2.1, -3.6)
	camera.fov = 55.0
	camera.look_at(Vector3(0.0, 1.05, -0.35), Vector3.UP)
	await _save_preview("jeep_renegade_driver_seat_cabin.png")
	if not is_inside_tree():
		return
	print("JEEP_RENEGADE_DRIVER_SEAT_PREVIEW_RESULT glb=loaded player_scene=complete pose=sit images=2 status=captured")
	quit(0)

func _save_preview(file_name: String) -> void:
	for _frame in range(10):
		await process_frame
	RenderingServer.force_draw(false)
	await process_frame
	var image := root.get_texture().get_image()
	if image.is_empty():
		push_error("Jeep driver preview render returned an empty image: " + file_name)
		quit(1)
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUTPUT_DIRECTORY))
	var output := ProjectSettings.globalize_path(OUTPUT_DIRECTORY.path_join(file_name))
	if image.save_png(output) != OK:
		push_error("Could not save Jeep driver preview: " + output)
		quit(1)
		return
	print("Saved Jeep driver seat preview: ", output)
