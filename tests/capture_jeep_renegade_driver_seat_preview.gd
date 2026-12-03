# Captures the imported Jeep and seated in-game avatar from multiple views.
extends SceneTree
## Renders the real Jeep Renegade GLB with the game's actual avatar in the driver seat.
const OUTPUT_DIRECTORY := "res://artifacts"
const VEHICLE_SCENE := preload("res://scenes/vehicle.tscn")
const AVATAR_SCENE := preload("res://scenes/characters/avatar_visual.tscn")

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

	var avatar := AVATAR_SCENE.instantiate() as Node3D
	if avatar == null:
		push_error("Jeep driver preview: actual avatar scene could not be instantiated.")
		quit(1)
		return
	avatar.name = "ActualDriverAvatar"
	world.add_child(avatar)
	avatar.position = marker.global_position
	avatar.rotation = vehicle.rotation
	if avatar.has_method("set_motion_state"):
		avatar.call("set_motion_state", "sit", 0.0)
	elif avatar.has_node("AvatarVisual") and avatar.get_node("AvatarVisual").has_method("set_motion_state"):
		avatar.get_node("AvatarVisual").call("set_motion_state", "sit", 0.0)

	var camera := Camera3D.new()
	camera.fov = 42.0
	world.add_child(camera)
	camera.position = Vector3(5.8, 3.2, -7.2)
	camera.look_at(Vector3(0.0, 1.05, -0.05), Vector3.UP)
	camera.make_current()
	await _save_preview("jeep_renegade_driver_seat_exterior.png")

	camera.position = Vector3(2.0, 2.1, -3.6)
	camera.fov = 55.0
	camera.look_at(Vector3(0.0, 1.05, -0.35), Vector3.UP)
	await _save_preview("jeep_renegade_driver_seat_cabin.png")
	print("JEEP_RENEGADE_DRIVER_SEAT_PREVIEW_RESULT glb=loaded avatar=actual_game_scene pose=sit images=2 status=captured")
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
