extends SceneTree

var _failures := 0
const ROOM_CASES := [
	{"path":"res://scenes/palace/throne_hall.tscn","root":"ThroneHall","portal":"ThroneHallDoor","target":"throne","expected":["ThroneDais","ThroneSeat"]},
	{"path":"res://scenes/palace/celebration_hall.tscn","root":"CelebrationHall","portal":"CelebrationHallDoor","target":"celebration","expected":["CelebrationTable_0","CelebrationTable_1","CelebrationTable_2"]},
	{"path":"res://scenes/palace/european_casino.tscn","root":"EuropeanCasino","portal":"EuropeanCasinoDoor","target":"casino","expected":["vip_royal_classic","vip_diamond_royale","vip_golden_crown"]},
	{"path":"res://scenes/palace/vip_lounge.tscn","root":"VIPLounge","portal":"VIPLoungeDoor","target":"vip","expected":["VIPSofa_0","VIPSofa_1"]},
	{"path":"res://scenes/palace/indoor_garden.tscn","root":"IndoorGarden","portal":"IndoorGardenDoor","target":"garden","expected":["GardenPlanter_0","GardenPlant_0","GardenPlanter_1","GardenPlant_1","GardenPlanter_2","GardenPlant_2"]}
]


func _initialize() -> void:
	call_deferred("_run_test")

func _test_transition_transform_contract() -> void:
	var main_source := FileAccess.get_file_as_string("res://scripts/main.gd")
	_expect(not main_source.is_empty(), "main.gd is readable for palace transition contract checks")
	if main_source.is_empty():
		return
	_expect(main_source.contains("interior_return_transform = body.global_transform"), "building entry saves the player complete outside transform")
	_expect(main_source.contains("body.global_transform = interior_return_transform"), "building exit restores the player complete outside transform")
	_expect(main_source.contains("palace_hub_return_transform = body.global_transform"), "palace doorway entry saves the complete lobby transform")
	_expect(main_source.contains("body.global_transform = palace_hub_return_transform"), "room return restores the complete lobby transform and facing direction")
	_expect(main_source.contains("body.velocity = Vector3.ZERO"), "palace transitions clear residual player velocity")


func _test_royal_palace_asset_contract() -> void:
	const palace_asset_path := "res://assets/models/royal-palace/villa04_royal_white_gold.FBX"
	_expect(FileAccess.file_exists(palace_asset_path), "derived white-and-gold palace FBX source file exists in the palace branch")
	if not FileAccess.file_exists(palace_asset_path):
		return
	var palace_scene := load(palace_asset_path) as PackedScene
	_expect(palace_scene != null, "derived palace FBX imports as a PackedScene")
	if palace_scene == null:
		return
	var palace_root := palace_scene.instantiate() as Node3D
	_expect(palace_root != null, "derived palace FBX instantiates as Node3D")
	if palace_root == null:
		return
	var mesh_count := 0
	var surface_count := 0
	var assigned_material_count := 0
	var pending: Array[Node] = [palace_root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		for child in node.get_children():
			pending.append(child)
		if node is MeshInstance3D:
			var mesh_instance := node as MeshInstance3D
			if mesh_instance.mesh == null:
				continue
			mesh_count += 1
			for surface_index in range(mesh_instance.mesh.get_surface_count()):
				surface_count += 1
				if mesh_instance.get_active_material(surface_index) != null:
					assigned_material_count += 1
	_expect(mesh_count > 0, "derived palace keeps its imported mesh geometry")
	_expect(surface_count > 0, "derived palace retains material surfaces")
	_expect(assigned_material_count > 0, "derived palace has imported materials assigned to its surfaces")
	palace_root.free()


func _run_test() -> void:
	_test_royal_palace_asset_contract()
	_test_transition_transform_contract()
	var light_bar_probe := Node3D.new()
	light_bar_probe.set_script(load("res://scripts/palace_proximity_light_bar.gd"))
	_expect(is_equal_approx(float(light_bar_probe.get("local_offset").y), 0.9), "default palace light strip height matches player mid-body")
	light_bar_probe.free()
	var light_test_scene := Node3D.new()
	light_test_scene.name = "PalaceLightBarTestScene"
	root.add_child(light_test_scene)
	current_scene = light_test_scene
	var test_player := Node3D.new()
	test_player.name = "Player"
	light_test_scene.add_child(test_player)
	var runtime_light_bar := Node3D.new()
	runtime_light_bar.set_script(load("res://scripts/palace_proximity_light_bar.gd"))
	runtime_light_bar.set("interaction_radius", 3.6)
	light_test_scene.add_child(runtime_light_bar)
	await process_frame
	runtime_light_bar.call("_process", 1.0)
	_expect(bool(runtime_light_bar.get_node("HorizontalLightStrip").visible), "light strip becomes visible when player approaches")
	_expect(float(runtime_light_bar.get("_visibility_alpha")) > 0.99, "light strip fades fully in near player")
	test_player.position = Vector3(20.0, 0.0, 0.0)
	runtime_light_bar.call("_process", 1.0)
	_expect(not bool(runtime_light_bar.get_node("HorizontalLightStrip").visible), "light strip disappears after player leaves")
	_expect(float(runtime_light_bar.get("_visibility_alpha")) < 0.01, "light strip fades fully out away from player")
	light_test_scene.queue_free()
	await process_frame
	current_scene = null
	for definition in ROOM_CASES:
		var packed := load(str(definition["path"])) as PackedScene
		_expect(packed != null, "%s loads as a PackedScene" % str(definition["path"]))
		if packed == null:
			continue
		var room := packed.instantiate() as Node3D
		_expect(room != null, "%s root is Node3D" % str(definition["path"]))
		if room == null:
			continue
		root.add_child(room)
		await process_frame
		for node_name in definition["expected"]:
			_expect(room.get_node_or_null(str(node_name)) != null, "%s preserves %s" % [str(definition["root"]), str(node_name)])
		var portal := room.get_node_or_null(str(definition["portal"])) as Node3D
		_expect(portal != null, "%s has its bidirectional portal" % str(definition["root"]))
		if portal != null:
			_expect(portal.is_in_group("city_interactables"), "%s portal remains in city_interactables" % str(definition["root"]))
			_expect(str(portal.get_meta("palace_portal_target", "")) == str(definition["target"]), "%s keeps its portal target metadata" % str(definition["root"]))
			_expect(portal.has_meta("palace_room_center"), "%s keeps its room-center return metadata" % str(definition["root"]))
			_expect(str(portal.get_meta("palace_portal_side", "")) == "room", "%s doorway is marked as the room-side return portal" % str(definition["root"]))
			var light_bar := portal.get_node_or_null("PalaceProximityLightBar") as Node3D
			_expect(light_bar != null, "%s return portal has a proximity light strip" % str(definition["root"]))
			_expect(portal.get_node_or_null("PortalMarker") == null, "%s has no vertical marker or curtain covering the doorway" % str(definition["root"]))
			if light_bar != null:
				_expect(light_bar.get_script() != null and light_bar.has_method("_process"), "%s light strip has proximity visibility behavior" % str(definition["root"]))
				_expect(is_equal_approx(float(light_bar.get("local_offset").y), 0.9), "%s light strip is aligned with the player's mid-body height" % str(definition["root"]))
				_expect(float(light_bar.get("fade_speed")) > 0.0, "%s light strip fades smoothly when approaching or leaving" % str(definition["root"]))
				var strip := light_bar.get_node_or_null("HorizontalLightStrip") as MeshInstance3D
				_expect(strip != null and strip.mesh is BoxMesh, "%s has a real horizontal light strip mesh" % str(definition["root"]))
				if strip != null and strip.mesh is BoxMesh:
					var strip_size: Vector3 = (strip.mesh as BoxMesh).size
					_expect(strip_size.x > strip_size.y * 10.0 and strip_size.x > strip_size.z * 10.0, "%s light bar is horizontal and thin" % str(definition["root"]))
		var floor_collision := room.get_node_or_null(str(definition["root"]) + "FloorCollision") as StaticBody3D
		_expect(floor_collision != null and floor_collision.get_child_count() > 0, "%s floor retains a collision body" % str(definition["root"]))
		var floor_mesh := room.get_node_or_null(str(definition["root"]) + "Floor") as MeshInstance3D
		_expect(floor_mesh != null and floor_mesh.is_in_group("city_world_geometry"), "%s floor stays in the world-visibility group" % str(definition["root"]))
		if str(definition["target"]) == "casino":
			for machine_name in definition["expected"]:
				var machine := room.get_node_or_null(str(machine_name))
				_expect(machine != null and machine.has_method("get"), "Casino machine %s remains instantiated" % str(machine_name))
		room.queue_free()
		await process_frame
	if _failures > 0:
		push_error("Royal palace independent scene test failed: %d assertion(s)." % _failures)
		quit(1)
		return
	print("Royal palace independent scenes passed: five independent scenes, original room props, collision grouping, bidirectional portal metadata and horizontal proximity light strips verified.")
	quit(0)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	push_error(message)
