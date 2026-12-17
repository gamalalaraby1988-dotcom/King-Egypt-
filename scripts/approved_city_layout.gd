extends Node3D
## Visible first-pass implementation of the approved city master plan.
## All structures are lightweight primitive meshes for Android; detailed interiors remain separate work.

const CityMasterPlan = preload("res://scripts/city_master_plan.gd")

const GOLD := Color(0.78, 0.57, 0.24)
const IVORY := Color(0.82, 0.77, 0.65)
const SAND := Color(0.62, 0.48, 0.31)
const TEAL := Color(0.10, 0.42, 0.43)
const DARK := Color(0.12, 0.16, 0.17)

static var _stone_bench_packed_scene: PackedScene = null

func _ready() -> void:
	name = "ApprovedCityLayout"
	_build_districts()
	_build_industrial_logistics_compound()
	_build_main_street_wall_ads()
	_build_nile_waterfront()
	_build_royal_sea_bridge()
	_build_jet_ski_course()
	_build_pyramids()
	_build_royal_gate_and_square()
	_build_royal_square_mosaic_mural()
	_build_royal_square_landscaping()
	_build_waterfront_landscaping()
	_build_city_side_boundaries()
	_build_beach_handball_court()
	_build_decorative_fenced_pitches()
	_build_royal_ship_boarding_bridge()
	_build_royal_ship()
	_build_access_roads_and_parking()
	_build_public_gardens()
	_build_pedestrian_green_pockets()
	_finalize_access_road_curbs()
	# The old climbable mountain and animal trail are retired; the elevated panorama route is built by main.gd.
	_build_city_lighting_and_wayfinding()
	_build_npc_population()

func _mat(color: Color, metallic: float = 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.78
	m.metallic = metallic
	return m

func _box(parent: Node3D, label: String, size: Vector3, at: Vector3, color: Color) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.material_override = _mat(color, 0.12 if color == GOLD else 0.0)
	node.add_to_group("city_world_geometry")
	parent.add_child(node)
	return node

func _add_stone_bench(parent: Node3D, label: String, at: Vector3, yaw: float = 0.0) -> void:
	if _stone_bench_packed_scene == null:
		var gltf_document := GLTFDocument.new()
		var gltf_state := GLTFState.new()
		var import_error := gltf_document.append_from_file("res://assets/models/stone-bench.glb", gltf_state)
		if import_error != OK:
			push_warning("تعذر قراءة ملف المقعد الحجري GLB: " + str(import_error))
			return
		var source_root := gltf_document.generate_scene(gltf_state) as Node3D
		if source_root == null:
			push_warning("ملف المقعد الحجري لا ينتج Node3D صالحاً.")
			return
		_stone_bench_packed_scene = PackedScene.new()
		if _stone_bench_packed_scene.pack(source_root) != OK:
			_stone_bench_packed_scene = null
			push_warning("تعذر تجهيز مشهد المقعد الحجري للاستخدام المتكرر.")
			return
	var bench := _stone_bench_packed_scene.instantiate() as Node3D
	if bench == null:
		push_warning("تعذر إنشاء نسخة من المقعد الحجري.")
		return
	bench.name = label
	bench.position = at
	bench.rotation.y = yaw
	# The source bench is approximately 11.26 units wide; normalize it to 3 m.
	bench.scale = Vector3.ONE * 0.266
	# The source GLB also contains an unrelated default Cube. Keep only objBench.
	var source_cube := bench.find_child("Cube", true, false)
	if source_cube != null:
		source_cube.queue_free()
	bench.add_to_group("city_world_geometry")
	bench.set_meta("approved_asset_path", "res://assets/models/stone-bench.glb")
	var body := StaticBody3D.new()
	body.name = "StoneBenchCollision"
	body.position = Vector3(0.0, 0.46, 0.0)
	body.add_to_group("city_world_geometry")
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(3.0, 0.92, 0.76)
	collision.shape = shape
	body.add_child(collision)
	bench.add_child(body)
	parent.add_child(bench)


func _building(parent: Node3D, id: String, title: String, at: Vector3, footprint: Vector2, height: float, accent: Color = GOLD) -> void:
	var root := Node3D.new()
	root.name = "Approved_" + id
	root.position = at
	root.add_to_group("approved_city_buildings")
	root.set_meta("dual_gate_building_id", id)
	root.set_meta("dual_gate_footprint", footprint)
	parent.add_child(root)
	var w := footprint.x
	var d := footprint.y
	var door_width := maxf(1.5, w * 0.18)
	var wall_depth := 0.35
	var half_w := w * 0.5
	var half_d := d * 0.5
	var side_width := (w - door_width) * 0.5
	# Build a hollow facade shell with a real visible doorway instead of a solid
	# cuboid that visually seals the entrance despite the collision opening.
	_box(root, "LeftFacade", Vector3(wall_depth, height, d), Vector3(-half_w + wall_depth * 0.5, height * 0.5, 0), IVORY)
	_box(root, "RightFacade", Vector3(wall_depth, height, d), Vector3(half_w - wall_depth * 0.5, height * 0.5, 0), IVORY)
	_box(root, "BackLeftFacade", Vector3(side_width, height, wall_depth), Vector3(-(door_width + side_width) * 0.5, height * 0.5, -half_d + wall_depth * 0.5), IVORY)
	_box(root, "BackRightFacade", Vector3(side_width, height, wall_depth), Vector3((door_width + side_width) * 0.5, height * 0.5, -half_d + wall_depth * 0.5), IVORY)
	_box(root, "BackDoorLintel", Vector3(door_width, height - 2.8, wall_depth), Vector3(0, 2.8 + (height - 2.8) * 0.5, -half_d + wall_depth * 0.5), IVORY)
	_box(root, "FrontLeftFacade", Vector3(side_width, height, wall_depth), Vector3(-(door_width + side_width) * 0.5, height * 0.5, half_d - wall_depth * 0.5), IVORY)
	_box(root, "FrontRightFacade", Vector3(side_width, height, wall_depth), Vector3((door_width + side_width) * 0.5, height * 0.5, half_d - wall_depth * 0.5), IVORY)
	_box(root, "FrontDoorLintel", Vector3(door_width, height - 2.8, wall_depth), Vector3(0, 2.8 + (height - 2.8) * 0.5, half_d - wall_depth * 0.5), IVORY)
	# Split the raised plinth too, keeping the doorway threshold visually open.
	var plinth_side_width := (w + 0.8 - door_width) * 0.5
	_box(root, "LeftGroundPlinth", Vector3(0.8, 0.7, d + 0.8), Vector3(-w * 0.5, 0.35, 0), SAND)
	_box(root, "RightGroundPlinth", Vector3(0.8, 0.7, d + 0.8), Vector3(w * 0.5, 0.35, 0), SAND)
	_box(root, "BackLeftGroundPlinth", Vector3(plinth_side_width, 0.7, 0.8), Vector3(-(door_width + plinth_side_width) * 0.5, 0.35, -half_d), SAND)
	_box(root, "BackRightGroundPlinth", Vector3(plinth_side_width, 0.7, 0.8), Vector3((door_width + plinth_side_width) * 0.5, 0.35, -half_d), SAND)
	_box(root, "FrontLeftGroundPlinth", Vector3(plinth_side_width, 0.7, 0.8), Vector3(-(door_width + plinth_side_width) * 0.5, 0.35, half_d), SAND)
	_box(root, "FrontRightGroundPlinth", Vector3(plinth_side_width, 0.7, 0.8), Vector3((door_width + plinth_side_width) * 0.5, 0.35, half_d), SAND)
	_box(root, "RoofCornice", Vector3(w + 0.5, 0.35, d + 0.5), Vector3(0, height + 0.12, 0), accent)
	_add_pharaonic_door_band(root, door_width, half_d + 0.205)
	_add_entrance_gold_frame(root, door_width, half_d + 0.27, "Front")
	var front_entrance := Node3D.new()
	front_entrance.name = "Entrance"
	front_entrance.position = Vector3(0.0, 0.0, half_d + 1.4)
	root.add_child(front_entrance)
	# The same building receives a second, fully framed rear entrance for a separate activity.
	var rear_portal := Node3D.new()
	rear_portal.name = "RearPharaonicEntranceBand"
	rear_portal.position = Vector3(0.0, 0.0, -half_d - 0.205)
	rear_portal.rotation.y = PI
	root.add_child(rear_portal)
	_add_pharaonic_door_band(rear_portal, door_width, 0.0)
	_add_entrance_gold_frame(root, door_width, -half_d - 0.27, "Rear")
	var rear_entrance := Node3D.new()
	rear_entrance.name = "RearEntrance"
	rear_entrance.position = Vector3(0.0, 0.0, -half_d - 1.4)
	root.add_child(rear_entrance)
	for rear_side in [-1.0, 1.0]:
		_box(root, "RearEntranceColumn", Vector3(0.38, minf(height - 0.8, 5.0), 0.42), Vector3(rear_side * w * 0.34, minf(height - 0.8, 5.0) * 0.5, -half_d - 0.25), accent)
	_box(root, "RearEntranceStep", Vector3(maxf(3.0, w * 0.28), 0.22, 1.1), Vector3(0.0, 0.11, -half_d - 0.68), SAND)
	_add_static_box_collision(root, "RearEntranceStepCollision", Vector3(maxf(3.0, w * 0.28), 0.22, 1.1), Vector3(0.0, 0.11, -half_d - 0.68))
	_add_entrance_step_finish(root, maxf(3.0, w * 0.28), -half_d - 0.68, "Rear")
	_box(root, "RearRoyalFrieze", Vector3(w * 0.82, 0.22, 0.24), Vector3(0.0, maxf(3.2, height - 0.72), -half_d - 0.12), accent)
	# Stable anchors let the activity system assign a different destination to each side.
	var front_activity_anchor := Node3D.new()
	front_activity_anchor.name = "FrontActivityEntranceAnchor"
	front_activity_anchor.position = Vector3(0.0, 0.0, half_d + 1.4)
	front_activity_anchor.add_to_group("dual_gate_activity_entrances")
	front_activity_anchor.set_meta("building_id", id)
	front_activity_anchor.set_meta("entrance_side", "front")
	root.add_child(front_activity_anchor)
	var rear_activity_anchor := Node3D.new()
	rear_activity_anchor.name = "RearActivityEntranceAnchor"
	rear_activity_anchor.position = Vector3(0.0, 0.0, -half_d - 1.4)
	rear_activity_anchor.add_to_group("dual_gate_activity_entrances")
	rear_activity_anchor.set_meta("building_id", id)
	rear_activity_anchor.set_meta("entrance_side", "rear")
	root.add_child(rear_activity_anchor)
	_add_building_collision_shell(root, footprint, height, door_width)
	for side in [-1.0, 1.0]:
		_box(root, "FrontColumn", Vector3(0.38, minf(height - 0.8, 5.0), 0.42), Vector3(side * w * 0.34, minf(height - 0.8, 5.0) * 0.5, d * 0.5 + 0.25), accent)
	_add_building_facade_details(root, footprint, height, accent)
	_add_egyptian_roofline(root, footprint, height, accent)
	_add_building_identity_details(root, id, footprint, height, accent)
	_box(root, "EntranceStep", Vector3(maxf(3.0, w * 0.28), 0.22, 1.1), Vector3(0.0, 0.11, d * 0.5 + 0.68), SAND)
	_add_static_box_collision(root, "FrontEntranceStepCollision", Vector3(maxf(3.0, w * 0.28), 0.22, 1.1), Vector3(0.0, 0.11, d * 0.5 + 0.68))
	_add_entrance_step_finish(root, maxf(3.0, w * 0.28), d * 0.5 + 0.68, "Front")
	_box(root, "FrontRoyalFrieze", Vector3(w * 0.82, 0.22, 0.24), Vector3(0.0, maxf(3.2, height - 0.72), d * 0.5 + 0.12), accent)
	var sign := Label3D.new()
	sign.name = "BuildingName"
	sign.text = title
	sign.position = Vector3(0, height + 1.0, d * 0.5 + 0.25)
	sign.font_size = 42
	sign.pixel_size = 0.009
	sign.modulate = Color(1.0, 0.93, 0.72)
	sign.outline_size = 10
	sign.outline_modulate = Color(0.035, 0.025, 0.018, 0.96)
	root.add_child(sign)
	if id == "royal_palace":
		var interaction_script := load("res://scripts/building_interaction.gd") as Script
		if interaction_script != null:
			var entrance := Node3D.new()
			entrance.name = "RoyalPalaceEntranceInteraction"
			entrance.position = Vector3(0, 0, d * 0.5 + 1.4)
			entrance.set_script(interaction_script)
			entrance.set("building_id", "royal_palace")
			entrance.set("building_title", "القصر الملكي")
			entrance.set("mission_title", "استكشف القصر الملكي")
			entrance.set("mission_description", "ادخل صالة القصر الملكي، ومنها يمكنك الوصول إلى الكازينو وكازينو VIP.")
			entrance.set("activity_list", "صالة القصر الملكي، الكازينو، كازينو VIP")
			entrance.set("requires_interior", true)
			entrance.set("reward_money", 0)
			entrance.set("reward_chips", 0)
			entrance.set("reward_xp", 0)
			entrance.set("interaction_radius", 4.8)
			var light_bar := Node3D.new()
			light_bar.set_script(load("res://scripts/palace_proximity_light_bar.gd"))
			light_bar.set("indicator_width", maxf(3.0, w * 0.28))
			light_bar.set("interaction_radius", 4.8)
			# Palace front step is centered at d/2 + 0.68 and ends at d/2 + 1.23.
			# The entrance anchor is at d/2 + 1.4, so -0.17 places the strip at the stair edge.
			light_bar.set("local_offset", Vector3(0.0, 0.9, -0.17))
			entrance.add_child(light_bar)
			root.add_child(entrance)
	_add_building_lod_proxy(root, footprint, height, accent)

	if id == "royal_bank":
		_install_royal_bank_model(root)
	elif id == "police_station":
		_install_police_station_model(root)
	elif id == "royal_palace":
		_install_royal_palace_fbx(root, footprint, height)


func _install_royal_palace_fbx(root: Node3D, footprint: Vector2, height: float) -> void:
	# Replace only the temporary procedural facade visuals. Keep the existing
	# building collision shell, front/rear entrances, interaction anchors and LOD.
	_hide_royal_bank_procedural_visuals(root)
	var palace_scene := load("res://assets/models/royal-palace/villa04_royal_white_gold.FBX") as PackedScene
	if palace_scene == null:
		push_warning("تعذر تحميل مجسم القصر الملكي: villa04_royal_white_gold.FBX")
		return
	var palace_model := palace_scene.instantiate() as Node3D
	if palace_model == null:
		push_warning("ملف القصر الملكي لا ينتج Node3D صالحاً.")
		return
	palace_model.name = "RoyalPalaceFBX"
	root.add_child(palace_model)
	# Measure the imported mesh bounds in model-local space and fit uniformly
	# inside the approved 28 x 22 m plot without editing source geometry.
	var bounds_min := Vector3(INF, INF, INF)
	var bounds_max := Vector3(-INF, -INF, -INF)
	var mesh_count := 0
	var pending: Array[Node] = [palace_model]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		for child in node.get_children():
			pending.append(child)
		if node is MeshInstance3D:
			var mesh_instance := node as MeshInstance3D
			if mesh_instance.mesh == null:
				continue
			var local_transform := palace_model.global_transform.affine_inverse() * mesh_instance.global_transform
			var aabb := mesh_instance.get_aabb()
			for corner_index in range(8):
				var corner := Vector3(
					aabb.position.x + (aabb.size.x if (corner_index & 1) != 0 else 0.0),
					aabb.position.y + (aabb.size.y if (corner_index & 2) != 0 else 0.0),
					aabb.position.z + (aabb.size.z if (corner_index & 4) != 0 else 0.0)
				)
				var point := local_transform * corner
				bounds_min = bounds_min.min(point)
				bounds_max = bounds_max.max(point)
			mesh_count += 1
	var bounds_size := bounds_max - bounds_min
	if mesh_count == 0 or bounds_size.x <= 0.001 or bounds_size.y <= 0.001 or bounds_size.z <= 0.001:
		palace_model.queue_free()
		push_warning("تعذر قياس أبعاد مجسم القصر الملكي؛ تم الإبقاء على واجهة المبنى الاحتياطية.")
		return
	var fit_scale := minf(
		minf((footprint.x - 1.2) / bounds_size.x, (footprint.y - 1.2) / bounds_size.z),
		(height - 0.8) / bounds_size.y
	)
	fit_scale = maxf(fit_scale, 0.001)
	palace_model.scale = Vector3.ONE * fit_scale
	palace_model.position = Vector3(
		-((bounds_min.x + bounds_max.x) * 0.5) * fit_scale,
		-bounds_min.y * fit_scale,
		-((bounds_min.z + bounds_max.z) * 0.5) * fit_scale
	)
	palace_model.add_to_group("city_world_geometry")
	palace_model.set_meta("approved_asset_path", "res://assets/models/royal-palace/villa04_royal_white_gold.FBX")
	palace_model.set_meta("measured_source_bounds", bounds_size)
	palace_model.set_meta("uniform_fit_scale", fit_scale)


func _install_royal_bank_model(root: Node3D) -> void:
	# Replace only the temporary bank visuals. Keep the approved collision shell,
	# entrances, interaction anchors, and distant LOD proxy intact.
	_hide_royal_bank_procedural_visuals(root)
	var bank_scene := load("res://assets/models/grand-city-bank.glb") as PackedScene
	if bank_scene == null:
		push_warning("تعذر تحميل مجسم البنك الملكي: grand-city-bank.glb")
		return
	var bank_model := bank_scene.instantiate() as Node3D
	if bank_model == null:
		push_warning("ملف مجسم البنك لا ينتج Node3D صالحاً.")
		return
	bank_model.name = "RoyalBankGLB"
	bank_model.scale = Vector3.ONE * 0.18
	# Center the measured 91.4 x 41.5 x 89 source bounds in the approved
	# 18 x 16 m plot and align its lowest point with the city ground.
	bank_model.position = Vector3(-0.144, 0.0, 0.09)
	bank_model.add_to_group("city_world_geometry")
	bank_model.set_meta("approved_asset_path", "res://assets/models/grand-city-bank.glb")
	root.add_child(bank_model)


func _install_police_station_model(root: Node3D) -> void:
	# Replace the temporary police-station shell visuals with the uploaded GLB.
	# Keep the approved footprint, collision shell, entrances, activity anchors,
	# development registration, and distant LOD proxy unchanged.
	_hide_royal_bank_procedural_visuals(root)
	var police_scene := load("res://assets/models/town-police-station.glb") as PackedScene
	if police_scene == null:
		push_warning("تعذر تحميل مجسم الشرطة: town-police-station.glb")
		return
	var police_model := police_scene.instantiate() as Node3D
	if police_model == null:
		push_warning("ملف مجسم الشرطة لا ينتج Node3D صالحاً.")
		return
	police_model.name = "PoliceStationGLB"
	police_model.scale = Vector3.ONE * 0.18
	police_model.position = Vector3.ZERO
	police_model.add_to_group("city_world_geometry")
	police_model.set_meta("approved_asset_path", "res://assets/models/town-police-station.glb")
	root.add_child(police_model)


func _hide_royal_bank_procedural_visuals(node: Node, inside_lod: bool = false) -> void:
	var keep_lod := inside_lod or node.name == "BuildingLODProxy"
	# Keep the approved building-name sign visible above the replacement GLB.
	# The procedural shell/details are hidden, but the identity label remains.
	if node is GeometryInstance3D and not keep_lod and node.name != "BuildingName":
		(node as GeometryInstance3D).visible = false
	for child in node.get_children():
		_hide_royal_bank_procedural_visuals(child, keep_lod)





func _add_building_identity_details(root: Node3D, id: String, footprint: Vector2, height: float, accent: Color) -> void:
	# Small, low-cost facade signatures distinguish existing districts without
	# changing any building footprint, entrance, collision, or street position.
	var w := footprint.x
	var d := footprint.y
	if id == "royal_palace":
		# Palace-only facade refinement: slim gold pilasters flank the existing mural and doorway.
		var palace_gold := _mat(Color(0.88, 0.65, 0.29), 0.72)
		palace_gold.emission_enabled = true
		palace_gold.emission = Color(0.42, 0.22, 0.065)
		palace_gold.emission_energy_multiplier = 0.30
		for side in [-1.0, 1.0]:
			var pilaster := _box(root, "RoyalPalaceFacadePilaster", Vector3(0.22, 12.4, 0.20), Vector3(side * 8.65, 8.7, d * 0.5 + 0.29), GOLD)
			pilaster.material_override = palace_gold
			var capital := _box(root, "RoyalPalacePilasterCapital", Vector3(0.72, 0.24, 0.34), Vector3(side * 8.65, 15.0, d * 0.5 + 0.29), GOLD)
			capital.material_override = palace_gold
			var base := _box(root, "RoyalPalacePilasterBase", Vector3(0.72, 0.24, 0.34), Vector3(side * 8.65, 2.4, d * 0.5 + 0.29), GOLD)
			base.material_override = palace_gold
		for side in [-1.0, 1.0]:
			var lintel := _box(root, "RoyalPalaceUpperFacadeBand", Vector3(5.0, 0.16, 0.24), Vector3(side * 5.55, 15.45, d * 0.5 + 0.25), GOLD)
			lintel.material_override = palace_gold
		var crest := Label3D.new()
		crest.name = "RoyalPalaceGoldCrest"
		crest.text = "𓂀  𓋹  𓂀"
		crest.position = Vector3(0.0, 16.25, d * 0.5 + 0.34)
		crest.font_size = 38
		crest.pixel_size = 0.006
		crest.modulate = Color(1.0, 0.78, 0.38)
		crest.outline_size = 4
		crest.add_to_group("city_world_geometry")
		root.add_child(crest)
	elif id == "royal_bank" or id == "courthouse" or id == "police_station":
		# Formal civic buildings: slim vertical gold pilasters and a restrained seal.
		for side in [-1.0, 1.0]:
			_box(root, "CivicGoldPilaster", Vector3(0.18, height * 0.68, 0.16), Vector3(side * w * 0.39, height * 0.53, d * 0.5 + 0.24), GOLD)
		var seal := _box(root, "CivicFacadeSeal", Vector3(1.05, 0.72, 0.12), Vector3(0.0, height - 1.45, d * 0.5 + 0.27), GOLD)
		seal.material_override = _mat(GOLD, 0.62)
	elif id == "supermarket" or id == "market" or id == "commercial_services":
		# Retail shade canopy: a dark fascia with a thin gold lower edge.
		_box(root, "RetailCanopy", Vector3(w * 0.72, 0.24, 0.82), Vector3(0.0, 3.35, d * 0.5 + 0.46), DARK)
		_box(root, "RetailCanopyGoldEdge", Vector3(w * 0.72, 0.07, 0.84), Vector3(0.0, 3.20, d * 0.5 + 0.46), GOLD)
	elif id == "cinema" or id == "royal_theater":
		# Entertainment frontage: compact marquee kept above the clear doorway.
		_box(root, "EntertainmentMarquee", Vector3(w * 0.68, 0.82, 0.24), Vector3(0.0, 4.35, d * 0.5 + 0.27), DARK)
		_box(root, "EntertainmentMarqueeGoldTrim", Vector3(w * 0.72, 0.10, 0.30), Vector3(0.0, 3.91, d * 0.5 + 0.28), GOLD)
	elif id.begins_with("apartment_palace"):
		# Residential identity: a pair of subtle gold balcony rails, within the facade line.
		for side in [-1.0, 1.0]:
			_box(root, "ApartmentBalconyRail", Vector3(w * 0.30, 0.10, 0.16), Vector3(side * w * 0.27, 5.2, d * 0.5 + 0.18), GOLD)
	elif id == "desert_lodge":
		# Desert lodge: sandstone shade pergola, with open sides and no added footprint.
		_box(root, "DesertLodgeShadeBeam", Vector3(w * 0.78, 0.20, 1.15), Vector3(0.0, height + 0.78, 0.0), SAND)
		for side in [-1.0, 1.0]:
			_box(root, "DesertLodgeShadePost", Vector3(0.18, 2.6, 0.18), Vector3(side * w * 0.34, 1.3, d * 0.5 - 0.55), SAND)
	elif id == "mountain_temple":
		# Temple identity: paired compact obelisk-like entrance markers.
		for side in [-1.0, 1.0]:
			_box(root, "TempleObeliskBase", Vector3(0.72, 0.28, 0.72), Vector3(side * w * 0.38, 0.14, d * 0.5 + 0.58), SAND)
			_box(root, "TempleObelisk", Vector3(0.34, 2.15, 0.34), Vector3(side * w * 0.38, 1.35, d * 0.5 + 0.58), GOLD)


func _add_egyptian_roofline(root: Node3D, footprint: Vector2, height: float, accent: Color) -> void:
	# Lightweight Egyptian-inspired roof silhouette: stepped crown, corner pylons,
	# and a continuous gold cornice. All pieces stay within the existing footprint.
	var w := footprint.x
	var d := footprint.y
	var roof_y := height + 0.34
	var trim_depth := 0.42
	var trim_height := 0.22
	var trim_mat := GOLD
	_box(root, "UpperFrontGoldCornice", Vector3(w + 0.72, trim_height, trim_depth), Vector3(0.0, roof_y, d * 0.5), trim_mat)
	_box(root, "UpperRearGoldCornice", Vector3(w + 0.72, trim_height, trim_depth), Vector3(0.0, roof_y, -d * 0.5), trim_mat)
	_box(root, "UpperLeftGoldCornice", Vector3(trim_depth, trim_height, d + 0.35), Vector3(-w * 0.5, roof_y, 0.0), trim_mat)
	_box(root, "UpperRightGoldCornice", Vector3(trim_depth, trim_height, d + 0.35), Vector3(w * 0.5, roof_y, 0.0), trim_mat)
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var pylon := _box(root, "RoofCornerPylon", Vector3(0.62, 0.92, 0.62), Vector3(sx * (w * 0.5 - 0.38), height + 0.78, sz * (d * 0.5 - 0.38)), trim_mat)
			pylon.material_override = _mat(trim_mat, 0.5)
	# A compact stepped crown gives each roof a recognizable Egyptian profile.
	var crown_width := minf(w * 0.48, 7.2)
	var crown_depth := minf(d * 0.38, 4.8)
	_box(root, "RoyalRoofCrownBase", Vector3(crown_width, 0.32, crown_depth), Vector3(0.0, height + 0.72, 0.0), SAND)
	_box(root, "RoyalRoofCrownStep", Vector3(crown_width * 0.72, 0.38, crown_depth * 0.72), Vector3(0.0, height + 1.07, 0.0), trim_mat)
	_box(root, "RoyalRoofCrownCap", Vector3(crown_width * 0.42, 0.26, crown_depth * 0.42), Vector3(0.0, height + 1.39, 0.0), GOLD)
	var emblem := Label3D.new()
	emblem.name = "RoyalRoofAnkhEmblem"
	emblem.text = "𓋹"
	emblem.position = Vector3(0.0, height + 1.58, d * 0.5 + 0.05)
	emblem.font_size = 34
	emblem.pixel_size = 0.006
	emblem.modulate = Color(1.0, 0.82, 0.42)
	emblem.outline_size = 4
	root.add_child(emblem)


func _add_building_facade_details(root: Node3D, footprint: Vector2, height: float, accent: Color) -> void:
	# Repeated window panels are batched into two MultiMeshes per building to keep
	# the richer Egyptian facade inexpensive on Android.
	var levels: Array[float] = [3.55]
	if height >= 9.0:
		levels.append(height * 0.68)
	if height >= 15.0:
		levels.append(height * 0.86)
	var frame_transforms: Array[Transform3D] = []
	var glass_transforms: Array[Transform3D] = []
	var sill_transforms: Array[Transform3D] = []
	for level in levels:
		for side in [-1.0, 1.0]:
			var front_at := Vector3(side * footprint.x * 0.28, level, footprint.y * 0.5 + 0.11)
			frame_transforms.append(Transform3D(Basis.IDENTITY, front_at))
			glass_transforms.append(Transform3D(Basis.IDENTITY, front_at + Vector3(0.0, 0.0, 0.075)))
			var rear_at := Vector3(side * footprint.x * 0.28, level, -footprint.y * 0.5 - 0.11)
			frame_transforms.append(Transform3D(Basis.IDENTITY, rear_at))
			glass_transforms.append(Transform3D(Basis.IDENTITY, rear_at + Vector3(0.0, 0.0, -0.075)))
		for side in [-1.0, 1.0]:
			for z_offset in [-footprint.y * 0.22, footprint.y * 0.22]:
				var side_basis := Basis(Vector3.UP, PI * 0.5)
				var side_at := Vector3(side * (footprint.x * 0.5 + 0.035), level, z_offset)
				frame_transforms.append(Transform3D(side_basis, side_at))
				glass_transforms.append(Transform3D(side_basis, side_at + Vector3(side * 0.075, 0.0, 0.0)))
	# Shallow stone sills make the window rhythm readable without adding collision or shadow cost.
	for transform in frame_transforms:
		var sill_transform := transform
		sill_transform.origin.y -= 0.91
		sill_transforms.append(sill_transform)
	var frame_mesh := BoxMesh.new()
	frame_mesh.size = Vector3(1.48, 1.72, 0.12)
	var frame_multi := MultiMesh.new()
	frame_multi.transform_format = MultiMesh.TRANSFORM_3D
	frame_multi.mesh = frame_mesh
	frame_multi.instance_count = frame_transforms.size()
	for i in range(frame_transforms.size()):
		frame_multi.set_instance_transform(i, frame_transforms[i])
	var frames := MultiMeshInstance3D.new()
	frames.name = "BatchedGoldWindowFrames"
	frames.multimesh = frame_multi
	var window_frame_material := StandardMaterial3D.new()
	window_frame_material.albedo_color = Color(0.72, 0.55, 0.29)
	window_frame_material.metallic = 0.58
	window_frame_material.roughness = 0.42
	frames.material_override = window_frame_material
	frames.visibility_range_end = 480.0
	frames.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	frames.add_to_group("city_world_geometry")
	root.add_child(frames)
	var glass_mesh := BoxMesh.new()
	glass_mesh.size = Vector3(1.22, 1.46, 0.08)
	var glass_multi := MultiMesh.new()
	glass_multi.transform_format = MultiMesh.TRANSFORM_3D
	glass_multi.mesh = glass_mesh
	glass_multi.instance_count = glass_transforms.size()
	for i in range(glass_transforms.size()):
		glass_multi.set_instance_transform(i, glass_transforms[i])
	var glass_material := StandardMaterial3D.new()
	glass_material.albedo_color = Color(0.045, 0.15, 0.18)
	glass_material.metallic = 0.28
	glass_material.roughness = 0.24
	glass_material.emission_enabled = true
	glass_material.emission = Color(0.012, 0.038, 0.046)
	glass_material.emission_energy_multiplier = 0.16
	var glass := MultiMeshInstance3D.new()
	glass.name = "BatchedDarkTealWindows"
	glass.add_to_group("city_night_windows")
	glass.multimesh = glass_multi
	glass.material_override = glass_material
	glass.visibility_range_end = 480.0
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glass.add_to_group("city_world_geometry")
	root.add_child(glass)
	var sill_mesh := BoxMesh.new()
	sill_mesh.size = Vector3(1.68, 0.12, 0.22)
	var sill_multi := MultiMesh.new()
	sill_multi.transform_format = MultiMesh.TRANSFORM_3D
	sill_multi.mesh = sill_mesh
	sill_multi.instance_count = sill_transforms.size()
	for i in range(sill_transforms.size()):
		sill_multi.set_instance_transform(i, sill_transforms[i])
	var sills := MultiMeshInstance3D.new()
	sills.name = "BatchedSandstoneWindowSills"
	sills.multimesh = sill_multi
	var sill_material := StandardMaterial3D.new()
	sill_material.albedo_color = Color(0.62, 0.49, 0.35)
	sill_material.roughness = 0.9
	sills.material_override = sill_material
	sills.visibility_range_end = 360.0
	sills.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	sills.add_to_group("city_world_geometry")
	root.add_child(sills)


	# New restrained sandstone pilasters and a continuous mid-height belt course.
	# Both are batched; they sit flush to the existing walls and do not alter the
	# approved footprint, doors, collision shell, or LOD proxy.
	var pilaster_transforms: Array[Transform3D] = []
	var belt_transforms: Array[Transform3D] = []
	var w := footprint.x
	var d := footprint.y
	var pilaster_mesh := BoxMesh.new()
	pilaster_mesh.size = Vector3(0.24, maxf(2.0, height - 2.0), 0.14)
	var pilaster_y := height * 0.5
	var pilaster_height := pilaster_mesh.size.y
	for side in [-1.0, 1.0]:
		var x: float = float(side) * (w * 0.5 - 0.95)
		pilaster_transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, pilaster_y, d * 0.5 + 0.205)))
		pilaster_transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, pilaster_y, -d * 0.5 - 0.205)))
		var side_basis := Basis(Vector3.UP, PI * 0.5)
		var z: float = float(side) * (d * 0.5 - 0.95)
		pilaster_transforms.append(Transform3D(side_basis, Vector3(w * 0.5 + 0.205, pilaster_y, z)))
		pilaster_transforms.append(Transform3D(side_basis, Vector3(-w * 0.5 - 0.205, pilaster_y, z)))
	var pilaster_multi := MultiMesh.new()
	pilaster_multi.transform_format = MultiMesh.TRANSFORM_3D
	pilaster_multi.mesh = pilaster_mesh
	pilaster_multi.instance_count = pilaster_transforms.size()
	for i in range(pilaster_transforms.size()):
		pilaster_multi.set_instance_transform(i, pilaster_transforms[i])
	var pilasters := MultiMeshInstance3D.new()
	pilasters.name = "BatchedSandstoneFacadePilasters"
	pilasters.multimesh = pilaster_multi
	var pilaster_material := StandardMaterial3D.new()
	pilaster_material.albedo_color = Color(0.68, 0.56, 0.41)
	pilaster_material.roughness = 0.86
	pilaster_material.metallic = 0.04
	pilasters.material_override = pilaster_material
	pilasters.visibility_range_end = 480.0
	pilasters.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pilasters.add_to_group("city_world_geometry")
	root.add_child(pilasters)

	var belt_y := clampf(height * 0.70, 5.4, height - 1.25)
	var belt_mesh := BoxMesh.new()
	belt_mesh.size = Vector3(w - 1.9, 0.16, 0.12)
	belt_transforms.append(Transform3D(Basis.IDENTITY, Vector3(0.0, belt_y, d * 0.5 + 0.205)))
	belt_transforms.append(Transform3D(Basis.IDENTITY, Vector3(0.0, belt_y, -d * 0.5 - 0.205)))
	var side_belt_basis := Basis(Vector3.UP, PI * 0.5)
	var side_belt_mesh := BoxMesh.new()
	side_belt_mesh.size = Vector3(d - 1.9, 0.16, 0.12)
	var belt_multi := MultiMesh.new()
	belt_multi.transform_format = MultiMesh.TRANSFORM_3D
	belt_multi.mesh = belt_mesh
	belt_multi.instance_count = 2
	for i in range(2):
		belt_multi.set_instance_transform(i, belt_transforms[i])
	var belt_sides_multi := MultiMesh.new()
	belt_sides_multi.transform_format = MultiMesh.TRANSFORM_3D
	belt_sides_multi.mesh = side_belt_mesh
	belt_sides_multi.instance_count = 2
	belt_sides_multi.set_instance_transform(0, Transform3D(side_belt_basis, Vector3(w * 0.5 + 0.205, belt_y, 0.0)))
	belt_sides_multi.set_instance_transform(1, Transform3D(side_belt_basis, Vector3(-w * 0.5 - 0.205, belt_y, 0.0)))
	var belt_material := StandardMaterial3D.new()
	belt_material.albedo_color = accent.lightened(0.12)
	belt_material.metallic = 0.34
	belt_material.roughness = 0.56
	for spec in [{"label":"BatchedFacadeFrontRearBeltCourse","multi":belt_multi},{"label":"BatchedFacadeSideBeltCourse","multi":belt_sides_multi}]:
		var belt := MultiMeshInstance3D.new()
		belt.name = str(spec["label"])
		belt.multimesh = spec["multi"]
		belt.material_override = belt_material
		belt.visibility_range_end = 480.0
		belt.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		belt.add_to_group("city_world_geometry")
		root.add_child(belt)


func _add_entrance_step_finish(root: Node3D, step_width: float, step_z: float, side_name: String) -> void:
	# Thin inlaid gold accents sit flush with the existing stone step surface.
	var edge_material := _mat(Color(0.78, 0.57, 0.24), 0.62)
	var front_edge := _box(
		root,
		"%sEntranceStepGoldFrontEdge" % side_name,
		Vector3(step_width, 0.035, 0.055),
		Vector3(0.0, 0.226, step_z + (0.525 if side_name == "Front" else -0.525)),
		GOLD
	)
	front_edge.material_override = edge_material
	for side in [-1.0, 1.0]:
		var side_edge := _box(
			root,
			"%sEntranceStepGoldSideEdge" % side_name,
			Vector3(0.045, 0.035, 1.0),
			Vector3(side * (step_width * 0.5 - 0.025), 0.226, step_z),
			GOLD
		)
		side_edge.material_override = edge_material


func _add_entrance_gold_frame(root: Node3D, door_width: float, facade_z: float, side_name: String) -> void:
	# Fine metallic jambs and a lintel define the doorway without narrowing its clear opening.
	var frame_material := _mat(Color(0.86, 0.65, 0.32), 0.68)
	var half_door := door_width * 0.5
	for side in [-1.0, 1.0]:
		var jamb := _box(
			root,
			"%sEntranceGoldJamb" % side_name,
			Vector3(0.11, 2.72, 0.10),
			Vector3(side * (half_door + 0.075), 1.36, facade_z),
			GOLD
		)
		jamb.material_override = frame_material
	var lintel := _box(
		root,
		"%sEntranceGoldLintel" % side_name,
		Vector3(door_width + 0.28, 0.12, 0.11),
		Vector3(0.0, 2.82, facade_z),
		GOLD
	)
	lintel.material_override = frame_material
	var threshold := _box(
		root,
		"%sEntranceGoldThreshold" % side_name,
		Vector3(door_width + 0.18, 0.045, 0.16),
		Vector3(0.0, 0.035, facade_z + (0.06 if side_name == "Front" else -0.06)),
		GOLD
	)
	threshold.material_override = frame_material


func _add_pharaonic_door_band(root: Node3D, door_width: float, front_z: float) -> void:
	# One slim, emissive black-and-gold identity strip shared by every city entrance.
	var band := MeshInstance3D.new()
	band.name = "PharaonicDoorLightBand"
	var band_mesh := BoxMesh.new()
	band_mesh.size = Vector3(door_width + 0.22, 0.42, 0.075)
	band.mesh = band_mesh
	band.position = Vector3(0.0, 1.48, front_z)
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.012, 0.014, 0.016)
	black.roughness = 0.34
	black.metallic = 0.42
	black.emission_enabled = true
	black.emission = Color(0.12, 0.075, 0.025)
	black.emission_energy_multiplier = 0.55
	band.material_override = black
	band.add_to_group("city_world_geometry")
	root.add_child(band)

	var trim := MeshInstance3D.new()
	trim.name = "PharaonicDoorBandGoldTrim"
	var trim_mesh := BoxMesh.new()
	trim_mesh.size = Vector3(door_width + 0.28, 0.035, 0.09)
	trim.mesh = trim_mesh
	trim.position = Vector3(0.0, 1.48, front_z + 0.008)
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.92, 0.66, 0.24)
	gold.metallic = 0.72
	gold.roughness = 0.28
	gold.emission_enabled = true
	gold.emission = Color(0.9, 0.48, 0.12)
	gold.emission_energy_multiplier = 1.35
	trim.material_override = gold
	trim.add_to_group("city_world_geometry")
	root.add_child(trim)

	var glyphs := Label3D.new()
	glyphs.name = "PharaonicDoorBandGlyphs"
	glyphs.text = "𓂀  𓋹  𓆣  𓊹  𓋹  𓂀"
	glyphs.position = Vector3(0.0, 1.48, front_z + 0.058)
	glyphs.font_size = 32
	glyphs.pixel_size = 0.007
	glyphs.modulate = Color(1.0, 0.86, 0.52)
	glyphs.outline_size = 5
	glyphs.outline_modulate = Color(0.025, 0.018, 0.012, 0.98)
	glyphs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	glyphs.add_to_group("city_world_geometry")
	root.add_child(glyphs)

func _add_building_lod_proxy(root: Node3D, footprint: Vector2, height: float, accent: Color) -> void:
	# Keep the detailed facade nearby; replace its six decorative draw calls with two
	# simple meshes at distance. The proxy remains visible through the fog/camera range.
	for child in root.get_children():
		if child is GeometryInstance3D:
			child.visibility_range_end = 480.0

	var proxy := Node3D.new()
	proxy.name = "BuildingLODProxy"
	root.add_child(proxy)

	var body := MeshInstance3D.new()
	body.name = "LowDetailBuildingBody"
	var body_mesh := BoxMesh.new()
	body_mesh.size = Vector3(footprint.x * 0.92, height * 0.82, footprint.y * 0.92)
	body.mesh = body_mesh
	body.position.y = height * 0.41
	body.material_override = _mat(IVORY)
	body.visibility_range_begin = 480.0
	body.visibility_range_end = 480.0
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_to_group("city_world_geometry")
	proxy.add_child(body)

	var roof := MeshInstance3D.new()
	roof.name = "LowDetailRoofTrim"
	var roof_mesh := BoxMesh.new()
	roof_mesh.size = Vector3(footprint.x, 0.4, footprint.y)
	roof.mesh = roof_mesh
	roof.position.y = height * 0.83
	roof.material_override = _mat(accent, 0.08 if accent == GOLD else 0.0)
	roof.visibility_range_begin = 480.0
	roof.visibility_range_end = 480.0
	roof.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	roof.add_to_group("city_world_geometry")
	proxy.add_child(roof)

func _build_districts() -> void:
	# Each position is kept within the current prototype city bounds.
	var entries := [
		["royal_palace","ROYAL PALACE",Vector3(0, 0, -117),Vector2(28,22),18.0],
		["royal_bank","ROYAL BANK",Vector3(84, 0, -90),Vector2(18,16),14.0],
		["supermarket","SUPERMARKET",Vector3(-55, 0, -35),Vector2(14,12),10.0],
		["market","COMMERCIAL MARKET",Vector3(0, 0, 5),Vector2(16,12),10.0],
		["employment_center","EMPLOYMENT CENTER",Vector3(55, 0, -35),Vector2(16,12),11.0],
		["main_restaurant","MAIN RESTAURANT",Vector3(112, 0, -5),Vector2(16,12),11.0],
		["royal_cafe","ROYAL CAFE",Vector3(-112, 0, 5),Vector2(14,12),10.0],
		["commercial_services","COMMERCIAL SERVICES",Vector3(112, 0, 35),Vector2(16,12),11.0],
		["apartment_palace_1","APARTMENT PALACE I",Vector3(-112, 0, 55),Vector2(18,18),18.0],
		["apartment_palace_2","APARTMENT PALACE II",Vector3(-85, 0, 35),Vector2(18,18),18.0],
		["apartment_palace_3","APARTMENT PALACE III",Vector3(0, 0, 88),Vector2(18,18),18.0],
		["apartment_palace_4","APARTMENT PALACE IV",Vector3(85, 0, 35),Vector2(18,18),18.0],
		["cinema","CINEMA",Vector3(112, 0, -145),Vector2(16,12),11.0],
		["royal_theater","ROYAL THEATER",Vector3(-112, 0, -145),Vector2(16,12),12.0],
		["stadium","SPORTS STADIUM",Vector3(-55, 0, -125),Vector2(18,14),12.0],
		["sports_club","SPORTS CLUB",Vector3(55, 0, -125),Vector2(14,12),10.0],
		["water_city","WATER CITY",Vector3(-105, 0, -85),Vector2(16,14),10.0],
		["daily_arcade","DAILY ARCADE",Vector3(105, 0, -85),Vector2(16,12),12.0],
		["police_station","POLICE STATION",Vector3(-150, 0, -7.50),Vector2(14,12),10.0],
		["courthouse","COURTHOUSE",Vector3(150, 0, -7.50),Vector2(14,12),11.0],
		["fire_rescue","FIRE & RESCUE",Vector3(-132, 0, 10.0),Vector2(14,12),10.0],
		["train_station","TRAIN STATION",Vector3(132, 0, 10.0),Vector2(16,12),10.0],
				["royal_yacht_club","ROYAL BEACH CLUB",Vector3(150, 0, 75),Vector2(16,12),10.0],
		["adventure_center","ADVENTURE CENTER",Vector3(-150, 0, 75),Vector2(14,12),10.0],
		["desert_lodge","ROYAL DESERT LODGE",Vector3(-125, 0, 95),Vector2(14,12),10.0],
		["mountain_temple","ROYAL MOUNTAIN TEMPLE",Vector3(125, 0, 95),Vector2(16,14),13.0]
	]
	for i in range(entries.size()):
		var e: Array = entries[i]
		var accent := GOLD if i < 3 or i == 0 else (TEAL if i % 3 == 0 else SAND)
		_building(self, str(e[0]), str(e[1]), e[2], e[3], float(e[4]), accent)
	_build_dual_gate_access_roads(entries)
	_build_open_fuel_station()


func _build_dual_gate_access_roads(entries: Array) -> void:
	# Short asphalt approaches serve both doors of each existing building.
	# Their start points sit beyond the entrance steps, so neither gate is covered.
	for index in range(entries.size()):
		var entry: Array = entries[index]
		var building_id := str(entry[0])
		var building_position: Vector3 = entry[2]
		var footprint: Vector2 = entry[3]
		var half_depth := footprint.y * 0.5
		var front_gate_edge := building_position.z + half_depth + 1.35
		var rear_gate_edge := building_position.z - half_depth - 1.35
		_path_segment(
			self,
			"DualGateAccess_%s_FrontAsphalt" % building_id,
			Vector3(building_position.x, 0.12, front_gate_edge),
			Vector3(building_position.x, 0.12, front_gate_edge + 6.0),
			8.0,
			DARK
		)
		# The adventure centre's rear gate opens onto the existing fuel-station forecourt.
		# Reuse that already-paved shared surface instead of laying a conflicting road over it.
		if building_id == "adventure_center":
			var adventure_root := get_node_or_null("Approved_" + building_id) as Node3D
			if adventure_root != null:
				adventure_root.set_meta("rear_access_mode", "shared_fuel_forecourt")
			continue
		_path_segment(
			self,
			"DualGateAccess_%s_RearAsphalt" % building_id,
			Vector3(building_position.x, 0.12, rear_gate_edge),
			Vector3(building_position.x, 0.12, rear_gate_edge - 6.0),
			8.0,
			DARK
		)



func _build_industrial_logistics_compound() -> void:
	# Compact logistics yard in the open north-eastern outer block.
	# It stays inside the outer ring and clear of the radial shortcut roads.
	var yard := Node3D.new()
	yard.name = "RoyalIndustrialLogisticsCompound"
	yard.position = Vector3(185.0, 0.0, -170.0)
	yard.add_to_group("city_world_geometry")
	yard.add_to_group("approved_city_buildings")
	add_child(yard)

	# A continuous paved, collision-backed yard supports walking and vehicle movement.
	_box(yard, "LogisticsYardPavement", Vector3(42.0, 0.16, 32.0), Vector3(0.0, -0.08, 0.0), Color(0.25, 0.28, 0.29))
	_add_static_box_collision(yard, "LogisticsYardWalkable", Vector3(42.0, 0.16, 32.0), Vector3(0.0, -0.08, 0.0))

	# Perimeter fence with a wide vehicle gate on the south-facing entrance.
	var fence_color := Color(0.34, 0.39, 0.40)
	_box(yard, "SecurityFenceNorth", Vector3(44.0, 2.5, 0.22), Vector3(0.0, 1.25, -16.0), fence_color)
	_box(yard, "SecurityFenceWest", Vector3(0.22, 2.5, 32.0), Vector3(-22.0, 1.25, 0.0), fence_color)
	_box(yard, "SecurityFenceEast", Vector3(0.22, 2.5, 32.0), Vector3(22.0, 1.25, 0.0), fence_color)
	_box(yard, "SecurityFenceSouthWest", Vector3(16.0, 2.5, 0.22), Vector3(-14.0, 1.25, 16.0), fence_color)
	_box(yard, "SecurityFenceSouthEast", Vector3(16.0, 2.5, 0.22), Vector3(14.0, 1.25, 16.0), fence_color)
	for gate_side in [-1.0, 1.0]:
		_box(yard, "GateStonePost", Vector3(0.8, 3.2, 0.8), Vector3(gate_side * 5.0, 1.6, 16.0), SAND)
		_box(yard, "GateGoldCap", Vector3(1.05, 0.22, 1.05), Vector3(gate_side * 5.0, 3.25, 16.0), GOLD)
	_box(yard, "SlidingSecurityGate", Vector3(8.8, 2.1, 0.16), Vector3(0.0, 1.05, 16.0), DARK)
	_box(yard, "GateGoldStripe", Vector3(8.8, 0.12, 0.2), Vector3(0.0, 1.8, 16.0), GOLD)

	# Reuse the approved facade-building generator for a compact administration office.
	_building(yard, "logistics_admin_office", "SHIPPING ADMINISTRATION", Vector3(-14.0, 0.0, -7.0), Vector2(8.0, 7.0), 5.5, TEAL)

	# Two-bay warehouse/hangar with a broad shutter facade and lightweight collision shell.
	var hangar := Node3D.new()
	hangar.name = "CargoWarehouseHangar"
	hangar.position = Vector3(7.0, 0.0, -7.0)
	hangar.add_to_group("approved_city_buildings")
	yard.add_child(hangar)
	_box(hangar, "HangarLeftWall", Vector3(0.45, 6.0, 12.0), Vector3(-9.0, 3.0, 0.0), IVORY)
	_box(hangar, "HangarRightWall", Vector3(0.45, 6.0, 12.0), Vector3(9.0, 3.0, 0.0), IVORY)
	_box(hangar, "HangarRearWall", Vector3(18.0, 6.0, 0.45), Vector3(0.0, 3.0, -6.0), IVORY)
	_box(hangar, "HangarFrontLeft", Vector3(4.0, 6.0, 0.45), Vector3(-7.0, 3.0, 6.0), IVORY)
	_box(hangar, "HangarFrontRight", Vector3(4.0, 6.0, 0.45), Vector3(7.0, 3.0, 6.0), IVORY)
	_box(hangar, "HangarRoof", Vector3(18.5, 0.45, 12.5), Vector3(0.0, 6.15, 0.0), DARK)
	_box(hangar, "HangarRoofGoldTrim", Vector3(18.8, 0.18, 12.8), Vector3(0.0, 5.88, 0.0), GOLD)
	_box(hangar, "HangarCargoShutter", Vector3(9.8, 4.8, 0.18), Vector3(0.0, 2.5, 6.12), Color(0.42, 0.47, 0.49))
	_box(hangar, "HangarSignPanel", Vector3(8.0, 0.9, 0.22), Vector3(0.0, 5.0, 6.25), DARK)
	var hangar_sign := Label3D.new()
	hangar_sign.name = "CargoWarehouseSign"
	hangar_sign.text = "CARGO  •  WAREHOUSE"
	hangar_sign.position = Vector3(0.0, 5.05, 6.4)
	hangar_sign.font_size = 28
	hangar_sign.pixel_size = 0.009
	hangar_sign.modulate = Color(1.0, 0.86, 0.58)
	hangar_sign.outline_size = 5
	hangar.add_child(hangar_sign)
	var hangar_body := StaticBody3D.new()
	hangar_body.name = "HangarCollisionShell"
	hangar.add_child(hangar_body)
	_add_collision_box(hangar_body, "HangarRearCollision", Vector3(18.0, 6.0, 0.45), Vector3(0.0, 3.0, -6.0))
	_add_collision_box(hangar_body, "HangarLeftCollision", Vector3(0.45, 6.0, 12.0), Vector3(-9.0, 3.0, 0.0))
	_add_collision_box(hangar_body, "HangarRightCollision", Vector3(0.45, 6.0, 12.0), Vector3(9.0, 3.0, 0.0))
	_add_collision_box(hangar_body, "HangarFrontLeftCollision", Vector3(4.0, 6.0, 0.45), Vector3(-7.0, 3.0, 6.0))
	_add_collision_box(hangar_body, "HangarFrontRightCollision", Vector3(4.0, 6.0, 0.45), Vector3(7.0, 3.0, 6.0))

	# Six reusable shipping-container modules in two neat rows.
	var container_colors := [
		Color(0.12, 0.25, 0.36), Color(0.55, 0.20, 0.15),
		Color(0.16, 0.34, 0.27), Color(0.68, 0.43, 0.17),
		Color(0.22, 0.29, 0.39), Color(0.48, 0.49, 0.45)
	]
	var container_index := 0
	for row_index in range(2):
		for column_index in range(3):
			var container := Node3D.new()
			container.name = "ShippingContainer_%02d" % (container_index + 1)
			container.position = Vector3(-14.0 + float(column_index) * 13.0, 0.0, 5.0 + float(row_index) * 5.0)
			yard.add_child(container)
			var container_color: Color = container_colors[container_index]
			_box(container, "ContainerBody", Vector3(10.0, 2.65, 2.8), Vector3(0.0, 1.325, 0.0), container_color)
			_box(container, "ContainerTopRib", Vector3(10.0, 0.08, 2.9), Vector3(0.0, 2.68, 0.0), Color(0.72, 0.72, 0.68))
			for rib_index in range(9):
				var rib_x := -4.5 + float(rib_index) * 1.125
				_box(container, "ContainerRib", Vector3(0.075, 2.45, 0.045), Vector3(rib_x, 1.325, 1.43), Color(0.78, 0.78, 0.73))
			container_index += 1

	# Marked loading lanes and a small security checkpoint make the yard readable at a glance.
	for lane_x in [-7.0, 7.0]:
		_box(yard, "LoadingLaneLine", Vector3(0.16, 0.035, 12.0), Vector3(lane_x, 0.02, 7.0), GOLD)
	_box(yard, "SecurityCheckpoint", Vector3(5.0, 2.6, 2.2), Vector3(0.0, 1.3, -14.0), DARK)
	_box(yard, "CheckpointRoof", Vector3(6.0, 0.35, 3.0), Vector3(0.0, 2.75, -14.0), GOLD)
	var checkpoint_sign := Label3D.new()
	checkpoint_sign.name = "SecurityCheckpointSign"
	checkpoint_sign.text = "SECURITY"
	checkpoint_sign.position = Vector3(0.0, 3.0, -12.4)
	checkpoint_sign.font_size = 24
	checkpoint_sign.pixel_size = 0.009
	checkpoint_sign.modulate = Color(1.0, 0.88, 0.62)
	checkpoint_sign.outline_size = 4
	yard.add_child(checkpoint_sign)

	# Clear approach apron connects the compound gate to the existing city street fabric.
	_box(self, "LogisticsCompoundAccessApron", Vector3(8.0, 0.12, 13.0), Vector3(185.0, 0.02, -147.5), DARK)
	_add_static_box_collision(self, "LogisticsCompoundAccessApronCollision", Vector3(8.0, 0.12, 13.0), Vector3(185.0, 0.02, -147.5))
	var compound_sign := Label3D.new()
	compound_sign.name = "LogisticsCompoundWayfinding"
	compound_sign.text = "LOGISTICS  •  INDUSTRIAL ZONE"
	compound_sign.position = Vector3(185.0, 4.0, -188.0)
	compound_sign.font_size = 34
	compound_sign.pixel_size = 0.012
	compound_sign.modulate = Color(1.0, 0.84, 0.48)
	compound_sign.outline_size = 6
	add_child(compound_sign)

func _build_open_fuel_station() -> void:
	# Open, drive-through forecourt on the approved west service edge.
	# No enclosed building, door, interaction prompt, or entry trigger is created.
	var station := Node3D.new()
	station.name = "OpenFuelStation"
	station.position = Vector3(-148.0, 0.0, 57.0)
	station.add_to_group("city_world_geometry")
	station.add_to_group("approved_city_buildings")
	add_child(station)

	# A broad, continuous paved surface remains open on the east side for vehicles
	# and pedestrians. Its footprint stays clear of the west parking court and
	# the neighbouring adventure-centre building.
	var forecourt := _box(station, "FuelStationForecourt", Vector3(16.0, 0.16, 24.0), Vector3(0.0, -0.08, 0.0), Color(0.22, 0.24, 0.25))
	var forecourt_material := _mat(Color(0.22, 0.24, 0.25))
	forecourt_material.roughness = 0.96
	forecourt.material_override = forecourt_material
	_add_static_box_collision(station, "FuelStationWalkableSurface", Vector3(16.0, 0.16, 24.0), Vector3(0.0, -0.08, 0.0))
	var driveway := _box(station, "FuelStationDrivewayConnector", Vector3(8.0, 0.12, 5.0), Vector3(5.5, -0.02, 4.0), Color(0.22, 0.24, 0.25))
	var driveway_material := _mat(Color(0.22, 0.24, 0.25))
	driveway_material.roughness = 0.96
	driveway.material_override = driveway_material
	_add_static_box_collision(station, "FuelStationDrivewayWalkable", Vector3(8.0, 0.12, 5.0), Vector3(5.5, -0.02, 4.0))

	# Give the imported station a restrained local fill light so its original
	# materials remain readable under the city's broad outdoor lighting.
	var station_fill := OmniLight3D.new()
	station_fill.name = "HorusStationMaterialFill"
	station_fill.position = Vector3(-1.0, 7.0, 0.0)
	station_fill.light_color = Color(1.0, 0.88, 0.70)
	station_fill.light_energy = 2.0
	station_fill.omni_range = 25.0
	station_fill.shadow_enabled = false
	station.add_child(station_fill)

	# Use the inspected original Horus GLB from Git LFS. The earlier lightweight
	# model remains untouched as a safe fallback if the source asset cannot load.
	var source_path := "res://assets/models/horus_gas_station/GLBGasStation.glb"
	var horus_document := GLTFDocument.new()
	var horus_state := GLTFState.new()
	var horus_error := horus_document.append_from_file(source_path, horus_state)
	var horus_model: Node3D = null
	if horus_error == OK:
		horus_model = horus_document.generate_scene(horus_state) as Node3D
	if horus_model == null:
		push_warning("Original Horus GLB could not be loaded (error %s); trying the preserved lightweight model." % horus_error)
		source_path = "res://assets/models/horus-gas-station.glb"
		var fallback_document := GLTFDocument.new()
		var fallback_state := GLTFState.new()
		if fallback_document.append_from_file(source_path, fallback_state) == OK:
			horus_model = fallback_document.generate_scene(fallback_state) as Node3D
	if horus_model != null:
		horus_model.name = "HorusGasStationGLB"
		horus_model.add_to_group("city_world_geometry")
		horus_model.set_meta("approved_asset_path", source_path)
		station.add_child(horus_model)
		_fit_horus_model_to_forecourt(horus_model, Vector2(14.0, 19.0), 7.0)
	else:
		push_warning("Both Horus station GLB assets failed to load; retaining the open forecourt.")

	var sign := Label3D.new()
	sign.name = "FuelStationSign"
	sign.text = "FUEL"
	sign.position = Vector3(-0.5, 6.0, -4.4)
	sign.rotation.y = PI
	sign.font_size = 44
	sign.pixel_size = 0.012
	sign.modulate = Color(1.0, 0.9, 0.64)
	sign.outline_size = 8
	station.add_child(sign)



func _fit_horus_model_to_forecourt(model: Node3D, footprint: Vector2, max_height: float) -> void:
	# Measure the actual imported mesh bounds, then uniformly fit and center the
	# model on the existing forecourt without editing the source GLB.
	var bounds := AABB()
	var has_bounds := false
	for item in model.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := item as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		var relative_transform := model.global_transform.affine_inverse() * mesh_instance.global_transform
		var mesh_bounds: AABB = mesh_instance.get_aabb()
		for ix in range(2):
			for iy in range(2):
				for iz in range(2):
					var corner := mesh_bounds.position + Vector3(mesh_bounds.size.x * ix, mesh_bounds.size.y * iy, mesh_bounds.size.z * iz)
					var point := relative_transform * corner
					bounds = AABB(point, Vector3.ZERO) if not has_bounds else bounds.expand(point)
					has_bounds = true
	if not has_bounds or bounds.size.x <= 0.001 or bounds.size.y <= 0.001 or bounds.size.z <= 0.001:
		push_warning("Horus station mesh bounds are empty; keeping its imported scale.")
		return
	var scale_x := footprint.x / bounds.size.x
	var scale_z := footprint.y / bounds.size.z
	var scale_y := max_height / bounds.size.y
	var fit_scale := minf(scale_x, minf(scale_z, scale_y))
	model.scale = Vector3.ONE * fit_scale
	model.position = Vector3(
		-(bounds.position.x + bounds.size.x * 0.5) * fit_scale,
		-bounds.position.y * fit_scale,
		-(bounds.position.z + bounds.size.z * 0.5) * fit_scale
	)
	model.set_meta("forecourt_fit_scale", fit_scale)

func _build_nile_waterfront() -> void:
	# The former enclosed marina basin is replaced by open sea. main.gd removes
	# the matching terrain footprint so there is no hidden walkable floor.
	var water := _box(self, "RoyalOpenSea", Vector3(540.0, 0.18, 280.0), Vector3(0.0, -0.12, -660.0), Color(0.025, 0.24, 0.34))
	var water_material := _mat(Color(0.035, 0.34, 0.48), 0.22)
	water_material.roughness = 0.12
	water_material.metallic = 0.28
	water_material.emission_enabled = true
	water_material.emission = Color(0.008, 0.075, 0.105)
	water_material.emission_energy_multiplier = 0.42
	water.material_override = water_material
	# Subtle parallel highlights break up the prototype's flat water plane while
	# staying inexpensive: a small set of thin, non-colliding surface strips.
	var ripple_material := StandardMaterial3D.new()
	ripple_material.albedo_color = Color(0.18, 0.58, 0.68, 0.48)
	ripple_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ripple_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ripple_material.roughness = 0.24
	for i in range(18):
		var ripple := MeshInstance3D.new()
		ripple.name = "OpenSeaSurfaceRipple_%02d" % i
		var ripple_mesh := BoxMesh.new()
		ripple_mesh.size = Vector3(84.0 - float(i % 3) * 12.0, 0.025, 0.10)
		ripple.mesh = ripple_mesh
		ripple.position = Vector3(0.0, 0.015, -535.0 - float(i) * 14.5)
		ripple.material_override = ripple_material
		ripple.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(ripple)
	# A restrained pale shoreline accent makes the water/beach boundary readable.
	var shore_material := _mat(Color(0.72, 0.66, 0.51))
	shore_material.roughness = 0.94
	_box(self, "RoyalBeachShoreline", Vector3(540.0, 0.06, 0.42), Vector3(0.0, 0.015, -520.0), Color(0.72, 0.66, 0.51)).material_override = shore_material
	# A continuous promenade forms the northern edge of the open-water beach.
	_box(self, "WaterfrontPromenade", Vector3(540.0, 0.28, 3.0), Vector3(0.0, 0.02, -505.0), SAND)
	for x in [-180.0, -120.0, -60.0, 60.0, 120.0, 180.0]:
		_box(self, "PromenadeLamp", Vector3(0.18, 3.0, 0.18), Vector3(x, 1.5, -508.0), GOLD)
		_box(self, "PromenadeLampHead", Vector3(0.8, 0.18, 0.8), Vector3(x, 3.0, -508.0), GOLD)
		_add_city_night_light(self, "PromenadeNightLight", Vector3(x, 2.9, -508.0), 8.0)


func _build_royal_sea_bridge() -> void:
	# Extended vehicle-capable copy of the Royal Ship Pier's ivory-and-gold visual language.
	# This is scene geometry only; boarding and vehicle availability are a later gameplay task.
	var bridge := Node3D.new()
	bridge.name = "RoyalShipStyleSeaBridge"
	bridge.position = Vector3(48.0, 0.0, -444.0)
	bridge.rotation.y = PI
	bridge.add_to_group("city_world_geometry")
	bridge.add_to_group("royal_sea_bridge")
	add_child(bridge)

	# Vehicle approach ties the bridge directly into the Royal Beach Club's
	# existing eastern access walk; the deck begins at the waterfront promenade.
	# One broad, vehicle-only approach: no pedestrian approach or separated footpath.
	_path_segment(self, "RoyalSeaBridgeVehicleApproach", Vector3(84.0, 0.12, -506.5), Vector3(48.0, 0.12, -520.0), 9.0, DARK)
	var deck_length := 60.0
	var deck_width := 12.0
	var deck_center_z := 106.0
	_box(bridge, "RoyalSeaBridgeFoundation", Vector3(deck_width + 0.8, 0.55, deck_length + 1.0), Vector3(0.0, -0.30, deck_center_z), DARK)
	_box(bridge, "RoyalSeaBridgeDeck", Vector3(deck_width, 0.32, deck_length), Vector3(0.0, 0.08, deck_center_z), IVORY)
	_box(bridge, "RoyalSeaBridgeGoldCenterLine", Vector3(0.16, 0.035, deck_length - 1.0), Vector3(0.0, 0.255, deck_center_z), GOLD)
	# Continuous vehicle deck with protective outer rails only; the full clear width is for cars.
	for side in [-1.0, 1.0]:
		_box(bridge, "RoyalSeaBridgeOuterRailBase", Vector3(0.32, 0.38, deck_length), Vector3(side * 5.82, 0.40, deck_center_z), GOLD)
		_box(bridge, "RoyalSeaBridgeTopHandrail", Vector3(0.22, 0.22, deck_length), Vector3(side * 5.82, 1.65, deck_center_z), GOLD)
		for post_index in range(16):
			var post_z := 77.5 + float(post_index) * 3.8
			_box(bridge, "RoyalSeaBridgeSafetyPost", Vector3(0.22, 1.35, 0.22), Vector3(side * 5.82, 0.92, post_z), IVORY)
			_box(bridge, "RoyalSeaBridgePostCap", Vector3(0.42, 0.12, 0.42), Vector3(side * 5.82, 1.66, post_z), GOLD)
		for lamp_z in [80.0, 92.0, 104.0, 116.0, 128.0]:
			_box(bridge, "RoyalSeaBridgeWarmGuideLight", Vector3(0.22, 0.18, 0.22), Vector3(side * 5.45, 0.42, lamp_z), GOLD)

	_add_static_box_collision(bridge, "RoyalSeaBridgeVehicleOnlyCollision", Vector3(deck_width, 0.48, deck_length), Vector3(0.0, 0.0, deck_center_z))
	# Wider end platform with a marked stop line and a short stair run to the floating dock.
	_box(bridge, "RoyalJetSkiArrivalPlatform", Vector3(18.0, 0.38, 14.0), Vector3(0.0, 0.08, 139.0), IVORY)
	_box(bridge, "RoyalJetSkiStopStrip", Vector3(15.0, 0.07, 0.55), Vector3(0.0, 0.32, 134.0), GOLD)
	for step_index in range(5):
		var step_size := Vector3(8.0, 0.22, 1.0)
		var step_at := Vector3(0.0, 0.42 + float(step_index) * 0.18, 141.0 + float(step_index) * 0.95)
		_box(bridge, "RoyalJetSkiAccessStep", step_size, step_at, SAND)
		_add_static_box_collision(bridge, "RoyalJetSkiAccessStepCollision", step_size, step_at)
	# Low bollards and continuous side rails protect the vehicle/pedestrian approach.
	for side in [-1.0, 1.0]:
		for post_index in range(4):
			var post_z := 65.0 + float(post_index) * 3.2
			_box(bridge, "RoyalSeaBridgeApproachSafetyPost", Vector3(0.28, 1.05, 0.28), Vector3(side * 3.0, 0.55, post_z), IVORY)
			_box(bridge, "RoyalSeaBridgeApproachGoldCap", Vector3(0.42, 0.12, 0.42), Vector3(side * 3.0, 1.10, post_z), GOLD)
	_add_static_box_collision(bridge, "RoyalJetSkiArrivalPlatformCollision", Vector3(18.0, 0.48, 14.0), Vector3(0.0, 0.0, 139.0))
	# Glowing circular interaction marker is a visual placeholder until the boarding system is built.
	var interaction_ring := MeshInstance3D.new()
	interaction_ring.name = "RoyalJetSkiInteractionCirclePreview"
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 1.05
	ring_mesh.outer_radius = 1.35
	ring_mesh.rings = 8
	ring_mesh.ring_segments = 24
	interaction_ring.mesh = ring_mesh
	interaction_ring.position = Vector3(0.0, 0.42, 132.0)
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color(0.20, 0.82, 0.92)
	ring_material.emission_enabled = true
	ring_material.emission = Color(0.10, 0.72, 1.0)
	ring_material.emission_energy_multiplier = 2.0
	interaction_ring.material_override = ring_material
	bridge.add_child(interaction_ring)
	var title := Label3D.new()
	title.name = "RoyalJetSkiBoardingLabel"
	title.text = "ROYAL JET SKI"
	title.position = Vector3(0.0, 2.2, 130.0)
	title.font_size = 34
	title.pixel_size = 0.012
	title.modulate = Color(1.0, 0.88, 0.58)
	title.outline_size = 6
	bridge.add_child(title)


func _build_jet_ski_course() -> void:
	# Visual course layout only: authoritative watercraft movement and race
	# validation are implemented in a later gameplay stage.
	var course := Node3D.new()
	course.name = "RoyalJetSkiCourse"
	course.position.z = -432.0
	course.rotation.y = PI
	course.add_to_group("city_world_geometry")
	course.add_to_group("royal_jet_ski_course")
	add_child(course)
	_add_jet_ski_gate(course, "Start", 96.0, "START")
	_add_jet_ski_gate(course, "Checkpoint1", 111.0, "CHECKPOINT 1")
	_add_jet_ski_gate(course, "Checkpoint2", 126.0, "CHECKPOINT 2")
	_add_jet_ski_gate(course, "Checkpoint3", 141.0, "CHECKPOINT 3")
	_add_jet_ski_gate(course, "Finish", 148.0, "FINISH")


func _add_jet_ski_gate(parent: Node3D, gate_id: String, z_position: float, label_text: String) -> void:
	var gate := Node3D.new()
	gate.name = "JetSkiGate_" + gate_id
	gate.position = Vector3(0.0, 0.0, z_position)
	parent.add_child(gate)
	var gate_gold := gate_id == "Start" or gate_id == "Finish"
	var gate_color := GOLD if gate_gold else TEAL
	var post_material := _mat(gate_color, 0.32)
	# Full-width raised marker frame makes every checkpoint legible from the
	# shoreline and from the race approach, not just as two distant buoys.
	for side in [-1.0, 1.0]:
		var post := MeshInstance3D.new()
		post.name = "GateFramePost"
		var post_mesh := BoxMesh.new()
		post_mesh.size = Vector3(0.42, 5.2, 0.42)
		post.mesh = post_mesh
		post.position = Vector3(side * 21.0, 2.55, 0.0)
		post.material_override = post_material
		post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gate.add_child(post)
		var buoy := MeshInstance3D.new()
		buoy.name = "GateBuoy"
		var sphere := SphereMesh.new()
		sphere.radius = 1.05 if gate_gold else 0.9
		sphere.height = sphere.radius * 2.0
		buoy.mesh = sphere
		buoy.position = Vector3(side * 21.0, 0.15, 0.0)
		buoy.material_override = _mat(gate_color, 0.22)
		buoy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gate.add_child(buoy)
	var crossbar := MeshInstance3D.new()
	crossbar.name = "GateFrameCrossbar"
	var crossbar_mesh := BoxMesh.new()
	crossbar_mesh.size = Vector3(42.5, 0.38, 0.48)
	crossbar.mesh = crossbar_mesh
	crossbar.position = Vector3(0.0, 5.15, 0.0)
	crossbar.material_override = post_material
	crossbar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	gate.add_child(crossbar)
	var marker := Label3D.new()
	marker.name = "GateLabel"
	marker.text = label_text
	marker.position = Vector3(0.0, 3.0, 0.0)
	marker.font_size = 26
	marker.pixel_size = 0.012
	marker.modulate = Color(1.0, 0.88, 0.58)
	marker.outline_size = 5
	marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gate.add_child(marker)

func _build_pyramids() -> void:
	# Place the Giza landmarks beyond the northern city skyline so they read as a distant desert region.
	# The expanded ground in main.gd extends to z=-340; these landmarks remain inside the playable world.
	var pyramid_positions: Array[Vector3] = [
		Vector3(-48.0, 0.0, -252.0),
		Vector3(0.0, 0.0, -270.0),
		Vector3(48.0, 0.0, -252.0)
	]
	for i in range(pyramid_positions.size()):
		var pyramid := MeshInstance3D.new()
		pyramid.name = "DistantGizaPyramid_%d" % (i + 1)
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.0
		mesh.bottom_radius = 18.0 - i * 2.0
		mesh.height = 34.0 - i * 3.0
		mesh.radial_segments = 4
		mesh.rings = 1
		pyramid.mesh = mesh
		pyramid.position = pyramid_positions[i] + Vector3(0.0, mesh.height * 0.5, 0.0)
		pyramid.material_override = _mat(Color(0.72, 0.58, 0.38))
		pyramid.add_to_group("city_distant_landmarks")
		pyramid.add_to_group("city_world_geometry")
		pyramid.visibility_range_begin = 0.0
		pyramid.visibility_range_end = 500.0
		pyramid.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pyramid)
	var sphinx := MeshInstance3D.new()
	sphinx.name = "DistantSphinxLandmark"
	var sphinx_mesh := BoxMesh.new()
	sphinx_mesh.size = Vector3(12.0, 4.0, 5.0)
	sphinx.mesh = sphinx_mesh
	sphinx.position = Vector3(70.0, 2.0, -246.0)
	sphinx.material_override = _mat(SAND)
	sphinx.add_to_group("city_distant_landmarks")
	sphinx.add_to_group("city_world_geometry")
	sphinx.visibility_range_begin = 0.0
	sphinx.visibility_range_end = 500.0
	sphinx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sphinx)

func _build_royal_gate_and_square() -> void:
	# The approved GLB is the single source of truth for the royal gate visual.
	_box(self, "RoyalSquare", Vector3(46, 0.22, 30), Vector3(0, 0.03, -42), SAND)
	_add_static_box_collision(self, "RoyalSquareWalkable", Vector3(46, 0.22, 30), Vector3(0, 0.03, -42))
	# Thin inlaid gold border refines the existing plaza without raising obstacles.
	var plaza_gold := _mat(Color(0.82, 0.60, 0.27), 0.62)
	plaza_gold.emission_enabled = true
	plaza_gold.emission = Color(0.38, 0.19, 0.055)
	plaza_gold.emission_energy_multiplier = 0.24
	for side in [-1.0, 1.0]:
		var long_inlay := _box(self, "RoyalSquareGoldPerimeter", Vector3(0.10, 0.025, 29.4), Vector3(side * 22.55, 0.155, -42.0), GOLD)
		long_inlay.material_override = plaza_gold
		var short_inlay := _box(self, "RoyalSquareGoldPerimeter", Vector3(45.0, 0.025, 0.10), Vector3(0.0, 0.155, -42.0 + side * 14.65), GOLD)
		short_inlay.material_override = plaza_gold

	var gate_scene := load("res://assets/models/royal_gate.glb") as PackedScene
	assert(gate_scene != null, "Approved royal gate GLB could not be loaded.")
	var gate := gate_scene.instantiate() as Node3D
	assert(gate != null, "Approved royal gate GLB root must be Node3D.")
	gate.name = "RoyalFounderGate"
	# Blender's Z-up export is converted to Godot's Y-up axes by the glTF importer.
	# Lower the continuous roadway to ground level; keep the founder crest facing the square.
	gate.position = Vector3(0.0, -0.965, -48.0)
	gate.add_to_group("city_world_geometry")
	gate.add_to_group("approved_city_landmarks")
	add_child(gate)

	# The GLB roadway is level and 8.2 m wide. Collision is limited to the two pylons;
	# nothing is placed across the central vehicle passage.
	for side: float in [-1.0, 1.0]:
		_add_static_box_collision(
			gate,
			"RoyalGatePylonCollision",
			Vector3(6.5, 12.0, 5.2),
			Vector3(side * 8.0, 6.965, 0.0)
		)
	_add_static_box_collision(
		gate,
		"RoyalEntranceWalkableCollision",
		Vector3(8.2, 0.22, 42.0),
		Vector3(0.0, 1.075, 1.5)
	)

	assert(gate.get_child_count() > 0, "Royal gate GLB must contain imported visual nodes.")
	assert(ResourceLoader.exists("res://assets/models/royal_gate.glb"))

func _build_main_street_wall_ads() -> void:
	# Founder identity is painted directly onto selected side facades like a permanent wall mural.
	# There is no signboard, backing slab, frame, or raised border.
	var portrait_path := "res://assets/founder/founder_portrait.jpg"
	if not ResourceLoader.exists(portrait_path):
		push_warning("تعذر تحميل صورة جدارية المؤسس: " + portrait_path)
		return
	var portrait_texture := load(portrait_path) as Texture2D
	if portrait_texture == null:
		push_warning("ملف صورة المؤسس ليس Texture2D صالحاً للجدارية.")
		return

	var targets := [
		{"id":"royal_bank", "width":12.0, "side":1.0},
		{"id":"supermarket", "width":10.0, "side":-1.0},
		{"id":"market", "width":12.0, "side":1.0},
		{"id":"employment_center", "width":11.0, "side":-1.0},
		{"id":"main_restaurant", "width":12.0, "side":1.0},
		{"id":"royal_cafe", "width":10.0, "side":-1.0},
		{"id":"cinema", "width":12.0, "side":1.0},
		{"id":"royal_theater", "width":13.0, "side":-1.0},
		{"id":"stadium", "width":16.0, "side":1.0},
		{"id":"sports_club", "width":12.0, "side":-1.0},
		{"id":"water_city", "width":14.0, "side":1.0},
		{"id":"daily_arcade", "width":13.0, "side":-1.0}
	]
	var portrait_material := StandardMaterial3D.new()
	portrait_material.albedo_texture = portrait_texture
	portrait_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	portrait_material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	portrait_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	portrait_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	portrait_material.alpha_scissor_threshold = 0.05

	for index in range(targets.size()):
		var spec: Dictionary = targets[index]
		var building := get_node_or_null("Approved_" + str(spec["id"])) as Node3D
		if building == null:
			continue
		var side := float(spec["side"])
		var width := float(spec["width"])
		# Refinish the complete visible facade shell in warm Egyptian sandstone.
		# The mural can be viewed from different camera angles, so recolor every
		# structural wall section rather than only one side panel.
		var sandstone_wall := StandardMaterial3D.new()
		sandstone_wall.albedo_color = Color(0.72, 0.61, 0.46)
		sandstone_wall.roughness = 0.96
		sandstone_wall.metallic = 0.0
		# Keep the sandstone hue stable in the low-light production preview and
		# under mobile day/night ambient changes; the wall remains matte and non-metallic.
		sandstone_wall.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		sandstone_wall.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		for facade_name in ["LeftFacade", "RightFacade", "RearFacade", "FrontLeftFacade", "FrontRightFacade", "FrontDoorLintel"]:
			var facade_piece := building.get_node_or_null(facade_name) as MeshInstance3D
			if facade_piece != null:
				facade_piece.material_override = sandstone_wall
		# The detailed facade disappears beyond 140m. Its LOD proxy used the
		# generic ivory body, which caused the distant mural buildings to lose
		# the sandstone finish. Match the proxy body to the real facade material.
		var lod_body := building.get_node_or_null("BuildingLODProxy/LowDetailBuildingBody") as MeshInstance3D
		if lod_body != null:
			lod_body.material_override = sandstone_wall
		var mural := Node3D.new()
		mural.name = "FounderWallMural_" + str(spec["id"])
		# The image and lettering sit almost flush to the plaster facade, with no projecting frame.
		mural.position = Vector3(side * (width * 0.5 + 0.012), 4.75, 0.0)
		mural.rotation.y = PI * 0.5 if side > 0.0 else -PI * 0.5
		mural.add_to_group("main_street_wall_advertisements")
		building.add_child(mural)

		var portrait := MeshInstance3D.new()
		portrait.name = "FounderPortraitWallPrint"
		var portrait_mesh := QuadMesh.new()
		portrait_mesh.size = Vector2(2.75, 1.42)
		portrait.mesh = portrait_mesh
		portrait.position = Vector3(0.0, 0.43, 0.19)
		portrait.material_override = portrait_material
		portrait.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mural.add_child(portrait)

		# Gold lettering is applied directly to the wall below the portrait, like painted signage.
		var name_label := Label3D.new()
		name_label.name = "FounderMuralName"
		name_label.text = "GAMAL ALARABY"
		name_label.position = Vector3(0.0, -0.57, 0.19)
		name_label.font_size = 32
		name_label.pixel_size = 0.008
		name_label.modulate = Color(0.82, 0.57, 0.23)
		name_label.outline_size = 2
		name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mural.add_child(name_label)

		var title_label := Label3D.new()
		title_label.name = "FounderMuralTitle"
		title_label.text = "FOUNDER OF KING OF EGYPT CITY"
		title_label.position = Vector3(0.0, -0.88, 0.19)
		title_label.font_size = 13
		title_label.pixel_size = 0.008
		title_label.modulate = Color(0.68, 0.48, 0.24)
		title_label.outline_size = 1
		title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		mural.add_child(title_label)

		_add_founder_mural_inlay(mural)


func _add_founder_mural_inlay(parent: Node3D) -> void:
	# Integrated Egyptian architectural relief: carved stone pilasters and gold
	# inlay ornaments sit on the facade itself; no plaque or closed picture frame.
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color(0.78, 0.57, 0.25)
	gold.metallic = 0.68
	gold.roughness = 0.28
	gold.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL

	var sandstone := StandardMaterial3D.new()
	sandstone.albedo_color = Color(0.62, 0.48, 0.31)
	sandstone.roughness = 0.82

	# Two shallow carved pilasters visually belong to the building facade.
	for side in [-1.0, 1.0]:
		var pillar := MeshInstance3D.new()
		pillar.name = "FounderMuralCarvedPilaster"
		var pillar_mesh := BoxMesh.new()
		pillar_mesh.size = Vector3(0.16, 2.42, 0.11)
		pillar.mesh = pillar_mesh
		pillar.position = Vector3(side * 1.88, 0.28, 0.13)
		pillar.material_override = sandstone
		pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(pillar)

		# Fine gold grooves run vertically through the stone, like temple carving.
		for groove_x in [-0.045, 0.045]:
			var groove := MeshInstance3D.new()
			groove.name = "FounderMuralPilasterGoldGroove"
			var groove_mesh := BoxMesh.new()
			groove_mesh.size = Vector3(0.012, 2.18, 0.014)
			groove.mesh = groove_mesh
			groove.position = Vector3(side * 1.88 + groove_x, 0.28, 0.192)
			groove.material_override = gold
			groove.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(groove)

		# Lotus-inspired capitals and bases, deliberately separated from a frame.
		for cap_y in [-0.88, 1.44]:
			var capital := MeshInstance3D.new()
			capital.name = "FounderMuralLotusCapital"
			var capital_mesh := BoxMesh.new()
			capital_mesh.size = Vector3(0.28, 0.12, 0.13)
			capital.mesh = capital_mesh
			capital.position = Vector3(side * 1.88, cap_y, 0.17)
			capital.material_override = gold
			capital.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(capital)

		# Small diamond reliefs echo Egyptian wall engraving.
		for diamond_y in [-0.48, 0.0, 0.48]:
			var diamond := MeshInstance3D.new()
			diamond.name = "FounderMuralDiamondRelief"
			var diamond_mesh := BoxMesh.new()
			diamond_mesh.size = Vector3(0.095, 0.095, 0.035)
			diamond.mesh = diamond_mesh
			diamond.position = Vector3(side * 1.88, diamond_y, 0.205)
			diamond.rotation.z = PI * 0.25
			diamond.material_override = gold
			diamond.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(diamond)

	# Winged-sun inspired crown above the portrait, not a rectangular border.
	for side in [-1.0, 1.0]:
		for segment in range(3):
			var wing := MeshInstance3D.new()
			wing.name = "FounderMuralWingFeather"
			var wing_mesh := BoxMesh.new()
			wing_mesh.size = Vector3(0.42 - float(segment) * 0.075, 0.035, 0.025)
			wing.mesh = wing_mesh
			wing.position = Vector3(side * (0.42 + float(segment) * 0.27), 1.43 - float(segment) * 0.075, 0.205)
			wing.rotation.z = -side * (0.08 + float(segment) * 0.07)
			wing.material_override = gold
			wing.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			parent.add_child(wing)

	var sun := MeshInstance3D.new()
	sun.name = "FounderMuralSunDisk"
	var sun_mesh := CylinderMesh.new()
	sun_mesh.top_radius = 0.13
	sun_mesh.bottom_radius = 0.13
	sun_mesh.height = 0.025
	sun_mesh.radial_segments = 32
	sun.mesh = sun_mesh
	sun.position = Vector3(0.0, 1.43, 0.215)
	sun.rotation.x = PI * 0.5
	sun.material_override = gold
	sun.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(sun)

	# A restrained lower engraved rule ties the lettering into the masonry.
	var lower_rule := MeshInstance3D.new()
	lower_rule.name = "FounderMuralEngravedLowerRule"
	var rule_mesh := BoxMesh.new()
	rule_mesh.size = Vector3(2.45, 0.022, 0.018)
	lower_rule.mesh = rule_mesh
	lower_rule.position = Vector3(0.0, -1.08, 0.19)
	lower_rule.material_override = gold
	lower_rule.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(lower_rule)

func _tree(parent: Node3D, label: String, at: Vector3, scale_factor: float = 1.0) -> void:
	var root := Node3D.new()
	root.name = label
	root.position = at
	parent.add_child(root)
	var trunk := MeshInstance3D.new()
	trunk.name = "Trunk"
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.18 * scale_factor
	trunk_mesh.bottom_radius = 0.28 * scale_factor
	trunk_mesh.height = 3.2 * scale_factor
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.6 * scale_factor
	trunk.material_override = _mat(Color(0.38, 0.24, 0.13))
	trunk.add_to_group("city_world_geometry")
	root.add_child(trunk)
	for i in range(5):
		var leaf := MeshInstance3D.new()
		leaf.name = "PalmFrond_%d" % i
		var leaf_mesh := BoxMesh.new()
		leaf_mesh.size = Vector3(0.42 * scale_factor, 0.16 * scale_factor, 2.6 * scale_factor)
		leaf.mesh = leaf_mesh
		leaf.position = Vector3(0, 3.15 * scale_factor, 0)
		leaf.rotation.y = TAU * float(i) / 5.0
		leaf.rotation.x = -0.24
		leaf.material_override = _mat(Color(0.16, 0.34, 0.20))
		leaf.add_to_group("city_world_geometry")
		root.add_child(leaf)
	_add_tree_lod_proxy(root, scale_factor)


func _add_tree_lod_proxy(root: Node3D, scale_factor: float) -> void:
	# Keep the five-frond palm close to the player; use a compact two-mesh silhouette at distance.
	for child in root.get_children():
		if child is GeometryInstance3D:
			child.visibility_range_end = 90.0

	var proxy := Node3D.new()
	proxy.name = "PalmLODProxy"
	root.add_child(proxy)

	var trunk := MeshInstance3D.new()
	trunk.name = "LowDetailTrunk"
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.13 * scale_factor
	trunk_mesh.bottom_radius = 0.22 * scale_factor
	trunk_mesh.height = 3.2 * scale_factor
	trunk_mesh.radial_segments = 5
	trunk.mesh = trunk_mesh
	trunk.position.y = 1.6 * scale_factor
	trunk.material_override = _mat(Color(0.38, 0.24, 0.13))
	trunk.visibility_range_begin = 90.0
	trunk.visibility_range_end = 480.0
	trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trunk.add_to_group("city_world_geometry")
	proxy.add_child(trunk)

	var crown := MeshInstance3D.new()
	crown.name = "LowDetailPalmCrown"
	var crown_mesh := SphereMesh.new()
	crown_mesh.radius = 1.25 * scale_factor
	crown_mesh.height = 0.75 * scale_factor
	crown_mesh.radial_segments = 5
	crown_mesh.rings = 3
	crown.mesh = crown_mesh
	crown.position.y = 3.15 * scale_factor
	crown.material_override = _mat(Color(0.16, 0.34, 0.20))
	crown.visibility_range_begin = 90.0
	crown.visibility_range_end = 480.0
	crown.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crown.add_to_group("city_world_geometry")
	proxy.add_child(crown)

func _garden_lawn_material() -> ShaderMaterial:
	# One shared, low-cost shader gives the existing lawn patches subtle grass variation.
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_disabled;
void fragment() {
	vec2 p = UV * vec2(42.0, 42.0);
	float blades = sin(p.x * 1.7 + sin(p.y * 0.8)) * sin(p.y * 1.25);
	float flecks = sin(p.x * 5.1 + p.y * 2.3) * sin(p.y * 4.4 - p.x * 1.2);
	float variation = blades * 0.035 + flecks * 0.012;
	vec3 grass = vec3(0.105, 0.245, 0.115);
	ALBEDO = clamp(grass + vec3(variation * 0.58, variation, variation * 0.42), vec3(0.0), vec3(1.0));
	ROUGHNESS = 1.0;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _build_royal_square_landscaping() -> void:
	# Keep the center of the plaza open for large player gatherings.
	for x in [-25.0, 25.0]:
		for z in [-58.0, -23.0]:
			_tree(self, "RoyalSquarePalm", Vector3(x, 0, z), 1.15)
	for x in [-19.0, 19.0]:
		_box(self, "RoyalSquarePlanter", Vector3(2.2, 0.45, 2.2), Vector3(x, 0.23, -42), SAND)
	# Low golden edge markers frame the gathering space without blocking entrances.
	var marker_gold := _mat(Color(0.88, 0.65, 0.30), 0.66)
	marker_gold.emission_enabled = true
	marker_gold.emission = Color(0.38, 0.19, 0.055)
	marker_gold.emission_energy_multiplier = 0.22
	for x in [-20.0, -10.0, 10.0, 20.0]:
		var marker := _box(self, "RoyalSquareEdgeMarker", Vector3(0.35, 0.65, 0.35), Vector3(x, 0.34, -27.5), GOLD)
		marker.material_override = marker_gold

func _build_waterfront_landscaping() -> void:
	for x in range(-60, 61, 20):
		# Keep the ship approach and pier centerline free of palms.
		if x != 0:
			_tree(self, "WaterfrontPalm", Vector3(float(x) * 3.0, 0, -498.0), 0.9)


func _build_beach_handball_court() -> void:
	# Open sandy beach-handball area on the expanded eastern beach.
	# It is a walkable outdoor court, not an enclosed building or interaction point.
	var beach := Node3D.new()
	beach.name = "BeachHandballCourt"
	beach.position = Vector3(180.0, 0.0, -430.0)
	beach.add_to_group("city_world_geometry")
	add_child(beach)

	# Broad sand apron gives players room to enter, move around and leave the court.
	_box(beach, "BeachSandApron", Vector3(42.0, 0.16, 36.0), Vector3(0.0, -0.08, 0.0), Color(0.78, 0.67, 0.48))
	_add_static_box_collision(beach, "BeachSandWalkable", Vector3(42.0, 0.16, 36.0), Vector3(0.0, -0.08, 0.0))

	# Official-style beach handball playing rectangle: 27 x 12 metres.
	var court_half_length := 13.5
	var court_half_width := 6.0
	var line_y := 0.025
	var line_color := IVORY
	_box(beach, "HandballSideline_North", Vector3(27.0, 0.045, 0.12), Vector3(0.0, line_y, -court_half_width), line_color)
	_box(beach, "HandballSideline_South", Vector3(27.0, 0.045, 0.12), Vector3(0.0, line_y, court_half_width), line_color)
	_box(beach, "HandballGoalLine_West", Vector3(0.12, 0.045, 12.0), Vector3(-court_half_length, line_y, 0.0), line_color)
	_box(beach, "HandballGoalLine_East", Vector3(0.12, 0.045, 12.0), Vector3(court_half_length, line_y, 0.0), line_color)
	_box(beach, "HandballCenterLine", Vector3(0.10, 0.045, 12.0), Vector3(0.0, line_y, 0.0), line_color)

	# Two open goals with visible posts, crossbars and lightweight net mesh lines.
	for side in [-1.0, 1.0]:
		var goal := Node3D.new()
		goal.name = "BeachHandballGoal_West" if side < 0.0 else "BeachHandballGoal_East"
		goal.position = Vector3(side * court_half_length, 0.0, 0.0)
		beach.add_child(goal)
		for post_side in [-1.0, 1.0]:
			_box(goal, "GoalPost", Vector3(0.18, 2.0, 0.18), Vector3(0.0, 1.0, post_side * 1.5), IVORY)
		_box(goal, "GoalCrossbar", Vector3(0.18, 0.18, 3.18), Vector3(0.0, 2.0, 0.0), GOLD)
		var net_color := Color(0.92, 0.94, 0.88, 0.28)
		var net_backing := _box(goal, "GoalNetBacking", Vector3(0.05, 1.78, 3.0), Vector3(side * 0.55, 0.95, 0.0), net_color)
		var net_material := _mat(net_color)
		net_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		net_backing.material_override = net_material
		for net_index in range(1, 5):
			var net_z := -1.5 + float(net_index) * 0.6
			_box(goal, "GoalNetVerticalCord", Vector3(0.07, 1.75, 0.035), Vector3(side * 0.58, 0.95, net_z), IVORY)
		for net_index in range(1, 4):
			var net_y := 0.45 + float(net_index) * 0.42
			_box(goal, "GoalNetHorizontalCord", Vector3(0.07, 0.035, 3.0), Vector3(side * 0.58, net_y, 0.0), IVORY)

	var sign := Label3D.new()
	sign.name = "BeachHandballSign"
	sign.text = "BEACH HANDBALL"
	sign.position = Vector3(0.0, 2.4, -16.0)
	sign.font_size = 34
	sign.pixel_size = 0.012
	sign.modulate = Color(1.0, 0.92, 0.72)
	sign.outline_size = 6
	beach.add_child(sign)



func _add_decorative_fence_multimesh(parent: Node3D, label: String, mesh: Mesh, positions: Array[Vector3], color: Color) -> void:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = mesh
	multi.instance_count = positions.size()
	for index in range(positions.size()):
		multi.set_instance_transform(index, Transform3D(Basis(), positions[index]))
	var instance := MultiMeshInstance3D.new()
	instance.name = label
	instance.multimesh = multi
	instance.material_override = _mat(color, 0.22)
	instance.add_to_group("city_world_geometry")
	parent.add_child(instance)


func _build_decorative_fenced_pitch(pitch_name: String, title: String, at: Vector3, width: float, depth: float, turf_color: Color, sport: String) -> void:
	var pitch := Node3D.new()
	pitch.name = pitch_name
	pitch.position = at
	pitch.add_to_group("city_world_geometry")
	add_child(pitch)

	# Decorative-only court: no gameplay scripts, triggers, or collision bodies.
	_box(pitch, "PitchTurf", Vector3(width, 0.14, depth), Vector3(0.0, -0.07, 0.0), turf_color)
	var line_y := 0.015
	var line_color := Color(0.94, 0.94, 0.86)
	_box(pitch, "PitchTouchlineNorth", Vector3(width, 0.045, 0.12), Vector3(0.0, line_y, -depth * 0.5), line_color)
	_box(pitch, "PitchTouchlineSouth", Vector3(width, 0.045, 0.12), Vector3(0.0, line_y, depth * 0.5), line_color)
	_box(pitch, "PitchGoalLineWest", Vector3(0.12, 0.045, depth), Vector3(-width * 0.5, line_y, 0.0), line_color)
	_box(pitch, "PitchGoalLineEast", Vector3(0.12, 0.045, depth), Vector3(width * 0.5, line_y, 0.0), line_color)
	_box(pitch, "PitchCenterLine", Vector3(0.10, 0.045, depth), Vector3(0.0, line_y, 0.0), line_color)

	if sport == "football":
		for side in [-1.0, 1.0]:
			var goal_x: float = side * (width * 0.5 - 0.12)
			for post_side in [-1.0, 1.0]:
				_box(pitch, "FootballGoalPost", Vector3(0.16, 2.1, 0.16), Vector3(goal_x, 1.05, post_side * 1.65), line_color)
			_box(pitch, "FootballGoalCrossbar", Vector3(0.16, 0.16, 3.3), Vector3(goal_x, 2.1, 0.0), GOLD)
	else:
		for side in [-1.0, 1.0]:
			var hoop_x: float = side * (width * 0.5 - 0.35)
			_box(pitch, "BasketballBackboard", Vector3(0.18, 1.1, 1.8), Vector3(hoop_x, 3.0, 0.0), IVORY)
			_box(pitch, "BasketballRim", Vector3(0.8, 0.10, 0.10), Vector3(hoop_x - side * 0.48, 2.55, 0.0), GOLD)
			_box(pitch, "BasketballSupport", Vector3(0.16, 2.8, 0.16), Vector3(hoop_x + side * 0.55, 1.4, 0.0), DARK)

	# Realistic-looking metal mesh represented by batched thin bars for mobile rendering.
	var vertical_positions: Array[Vector3] = []
	var x_steps := int(ceil(width / 1.5))
	var z_steps := int(ceil(depth / 1.5))
	for index in range(x_steps + 1):
		var x := -width * 0.5 + width * float(index) / float(x_steps)
		vertical_positions.append(Vector3(x, 1.25, -depth * 0.5))
		vertical_positions.append(Vector3(x, 1.25, depth * 0.5))
	for index in range(1, z_steps):
		var z := -depth * 0.5 + depth * float(index) / float(z_steps)
		vertical_positions.append(Vector3(-width * 0.5, 1.25, z))
		vertical_positions.append(Vector3(width * 0.5, 1.25, z))
	var vertical_mesh := BoxMesh.new()
	vertical_mesh.size = Vector3(0.045, 2.5, 0.045)
	_add_decorative_fence_multimesh(pitch, "NetFenceVerticalWires", vertical_mesh, vertical_positions, Color(0.35, 0.41, 0.42))

	var horizontal_x_positions: Array[Vector3] = []
	var horizontal_z_positions: Array[Vector3] = []
	for rail_y in [0.5, 1.0, 1.5, 2.0, 2.48]:
		for side in [-1.0, 1.0]:
			horizontal_x_positions.append(Vector3(0.0, rail_y, side * depth * 0.5))
			horizontal_z_positions.append(Vector3(side * width * 0.5, rail_y, 0.0))
	var horizontal_x_mesh := BoxMesh.new()
	horizontal_x_mesh.size = Vector3(width, 0.045, 0.045)
	_add_decorative_fence_multimesh(pitch, "NetFenceLongRails", horizontal_x_mesh, horizontal_x_positions, Color(0.35, 0.41, 0.42))
	var horizontal_z_mesh := BoxMesh.new()
	horizontal_z_mesh.size = Vector3(0.045, 0.045, depth)
	_add_decorative_fence_multimesh(pitch, "NetFenceEndRails", horizontal_z_mesh, horizontal_z_positions, Color(0.35, 0.41, 0.42))

	# Four heavier corner posts and a small identification sign finish the fenced enclosure.
	for side_x in [-1.0, 1.0]:
		for side_z in [-1.0, 1.0]:
			_box(pitch, "FenceCornerPost", Vector3(0.14, 2.65, 0.14), Vector3(side_x * width * 0.5, 1.325, side_z * depth * 0.5), DARK)
	var sign := Label3D.new()
	sign.name = "DecorativePitchSign"
	sign.text = title
	sign.position = Vector3(0.0, 3.1, -depth * 0.5 - 0.8)
	sign.font_size = 24
	sign.pixel_size = 0.009
	sign.modulate = Color(1.0, 0.88, 0.65)
	sign.outline_size = 4
	pitch.add_child(sign)


func _build_decorative_fenced_pitches() -> void:
	# Independent sports pocket in the vacant western block between the perimeter loop and west building row.
	# Both courts remain together, clear of the royal bank, existing buildings, and the main cross streets.
	_build_decorative_fenced_pitch("DecorativeFootballPitch", "FOOTBALL", Vector3(-160.0, 0.0, -125.0), 26.0, 16.0, Color(0.16, 0.38, 0.23), "football")
	_build_decorative_fenced_pitch("DecorativeBasketballCourt", "BASKETBALL", Vector3(-160.0, 0.0, -92.0), 22.0, 14.0, Color(0.20, 0.32, 0.39), "basketball")


func _build_royal_ship_boarding_bridge() -> void:
	# Independent ivory-and-gold copy of the waterfront bridge, positioned west
	# of the jet-ski slalom so the ship has its own clear approach.
	var bridge := Node3D.new()
	bridge.name = "RoyalCivilizationsShipBoardingBridge"
	bridge.position = Vector3(-45.0, 0.0, -441.0)
	bridge.rotation.y = PI
	bridge.add_to_group("city_world_geometry")
	bridge.add_to_group("royal_ship_boarding_bridge")
	add_child(bridge)

	var deck_width := 12.0
	var deck_length := 120.0
	var deck_center_z := 139.0
	_path_segment(self, "ShipBridgeShoreApproach", Vector3(-45.0, 0.12, -517.0), Vector3(-45.0, 0.12, -520.0), 9.0, DARK)
	_box(bridge, "ShipBridgeFoundation", Vector3(deck_width + 0.8, 0.55, deck_length + 1.0), Vector3(0.0, -0.30, deck_center_z), DARK)
	_box(bridge, "ShipBridgeDeck", Vector3(deck_width, 0.32, deck_length), Vector3(0.0, 0.08, deck_center_z), IVORY)
	_box(bridge, "ShipBridgeGoldCenterLine", Vector3(0.16, 0.035, deck_length - 1.0), Vector3(0.0, 0.255, deck_center_z), GOLD)
	for side in [-1.0, 1.0]:
		_box(bridge, "ShipBridgeOuterRailBase", Vector3(0.32, 0.38, deck_length), Vector3(side * 5.82, 0.40, deck_center_z), GOLD)
		_box(bridge, "ShipBridgeTopHandrail", Vector3(0.22, 0.22, deck_length), Vector3(side * 5.82, 1.65, deck_center_z), GOLD)
		for post_index in range(31):
			var post_z := 80.0 + float(post_index) * 3.95
			_box(bridge, "ShipBridgeSafetyPost", Vector3(0.22, 1.35, 0.22), Vector3(side * 5.82, 0.92, post_z), IVORY)
			_box(bridge, "ShipBridgePostCap", Vector3(0.42, 0.12, 0.42), Vector3(side * 5.82, 1.66, post_z), GOLD)
		for lamp_z in [88.0, 112.0, 136.0, 160.0, 184.0]:
			_box(bridge, "ShipBridgeWarmGuideLight", Vector3(0.22, 0.18, 0.22), Vector3(side * 5.45, 0.42, lamp_z), GOLD)

	_add_static_box_collision(bridge, "ShipBridgeDeckCollision", Vector3(deck_width, 0.48, deck_length), Vector3(0.0, 0.0, deck_center_z))
	_box(bridge, "ShipBridgeArrivalPlatform", Vector3(18.0, 0.38, 14.0), Vector3(0.0, 0.08, 199.0), IVORY)
	_add_static_box_collision(bridge, "ShipBridgeArrivalPlatformCollision", Vector3(18.0, 0.48, 14.0), Vector3(0.0, 0.0, 199.0))
	_box(bridge, "ShipGangwayToVessel", Vector3(7.0, 0.28, 8.0), Vector3(0.0, 0.18, 210.0), SAND)
	_add_static_box_collision(bridge, "ShipGangwayCollision", Vector3(7.0, 0.42, 8.0), Vector3(0.0, 0.12, 210.0))
	for side in [-1.0, 1.0]:
		for post_z in [194.0, 199.0, 204.0]:
			_box(bridge, "ShipBridgePlatformPost", Vector3(0.28, 1.05, 0.28), Vector3(side * 8.2, 0.55, post_z), IVORY)
			_box(bridge, "ShipBridgePlatformGoldCap", Vector3(0.42, 0.12, 0.42), Vector3(side * 8.2, 1.10, post_z), GOLD)


func _build_royal_ship() -> void:
	# The ship is set apart from the race gates; its bow faces east.
	var ship := Node3D.new()
	ship.name = "RoyalCivilizationsShip"
	ship.position = Vector3(-45.0, 0.0, -657.0)
	ship.rotation.y = PI * 0.5
	add_child(ship)
	_box(ship, "RoyalShipHull", Vector3(4.8, 1.8, 17.0), Vector3(0, 1.0, 0), Color(0.16, 0.20, 0.23))
	_box(ship, "RoyalShipGoldTrim", Vector3(5.0, 0.22, 16.0), Vector3(0, 1.92, 0), GOLD)
	_box(ship, "RoyalShipMainDeck", Vector3(4.1, 0.28, 13.5), Vector3(0, 2.12, -0.4), IVORY)
	_box(ship, "RoyalShipCabin", Vector3(2.8, 1.7, 4.0), Vector3(0, 3.0, -3.0), SAND)
	_box(ship, "RoyalShipUpperDeck", Vector3(2.5, 0.22, 3.2), Vector3(0, 3.92, -3.0), GOLD)
	_box(ship, "RoyalShipBow", Vector3(3.0, 0.55, 2.6), Vector3(0, 1.4, 8.0), Color(0.24, 0.27, 0.28))
	var mast := MeshInstance3D.new()
	mast.name = "RoyalShipMast"
	var mast_mesh := CylinderMesh.new()
	mast_mesh.top_radius = 0.10
	mast_mesh.bottom_radius = 0.16
	mast_mesh.height = 6.5
	mast.mesh = mast_mesh
	mast.position = Vector3(0, 5.3, 1.0)
	mast.material_override = _mat(GOLD, 0.25)
	ship.add_child(mast)
	var flag_colors := [
		Color(0.20, 0.42, 0.72), Color(0.68, 0.20, 0.16),
		Color(0.78, 0.20, 0.22), Color(0.82, 0.72, 0.38),
		Color(0.20, 0.34, 0.68)
	]
	var civilizations := ["GREECE", "ROME", "JAPAN", "CHINA", "FRANCE"]
	for i in range(civilizations.size()):
		var flag := MeshInstance3D.new()
		flag.name = "CivilizationFlag_" + civilizations[i]
		var flag_mesh := BoxMesh.new()
		flag_mesh.size = Vector3(1.0, 0.55, 0.08)
		flag.mesh = flag_mesh
		flag.position = Vector3(0.62, 7.65, -5.0 + float(i) * 2.5)
		flag.material_override = _mat(flag_colors[i])
		ship.add_child(flag)

func _add_building_collision_shell(root: Node3D, footprint: Vector2, height: float, door_width: float) -> void:
	# Physical walls mirror the visible facade while leaving a real doorway opening.
	var body := StaticBody3D.new()
	body.name = "BuildingCollisionShell"
	body.add_to_group("city_world_geometry")
	root.add_child(body)

	var wall_height := maxf(height, 3.0)
	var wall_depth := 0.35
	var half_width := footprint.x * 0.5
	var half_depth := footprint.y * 0.5
	var opening_width := clampf(door_width, 1.5, maxf(1.5, footprint.x - 0.8))
	var side_width := maxf(0.25, (footprint.x - opening_width) * 0.5)

	_add_collision_box(body, "BackLeftWall", Vector3(side_width, wall_height, wall_depth), Vector3(-(opening_width + side_width) * 0.5, wall_height * 0.5, -half_depth))
	_add_collision_box(body, "BackRightWall", Vector3(side_width, wall_height, wall_depth), Vector3((opening_width + side_width) * 0.5, wall_height * 0.5, -half_depth))
	var back_lintel_height := maxf(0.2, wall_height - 2.8)
	_add_collision_box(body, "BackDoorLintel", Vector3(opening_width, back_lintel_height, wall_depth), Vector3(0.0, 2.8 + back_lintel_height * 0.5, -half_depth))
	_add_collision_box(body, "LeftWall", Vector3(wall_depth, wall_height, footprint.y), Vector3(-half_width, wall_height * 0.5, 0.0))
	_add_collision_box(body, "RightWall", Vector3(wall_depth, wall_height, footprint.y), Vector3(half_width, wall_height * 0.5, 0.0))
	_add_collision_box(body, "FrontLeftWall", Vector3(side_width, wall_height, wall_depth), Vector3(-(opening_width + side_width) * 0.5, wall_height * 0.5, half_depth))
	_add_collision_box(body, "FrontRightWall", Vector3(side_width, wall_height, wall_depth), Vector3((opening_width + side_width) * 0.5, wall_height * 0.5, half_depth))
	var lintel_height := maxf(0.2, wall_height - 2.8)
	_add_collision_box(body, "DoorLintel", Vector3(opening_width, lintel_height, wall_depth), Vector3(0.0, 2.8 + lintel_height * 0.5, half_depth))


func _add_collision_box(parent: Node3D, label: String, size: Vector3, at: Vector3) -> void:
	var collision := CollisionShape3D.new()
	collision.name = label
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.position = at
	parent.add_child(collision)

func _add_static_box_collision(parent: Node3D, label: String, size: Vector3, at: Vector3) -> void:
	var body := StaticBody3D.new()
	body.name = label
	body.position = at
	body.add_to_group("city_world_geometry")
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)

func _build_access_roads_and_parking() -> void:
	# A short connector links the royal square to the internal street grid.
	_box(self, "RoyalSquareSouthConnector", Vector3(8.0, 0.08, 12.0), Vector3(0, 0.01, -21.0), DARK)
	# Small parking courts sit beside the service edge, outside building footprints and the main carriageways.
	for side in [-1.0, 1.0]:
		# Keep each court in the narrow clear strip between the outer service buildings and perimeter road.
		# The 10 m width ends at the road edge and starts beyond the 81.5 m building footprint.
		var parking_z := -52.5 if side < 0.0 else 51.0
		var parking := _box(self, "ServiceParkingCourt", Vector3(10.0, 0.06, 18.0), Vector3(side * 180.0, 0.015, parking_z), Color(0.20, 0.22, 0.23))
		for slot in range(3):
			_box(parking, "ParkingBayLine", Vector3(0.12, 0.025, 4.8), Vector3(-3.6 + float(slot) * 3.6, 0.06, 0), IVORY)
	# Dedicated access spurs connect the perimeter roads to service destinations.
	# Fuel station: the west spur opens directly into the outdoor forecourt.
	# The station-side endpoint meets the forecourt edge; main.gd merges the outer end into R2.
	_path_segment(self, "FuelStationAccessSpur", Vector3(-156.00, 0.12, 57.00), Vector3(-190.00, 0.12, 57.00),  8.0, DARK)
	# Move the west parking court away from the fuel forecourt; preserve the east parking court.
	# Desert lodge and adventure district pedestrian access.
	_path_segment(self, "WestAdventureAccess_01", Vector3(-190.00, 0.12, 87.00), Vector3(-168.00, 0.12, 87.00),  8.0, SAND)
	_path_segment(self, "WestAdventureAccess_02", Vector3(-168.00, 0.12, 87.00), Vector3(-168.00, 0.12, 112.50),  8.0, SAND)
	_path_segment(self, "AdventureCenterEntranceWalk", Vector3(-168.00, 0.12, 93.75), Vector3(-150.00, 0.12, 93.90),  8.0, SAND)
	_path_segment(self, "DesertLodgeEntranceWalk", Vector3(-168.00, 0.12, 112.50), Vector3(-150.00, 0.12, 121.05),  8.0, SAND)
	# The former yacht-club building is now the Royal Beach Club; no marina terminal remains.
	_path_segment(self, "RoyalBeachClubEntranceWalk", Vector3(168.00, 0.12, 93.00), Vector3(150.00, 0.12, 93.90),  8.0, SAND)
	# Beach handball access stays on dry land east of the expanded open sea.
	_path_segment(self, "BeachHandballPromenadeConnector", Vector3(144.00, 0.12, 114.00), Vector3(144.00, 0.12, 159.00),  8.0, SAND)
	_path_segment(self, "BeachHandballApronEntry", Vector3(144.00, 0.12, 159.00), Vector3(180.00, 0.12, 168.00),  8.0, SAND)
	# Temple approach branches from the mountain trail without moving the temple or summit.
	_path_segment(self, "MountainTempleEntranceWalk", Vector3(166.00, 0.12, 102.00), Vector3(150.00, 0.12, 121.05),  8.0, SAND)
	# Short, collision-backed approaches connect visible entrances to the nearest public walk.
	var entrance_walks := [
		["RoyalPalaceEntranceWalk", Vector3(0.00, 0.12, -104.70), Vector3(0.00, 0.12, -87.75)],
		["RoyalBankEntranceWalk", Vector3(84.00, 0.12, -81.15), Vector3(84.00, 0.12, -75.00)],
		["SupermarketEntranceWalk", Vector3(-55.00, 0.12, -28.50), Vector3(-55.00, 0.12, -23.00)],
		["MarketEntranceWalk", Vector3(0.00, 0.12, 11.50), Vector3(0.00, 0.12, 17.00)],
		["EmploymentEntranceWalk", Vector3(55.00, 0.12, -28.50), Vector3(55.00, 0.12, -23.00)],
		["RestaurantEntranceWalk", Vector3(120.00, 0.12, -35.40), Vector3(120.00, 0.12, -30.00)],
		["CafeEntranceWalk", Vector3(-112.00, 0.12, 11.50), Vector3(-112.00, 0.12, 17.00)],
		["CommercialServicesEntranceWalk", Vector3(112.00, 0.12, 41.50), Vector3(112.00, 0.12, 47.00)],
		["ApartmentOneEntranceWalk", Vector3(-112.00, 0.12, 64.50), Vector3(-112.00, 0.12, 70.00)],
		["ApartmentTwoEntranceWalk", Vector3(-85.00, 0.12, 44.50), Vector3(-85.00, 0.12, 50.00)],
		["ApartmentThreeEntranceWalk", Vector3(0.00, 0.12, 97.50), Vector3(0.00, 0.12, 103.00)],
		["ApartmentFourEntranceWalk", Vector3(85.00, 0.12, 44.50), Vector3(85.00, 0.12, 50.00)],
		["CinemaEntranceWalk", Vector3(0.00, 0.12, -215.40), Vector3(0.00, 0.12, -207.00)],
		["TheaterEntranceWalk", Vector3(-70.00, 0.12, -169.65), Vector3(-70.00, 0.12, -162.00)],
		["StadiumEntranceWalk", Vector3(0.00, 0.12, -169.65), Vector3(0.00, 0.12, -162.00)],
		["SportsClubEntranceWalk", Vector3(70.00, 0.12, -169.65), Vector3(70.00, 0.12, -162.00)],
		["WaterCityEntranceWalk", Vector3(-70.00, 0.12, -214.65), Vector3(-70.00, 0.12, -207.00)],
		["DailyArcadeEntranceWalk", Vector3(70.00, 0.12, -214.65), Vector3(70.00, 0.12, -207.00)]
	]
	for walk in entrance_walks:
		_path_segment(self, str(walk[0]), walk[1], walk[2], 8.0, SAND)
	# Shared northern access spine connects both relocated building rows to the north perimeter road.
	_path_segment(self, "NorthDistrictAccess_RowSouth", Vector3(-104.00, 0.12, -157.50), Vector3(104.00, 0.12, -157.50),  8.0, SAND)
	_path_segment(self, "NorthDistrictAccess_RowNorth", Vector3(-104.00, 0.12, -202.50), Vector3(104.00, 0.12, -202.50),  8.0, SAND)
	_path_segment(self, "NorthDistrictAccess_Spine", Vector3(0.00, 0.12, -202.50), Vector3(0.00, 0.12, -147.00),  8.0, SAND)
	_path_segment(self, "PoliceServiceAccess", Vector3(-190.00, 0.12, -7.50), Vector3(-168.00, 0.12, -7.50),  8.0, SAND)
	_path_segment(self, "PoliceEntranceTurn", Vector3(-168.00, 0.12, -7.50), Vector3(-168.00, 0.12, 1.35),  8.0, SAND)
	_path_segment(self, "PoliceFrontWalk", Vector3(-168.00, 0.12, 1.35), Vector3(-150.00, 0.12, 1.35),  8.0, SAND)
	_path_segment(self, "CourthouseServiceAccess", Vector3(190.00, 0.12, -7.50), Vector3(168.00, 0.12, -7.50),  8.0, SAND)
	_path_segment(self, "CourthouseEntranceTurn", Vector3(168.00, 0.12, -7.50), Vector3(168.00, 0.12, 1.35),  8.0, SAND)
	_path_segment(self, "CourthouseFrontWalk", Vector3(168.00, 0.12, 1.35), Vector3(150.00, 0.12, 1.35),  8.0, SAND)
	_path_segment(self, "FireServiceAccess", Vector3(-190.00, 0.12, 22.50), Vector3(-168.00, 0.12, 22.50),  8.0, SAND)
	_path_segment(self, "FireEntranceTurn", Vector3(-168.00, 0.12, 22.50), Vector3(-168.00, 0.12, 31.35),  8.0, SAND)
	_path_segment(self, "FireFrontWalk", Vector3(-168.00, 0.12, 31.35), Vector3(-150.00, 0.12, 31.35),  8.0, SAND)
	_path_segment(self, "TrainServiceAccess", Vector3(190.00, 0.12, 22.50), Vector3(168.00, 0.12, 22.50),  8.0, SAND)
	_path_segment(self, "TrainEntranceTurn", Vector3(168.00, 0.12, 22.50), Vector3(168.00, 0.12, 31.35),  8.0, SAND)
	_path_segment(self, "TrainFrontWalk", Vector3(168.00, 0.12, 31.35), Vector3(150.00, 0.12, 31.35),  8.0, SAND)
	# Green buffers line the outer edges while keeping sidewalks, parking courts, and entrances clear.
	for side in [-1.0, 1.0]:
		for z in [-65.0, -35.0, -5.0, 55.0]:
			if side < 0.0 and z == -35.0:
				continue
			_tree(self, "OuterBoulevardPalm", Vector3(side * 174.0, 0, z), 0.85)


func _build_public_gardens() -> void:
	# Small landscaped pockets occupy the gaps between approved building footprints.
	for side in [-1.0, 1.0]:
		var garden := Node3D.new()
		garden.name = "PublicGarden_WestEast_%s" % str(side)
		garden.position = Vector3(side * 45.0, 0, 0)
		add_child(garden)
		var lawn := _box(garden, "GardenLawn", Vector3(13.0, 0.12, 12.0), Vector3(0, 0.06, 0), Color(0.20, 0.38, 0.22))
		lawn.material_override = _garden_lawn_material()
		_box(garden, "GardenPath", Vector3(2.0, 0.08, 11.0), Vector3(0, 0.14, 0), SAND)
		for z in [-4.0, 4.0]:
			_tree(garden, "GardenPalm", Vector3(-4.5, 0, z), 0.72)
			_tree(garden, "GardenPalm", Vector3(4.5, 0, z), 0.72)
		_add_stone_bench(garden, "GardenStoneBench", Vector3(0.0, 0.0, -4.0))
	# A modest fountain is a landmark inside the central pedestrian garden pocket.
	var fountain := Node3D.new()
	fountain.name = "CentralGardenFountain"
	fountain.position = Vector3(45, 0, 30)
	add_child(fountain)
	_box(fountain, "FountainBase", Vector3(5.0, 0.5, 5.0), Vector3(0, 0.25, 0), SAND)
	_box(fountain, "FountainBasin", Vector3(3.8, 0.45, 3.8), Vector3(0, 0.72, 0), TEAL)
	_box(fountain, "FountainColumn", Vector3(0.65, 1.8, 0.65), Vector3(0, 1.65, 0), IVORY)
	_box(fountain, "FountainCrown", Vector3(1.8, 0.25, 1.8), Vector3(0, 2.65, 0), GOLD)
	for x in [-2.0, 2.0]:
		_tree(fountain, "FountainGardenPalm", Vector3(x, 0, 3.8), 0.65)


func _build_pedestrian_green_pockets() -> void:
	# Three additional landscaped pockets fill the clear block gaps without moving
	# approved buildings, changing street alignments, or narrowing vehicle lanes.
	var pocket_centres: Array[Vector2] = [
		Vector2(-45.0, -30.0),
		Vector2(45.0, -30.0),
		Vector2(-45.0, 30.0)
	]
	for index in range(pocket_centres.size()):
		var centre := pocket_centres[index]
		var pocket := Node3D.new()
		pocket.name = "PedestrianGreenPocket_%02d" % (index + 1)
		pocket.position = Vector3(centre.x, 0.0, centre.y)
		add_child(pocket)
		var lawn := _box(pocket, "PocketLawn", Vector3(10.0, 0.12, 10.0), Vector3(0.0, 0.06, 0.0), Color(0.20, 0.38, 0.22))
		lawn.material_override = _garden_lawn_material()
		# A central stone walk remains clear between the seating and palm planters.
		_box(pocket, "PocketWalkway", Vector3(2.0, 0.08, 9.8), Vector3(0.0, 0.15, 0.0), SAND)
		_add_static_box_collision(pocket, "PocketWalkwayCollision", Vector3(2.0, 0.22, 9.8), Vector3(0.0, 0.10, 0.0))
		for x in [-4.0, 4.0]:
			for z in [-4.0, 4.0]:
				_tree(pocket, "PocketPalm", Vector3(x, 0.0, z), 0.62)
		for side in [-1.0, 1.0]:
			var bench_x: float = side * 2.9
			_add_stone_bench(pocket, "PocketStoneBench", Vector3(bench_x, 0.0, 0.0))
		# Join each pocket to the existing cross streets with collision-backed
		# pedestrian links; these links stay inside the open block gap.
		var upper_road_z := centre.y - 12.0
		var lower_road_z := centre.y + 12.0
		_path_segment(self, "PocketNorthWalk_%02d" % (index + 1), Vector3(centre.x, 0.12, upper_road_z), Vector3(centre.x, 0.12, centre.y - 5.0), 2.4, SAND)
		_path_segment(self, "PocketSouthWalk_%02d" % (index + 1), Vector3(centre.x, 0.12, centre.y + 5.0), Vector3(centre.x, 0.12, lower_road_z), 2.4, SAND)

func _path_segment(parent: Node3D, label: String, start: Vector3, finish: Vector3, width: float, color: Color) -> void:
	var delta := finish - start
	var segment_size := Vector3(width, 0.12, delta.length())
	var segment_position := (start + finish) * 0.5
	var segment := _box(parent, label, segment_size, segment_position, color)
	segment.add_to_group("city_access_road_segments")
	segment.set_meta("access_road_id", label)
	segment.set_meta("access_road_width_m", width)
	segment.set_meta("access_road_start", start)
	segment.set_meta("access_road_finish", finish)
	var segment_rotation := atan2(delta.x, delta.z)
	segment.rotation.y = segment_rotation
	# Local +X rotated by this yaw is the corridor's true side axis. Apply it
	# to the child positions too, so angled corridors keep their curbs aligned.
	var side_axis := Vector3(cos(segment_rotation), 0.0, -sin(segment_rotation))
	# Wide corridors keep a dark, textured vehicle lane in the centre and
	# two warm interlock pedestrian strips at the sides. All finishes stay
	# strictly inside the original corridor width.
	if width >= 6.0:
		if color == DARK:
			segment.material_override = _asphalt_material()
			_add_vehicle_road_markings(segment, label, delta.length())
		for side in [-1.0, 1.0]:
			var paving := MeshInstance3D.new()
			paving.name = label + ("_WestInterlockWalk" if side < 0.0 else "_EastInterlockWalk")
			var paving_mesh := BoxMesh.new()
			paving_mesh.size = Vector3(1.72, 0.025, maxf(0.1, delta.length() - 0.12))
			paving.mesh = paving_mesh
			paving.position = segment_position + side_axis * (side * (width * 0.5 - 1.0)) + Vector3(0.0, 0.1675, 0.0)
			paving.rotation.y = segment_rotation
			paving.material_override = _interlock_material()
			paving.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			paving.add_to_group("city_world_geometry")
			parent.add_child(paving)
			var sidewalk_line := MeshInstance3D.new()
			sidewalk_line.name = label + ("_SidewalkInnerLine_R" if side > 0.0 else "_SidewalkInnerLine_L")
			var line_mesh := BoxMesh.new()
			line_mesh.size = Vector3(0.10, 0.035, maxf(0.1, delta.length() - 0.24))
			sidewalk_line.mesh = line_mesh
			sidewalk_line.position = segment_position + side_axis * (side * 2.0) + Vector3(0.0, 0.22, 0.0)
			sidewalk_line.rotation.y = segment_rotation
			# Restrained champagne-gold seam visually separates pedestrian paving from the vehicle lane.
			sidewalk_line.material_override = _mat(Color(0.82, 0.68, 0.42), 0.38)
			sidewalk_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			sidewalk_line.add_to_group("city_world_geometry")
			parent.add_child(sidewalk_line)
	# Every access path is physically walkable, not only a visible strip.
	var body := StaticBody3D.new()
	body.name = label + "WalkCollision"
	body.position = segment_position
	body.rotation.y = segment_rotation
	body.add_to_group("city_world_geometry")
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 0.12, delta.length())
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)


func _add_vehicle_road_markings(segment: Node3D, label: String, road_length: float) -> void:
	# Familiar, restrained white traffic markings sit just above the asphalt.
	# The dashed centre line and solid lane-edge lines stay inside the vehicle lane,
	# clear of the gold sidewalk separators and the existing collision footprint.
	var line_material := _mat(Color(0.92, 0.91, 0.84))
	line_material.roughness = 0.88
	var dash_length := 2.8
	var dash_gap := 2.4
	var dash_count := int(floor((road_length - 1.0) / (dash_length + dash_gap)))
	for index in range(maxi(0, dash_count)):
		var dash := MeshInstance3D.new()
		dash.name = label + "_CentreDash_%02d" % index
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.14, 0.025, dash_length)
		dash.mesh = mesh
		dash.position = Vector3(0.0, 0.195, -road_length * 0.5 + 0.5 + dash_length * 0.5 + float(index) * (dash_length + dash_gap))
		dash.material_override = line_material
		dash.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		dash.add_to_group("city_world_geometry")
		segment.add_child(dash)
	for side in [-1.0, 1.0]:
		var edge_line := MeshInstance3D.new()
		edge_line.name = label + ("_LaneEdge_R" if side > 0.0 else "_LaneEdge_L")
		var edge_mesh := BoxMesh.new()
		edge_mesh.size = Vector3(0.10, 0.025, maxf(0.1, road_length - 0.2))
		edge_line.mesh = edge_mesh
		edge_line.position = Vector3(side * 1.72, 0.195, 0.0)
		edge_line.material_override = line_material
		edge_line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		edge_line.add_to_group("city_world_geometry")
		segment.add_child(edge_line)


func _clip_curb_interval(interval: Vector2, origin: Vector3, axis: Vector3, center: Vector3, basis: Vector3, half_extent: float) -> Vector2:
	var projection_origin := (origin - center).dot(basis)
	var projection_rate := axis.dot(basis)
	if absf(projection_rate) < 0.00001:
		return interval if absf(projection_origin) <= half_extent else Vector2(1.0, 0.0)
	var bound_a := (-half_extent - projection_origin) / projection_rate
	var bound_b := (half_extent - projection_origin) / projection_rate
	var clipped_start := maxf(interval.x, minf(bound_a, bound_b))
	var clipped_end := minf(interval.y, maxf(bound_a, bound_b))
	if clipped_start > clipped_end:
		return Vector2(1.0, 0.0)
	return Vector2(clipped_start, clipped_end)


func _finalize_access_road_curbs() -> void:
	# Build curb runs only after every road exists, so T-junctions and crossings
	# can open the full curb and collision together instead of sealing side roads.
	var roads: Array[Node3D] = []
	for node in get_tree().get_nodes_in_group("city_access_road_segments"):
		if node is Node3D and node.get_parent() == self and float(node.get_meta("access_road_width_m", 0.0)) >= 6.0:
			roads.append(node as Node3D)
	var curb_material := _mat(Color(0.68, 0.62, 0.52), 0.08)
	for road in roads:
		var start: Vector3 = road.get_meta("access_road_start")
		var finish: Vector3 = road.get_meta("access_road_finish")
		var delta := finish - start
		var road_length := delta.length()
		if road_length <= 0.2:
			continue
		var direction := delta / road_length
		var side_axis := Vector3(direction.z, 0.0, -direction.x)
		var width := float(road.get_meta("access_road_width_m"))
		var yaw := atan2(delta.x, delta.z)
		for side_value in [-1.0, 1.0]:
			var side := float(side_value)
			var curb_offset := side * (width * 0.5 - 0.09)
			var curb_origin := start + side_axis * curb_offset
			var cuts: Array[Vector2] = []
			for other in roads:
				if other == road:
					continue
				var other_start: Vector3 = other.get_meta("access_road_start")
				var other_finish: Vector3 = other.get_meta("access_road_finish")
				var other_delta := other_finish - other_start
				var other_length := other_delta.length()
				if other_length <= 0.2:
					continue
				var other_direction := other_delta / other_length
				var other_side := Vector3(other_direction.z, 0.0, -other_direction.x)
				var other_center := (other_start + other_finish) * 0.5
				var interval := Vector2(0.06, road_length - 0.06)
				interval = _clip_curb_interval(interval, curb_origin, direction, other_center, other_direction, other_length * 0.5)
				if interval.x <= interval.y:
					interval = _clip_curb_interval(interval, curb_origin, direction, other_center, other_side, float(other.get_meta("access_road_width_m")) * 0.5)
				if interval.x <= interval.y:
					# A small stone-free margin keeps the opening visibly clear at both ends.
					interval.x = maxf(0.06, interval.x - 0.12)
					interval.y = minf(road_length - 0.06, interval.y + 0.12)
					if interval.x < interval.y:
						cuts.append(interval)
			var cursor := 0.06
			var piece_index := 0
			while not cuts.is_empty():
				var earliest_index := 0
				for cut_index in range(1, cuts.size()):
					if cuts[cut_index].x < cuts[earliest_index].x:
						earliest_index = cut_index
				var cut := cuts[earliest_index]
				cuts.remove_at(earliest_index)
				if cut.y <= cursor:
					continue
				if cut.x > cursor + 0.02:
					_add_access_road_curb_piece(road, side, piece_index, cursor, cut.x, start, direction, side_axis, curb_offset, yaw, curb_material)
					piece_index += 1
				cursor = maxf(cursor, cut.y)
			if cursor < road_length - 0.06:
				_add_access_road_curb_piece(road, side, piece_index, cursor, road_length - 0.06, start, direction, side_axis, curb_offset, yaw, curb_material)


func _add_access_road_curb_piece(road: Node3D, side: float, piece_index: int, from_distance: float, to_distance: float, start: Vector3, direction: Vector3, side_axis: Vector3, curb_offset: float, yaw: float, material: Material) -> void:
	var piece_length := to_distance - from_distance
	if piece_length <= 0.02:
		return
	var side_name := "R" if side > 0.0 else "L"
	var piece_name := str(road.get_meta("access_road_id")) + "_Curb_" + side_name + "_" + str(piece_index)
	var piece := MeshInstance3D.new()
	piece.name = piece_name
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.18, 0.18, piece_length)
	piece.mesh = mesh
	piece.position = start + direction * ((from_distance + to_distance) * 0.5) + side_axis * curb_offset + Vector3(0.0, 0.16, 0.0)
	piece.rotation.y = yaw
	piece.material_override = material
	piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	piece.add_to_group("city_world_geometry")
	add_child(piece)
	var body := StaticBody3D.new()
	body.name = piece_name + "Collision"
	body.position = piece.position
	body.rotation.y = yaw
	body.add_to_group("city_world_geometry")
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

func _build_mountain_route() -> void:
	# The mountain zone is placed at the far eastern edge, beyond the service-building row.
	var mountain := Node3D.new()
	mountain.name = "KingsMountainRoute"
	mountain.position = Vector3(130, 0, 390)
	add_child(mountain)
	var lower := MeshInstance3D.new()
	lower.name = "MountainLowerSlope"
	var lower_mesh := CylinderMesh.new()
	lower_mesh.top_radius = 1.8
	lower_mesh.bottom_radius = 10.5
	lower_mesh.height = 15.0
	lower_mesh.radial_segments = 7
	lower_mesh.rings = 3
	lower.mesh = lower_mesh
	lower.position = Vector3(0, 7.5, 0)
	lower.material_override = _mat(Color(0.48, 0.39, 0.28))
	mountain.add_child(lower)
	var upper := MeshInstance3D.new()
	upper.name = "MountainUpperPeak"
	var upper_mesh := CylinderMesh.new()
	upper_mesh.top_radius = 0.0
	upper_mesh.bottom_radius = 6.0
	upper_mesh.height = 12.0
	upper_mesh.radial_segments = 7
	upper_mesh.rings = 2
	upper.mesh = upper_mesh
	upper.position = Vector3(0, 17.0, 0)
	upper.material_override = _mat(Color(0.61, 0.49, 0.34))
	mountain.add_child(upper)
	# Switchback walking route, with two rest stops and two observation decks.
	_path_segment(mountain, "MountainTrailEntrance", Vector3(-3.0, 0.18, 28.0), Vector3(-15.0, 0.18, 28.0), 3.2, SAND)
	var p0 := Vector3(-15.0, 0.18, 28.0)
	var p1 := Vector3(-9.0, 0.18, 20.0)
	var p2 := Vector3(-14.0, 0.18, 12.0)
	var p3 := Vector3(-7.0, 0.18, 5.0)
	var p4 := Vector3(-2.0, 0.18, -3.0)
	_path_segment(mountain, "MountainTrail_01", p0, p1, 3.2, SAND)
	_path_segment(mountain, "MountainTrail_02", p1, p2, 3.2, SAND)
	_path_segment(mountain, "MountainTrail_03", p2, p3, 3.2, SAND)
	_path_segment(mountain, "MountainTrail_04", p3, p4, 3.2, SAND)
	for i in range(4):
		var point: Vector3 = [p0, p1, p2, p3][i]
		var rail := _box(mountain, "TrailEdgeRail", Vector3(0.18, 0.75, 4.0), point + Vector3(-1.8, 0.55, 0), GOLD)
		rail.rotation.y = 0.55
	# Rest stop one.
	for stop_index in range(2):
		var stop := Node3D.new()
		stop.name = "MountainRestStop_%d" % (stop_index + 1)
		stop.position = Vector3(-12.0 + float(stop_index) * 7.0, 0.2, 18.0 - float(stop_index) * 13.0)
		mountain.add_child(stop)
		_box(stop, "RestStopFloor", Vector3(7.0, 0.2, 5.0), Vector3(0, 0.1, 0), IVORY)
		for x in [-3.0, 3.0]:
			for z in [-2.0, 2.0]:
				_box(stop, "RestStopColumn", Vector3(0.28, 2.6, 0.28), Vector3(x, 1.4, z), GOLD)
		_box(stop, "RestStopCanopy", Vector3(7.5, 0.35, 5.5), Vector3(0, 2.85, 0), SAND)
		_box(stop, "RestStopBench", Vector3(2.6, 0.25, 0.65), Vector3(0, 0.75, -1.2), DARK)
	# Observation platforms and the summit landmark.
	for i in range(2):
		var deck := Node3D.new()
		deck.name = "MountainViewPlatform_%d" % (i + 1)
		deck.position = Vector3(-2.0 + float(i) * 1.5, 7.0 + float(i) * 4.0, 4.0 - float(i) * 3.0)
		mountain.add_child(deck)
		_box(deck, "ViewDeck", Vector3(8.0, 0.35, 6.0), Vector3(0, 0, 0), SAND)
		for x in [-3.7, 3.7]:
			_box(deck, "ViewRail", Vector3(0.18, 1.0, 6.0), Vector3(x, 0.65, 0), GOLD)
		_box(deck, "ViewRailFront", Vector3(8.0, 1.0, 0.18), Vector3(0, 0.65, 2.8), GOLD)
	var summit := Node3D.new()
	summit.name = "KingsSummit"
	summit.position = Vector3(0, 21.0, -1.0)
	mountain.add_child(summit)

	# A generous 30 x 30 m royal panorama terrace, organized around the
	# existing obelisk and crown. The original trail, rest stops and view decks
	# remain in place; a new collision-backed switchback ramp reaches the plaza.
	_box(summit, "SummitPlatform", Vector3(30.0, 0.5, 30.0), Vector3(0.0, 0.0, 0.0), IVORY)
	var plaza_collision := StaticBody3D.new()
	plaza_collision.name = "SummitPlazaWalkableCollision"
	plaza_collision.position = Vector3(0.0, -0.02, 0.0)
	plaza_collision.add_to_group("city_world_geometry")
	var plaza_shape := CollisionShape3D.new()
	var plaza_box := BoxShape3D.new()
	plaza_box.size = Vector3(30.0, 0.5, 30.0)
	plaza_shape.shape = plaza_box
	plaza_collision.add_child(plaza_shape)
	summit.add_child(plaza_collision)

	# Low perimeter balustrades leave a broad entrance opening toward the ramp.
	for side in [-1.0, 1.0]:
		for offset in [-10.5, -5.5, 5.5, 10.5]:
			_box(summit, "SummitBalustradePost", Vector3(0.32, 1.15, 0.32), Vector3(side * 14.35, 0.82, offset), GOLD)
			_box(summit, "SummitBalustradePost", Vector3(0.32, 1.15, 0.32), Vector3(offset, 0.82, side * 14.35), GOLD)
		# Keep a wide vehicle-road opening on both side edges of the plaza.
		for rail_side in [-1.0, 1.0]:
			_box(summit, "SummitBalustradeSide", Vector3(0.22, 0.18, 10.0), Vector3(side * 14.35, 1.22, rail_side * 10.0), GOLD)
		_box(summit, "SummitBalustradeBack", Vector3(30.0, 0.18, 0.22), Vector3(0.0, 1.22, side * 14.35), GOLD)
	# Four restrained stone seating bays sit inside the corners, keeping the
	# central panorama and circulation route open.
	for side in [-1.0, 1.0]:
		for depth in [-1.0, 1.0]:
			var seat_at := Vector3(side * 10.5, 0.0, depth * 10.5)
			_box(summit, "SummitBenchSeat", Vector3(3.2, 0.24, 0.72), seat_at + Vector3(0.0, 0.62, 0.0), SAND)
			_box(summit, "SummitBenchBack", Vector3(3.2, 0.82, 0.18), seat_at + Vector3(0.0, 1.08, -0.28), GOLD)
	# Four low-glare royal lanterns mark the corners without obstructing views.
	for side in [-1.0, 1.0]:
		for depth in [-1.0, 1.0]:
			var lantern := Node3D.new()
			lantern.name = "SummitLantern"
			lantern.position = Vector3(side * 12.2, 0.0, depth * 12.2)
			summit.add_child(lantern)
			_box(lantern, "LanternBase", Vector3(0.55, 0.35, 0.55), Vector3(0.0, 0.18, 0.0), GOLD)
			_box(lantern, "LanternBody", Vector3(0.32, 0.72, 0.32), Vector3(0.0, 0.72, 0.0), IVORY)
			_box(lantern, "LanternCap", Vector3(0.62, 0.16, 0.62), Vector3(0.0, 1.18, 0.0), GOLD)

	# New four-flight switchback ramp joins the existing trail end to the plaza.
	# Each flight has a walkable sloped mesh and a matching StaticBody collider.
	var ramp_points: Array[Vector3] = [
		Vector3(-2.0, 0.18, -3.0),
		Vector3(-11.0, 5.4, -3.0),
		Vector3(-11.0, 10.6, -12.0),
		Vector3(10.0, 15.8, -12.0),
		Vector3(10.0, 21.0, -3.0)
	]
	for ramp_index in range(ramp_points.size() - 1):
		var ramp_start: Vector3 = ramp_points[ramp_index]
		var ramp_end: Vector3 = ramp_points[ramp_index + 1]
		var ramp_delta := ramp_end - ramp_start
		var ramp_length := ramp_delta.length()
		var ramp_midpoint := (ramp_start + ramp_end) * 0.5
		var ramp := _box(mountain, "SummitAccessRamp_%02d" % (ramp_index + 1), Vector3(3.8, 0.28, ramp_length), ramp_midpoint, SAND)
		ramp.look_at_from_position(mountain.to_global(ramp_midpoint), mountain.to_global(ramp_end), Vector3.UP)
		var ramp_body := StaticBody3D.new()
		ramp_body.name = "SummitAccessRampCollision_%02d" % (ramp_index + 1)
		ramp_body.position = ramp_midpoint
		ramp_body.look_at_from_position(mountain.to_global(ramp_midpoint), mountain.to_global(ramp_end), Vector3.UP)
		ramp_body.add_to_group("city_world_geometry")
		var ramp_collision := CollisionShape3D.new()
		var ramp_shape := BoxShape3D.new()
		ramp_shape.size = Vector3(3.8, 0.32, ramp_length)
		ramp_collision.shape = ramp_shape
		ramp_body.add_child(ramp_collision)
		mountain.add_child(ramp_body)
		# Narrow gold edge markers make each ramp flight legible at a glance.
		var ramp_side := Vector3(-ramp_delta.z, 0.0, ramp_delta.x).normalized()
		for edge in [-1.0, 1.0]:
			var edge_marker := _box(mountain, "SummitRampEdge", Vector3(0.12, 0.22, ramp_length), ramp_midpoint + ramp_side * edge * 1.92 + Vector3(0.0, 0.18, 0.0), GOLD)
			edge_marker.rotation = ramp.rotation

	# Separate low-gradient access for cars and electric scooters. The original
	# narrow walking trail and the four-flight pedestrian summit ramp stay intact.
	_build_mountain_vehicle_access(mountain)

	_box(summit, "SummitObelisk", Vector3(1.2, 4.5, 1.2), Vector3(0, 2.4, 0), GOLD)
	_box(summit, "SummitCrown", Vector3(2.4, 0.35, 2.4), Vector3(0, 4.8, 0), GOLD)


# نسخ إضافية من حيوانات المخيم موزعة على جوانب الجبل بعيداً عن مسار الصعود.
var mountain_wildlife_nodes: Array[Node3D] = []
var mountain_wildlife_base_positions: Array[Vector3] = []
var mountain_wildlife_clock := 0.0

func _process(delta: float) -> void:
	mountain_wildlife_clock += delta
	for i in range(mountain_wildlife_nodes.size()):
		var animal := mountain_wildlife_nodes[i]
		if is_instance_valid(animal):
			var phase := float(i) * 0.91
			animal.rotation.y = sin(mountain_wildlife_clock * 0.34 + phase) * 0.055
			if animal.name == "MountainFalcon":
				animal.position.y = mountain_wildlife_base_positions[i].y + sin(mountain_wildlife_clock * 1.8 + phase) * 0.045


func _build_mountain_vehicle_access(mountain: Node3D) -> void:
	var road := Node3D.new()
	road.name = "MountainVehicleAccessRoad"
	mountain.add_child(road)

	# Join the eastern perimeter road at the existing mountain approach.
	_add_sloped_vehicle_road_segment(road, "MountainVehicleRoadEntry",
		Vector3(-3.0, 0.18, 28.0), Vector3(14.0, 0.18, 34.0), 6.5, false)

	# Eight broad switchback legs climb around the outside of the mountain.
	# Each 2.62 m rise is spread over roughly 41 m of travel (about 6.5% grade).
	var route_points: Array[Vector3] = [
		Vector3(14.0, 0.18, 34.0),
		Vector3(54.0, 2.8, 26.0),
		Vector3(14.0, 5.4, 18.0),
		Vector3(54.0, 8.0, 10.0),
		Vector3(14.0, 10.6, 2.0),
		Vector3(54.0, 13.2, -6.0),
		Vector3(14.0, 15.8, -14.0),
		Vector3(54.0, 18.4, -22.0),
		Vector3(14.0, 21.0, -30.0),
		Vector3(14.0, 21.0, -1.0)
	]
	for i in range(route_points.size() - 1):
		_add_sloped_vehicle_road_segment(road, "MountainVehicleRoad_%02d" % (i + 1),
			route_points[i], route_points[i + 1], 6.5, true)

	# Wide, collision-backed turning aprons keep the alternating bends usable.
	for i in range(1, route_points.size() - 1):
		var point: Vector3 = route_points[i]
		var landing_center := Vector3(maxf(point.x, 17.5), point.y, point.z)
		_box(road, "MountainVehicleTurnout_%02d" % i,
			Vector3(12.0, 0.22, 12.0), landing_center, SAND)
		var landing_body := StaticBody3D.new()
		landing_body.name = "MountainVehicleTurnoutCollision_%02d" % i
		landing_body.position = landing_center
		landing_body.add_to_group("city_world_geometry")
		var landing_shape := CollisionShape3D.new()
		var landing_box := BoxShape3D.new()
		landing_box.size = Vector3(12.0, 0.3, 12.0)
		landing_shape.shape = landing_box
		landing_body.add_child(landing_shape)
		road.add_child(landing_body)

	# A small upper pull-off lets drivers stop before walking onto the summit plaza.
	var pull_off := _box(road, "MountainSummitVehiclePullOff",
		Vector3(12.0, 0.22, 10.0), Vector3(14.0, 21.0, -1.0), IVORY)
	var pull_off_body := StaticBody3D.new()
	pull_off_body.name = "MountainSummitVehiclePullOffCollision"
	pull_off_body.position = Vector3(14.0, 21.0, -1.0)
	pull_off_body.add_to_group("city_world_geometry")
	var pull_off_shape := CollisionShape3D.new()
	var pull_off_box := BoxShape3D.new()
	pull_off_box.size = Vector3(12.0, 0.3, 10.0)
	pull_off_shape.shape = pull_off_box
	pull_off_body.add_child(pull_off_shape)
	road.add_child(pull_off_body)


func _add_sloped_vehicle_road_segment(parent: Node3D, label: String,
		start: Vector3, finish: Vector3, width: float, add_guardrails: bool) -> void:
	var delta := finish - start
	var length := delta.length()
	var midpoint := (start + finish) * 0.5
	var segment := _box(parent, label, Vector3(width, 0.28, length), midpoint, SAND)
	segment.look_at_from_position(parent.to_global(midpoint), parent.to_global(start), Vector3.UP)

	var body := StaticBody3D.new()
	body.name = label + "Collision"
	body.position = midpoint
	body.look_at_from_position(parent.to_global(midpoint), parent.to_global(start), Vector3.UP)
	body.add_to_group("city_world_geometry")
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(width, 0.36, length + 0.25)
	collision.shape = shape
	body.add_child(collision)
	parent.add_child(body)

	if add_guardrails:
		var rails := Node3D.new()
		rails.name = label + "Guardrails"
		rails.position = midpoint
		rails.look_at_from_position(parent.to_global(midpoint), parent.to_global(start), Vector3.UP)
		parent.add_child(rails)
		for side in [-1.0, 1.0]:
			var rail_at := Vector3(side * (width * 0.5 - 0.18), 0.55, 0.0)
			_box(rails, "VehicleRoadGuardrail", Vector3(0.18, 0.9, length), rail_at, GOLD)
			var rail_body := StaticBody3D.new()
			rail_body.name = "VehicleRoadGuardrailCollision"
			rail_body.position = rail_at
			rail_body.add_to_group("city_world_geometry")
			var rail_collision := CollisionShape3D.new()
			var rail_shape := BoxShape3D.new()
			rail_shape.size = Vector3(0.28, 1.0, length)
			rail_collision.shape = rail_shape
			rail_body.add_child(rail_collision)
			rails.add_child(rail_body)


func _build_mountain_animals() -> void:
	var mountain := get_node_or_null("KingsMountainRoute") as Node3D
	if mountain == null:
		return
	var wildlife := [
		{"id":"MountainArabianCamel","label":"جمل عربي","kind":"camel","at":Vector3(8.2,0.25,22.0),"color":Color(0.62,0.43,0.25)},
		{"id":"MountainArabianHorse","label":"حصان عربي","kind":"horse","at":Vector3(15.0,0.2,15.0),"color":Color(0.28,0.16,0.11)},
		{"id":"MountainArabianOryx","label":"مها عربي","kind":"oryx","at":Vector3(-7.0,2.7,5.0),"color":Color(0.88,0.82,0.68)},
		{"id":"MountainGazelle","label":"غزال","kind":"gazelle","at":Vector3(7.8,2.5,4.5),"color":Color(0.70,0.48,0.29)},
		{"id":"MountainFennecFox","label":"ثعلب صحراوي","kind":"fox","at":Vector3(4.5,2.8,-7.2),"color":Color(0.86,0.62,0.34)},
		{"id":"MountainSheep","label":"أغنام","kind":"sheep","at":Vector3(-8.2,2.3,-2.0),"color":Color(0.82,0.78,0.67)},
		{"id":"MountainGoat","label":"ماعز","kind":"goat","at":Vector3(6.5,3.0,7.5),"color":Color(0.48,0.34,0.22)},
		{"id":"MountainFalcon","label":"صقر","kind":"falcon","at":Vector3(2.5,13.5,-1.5),"color":Color(0.48,0.34,0.22)}
	]
	for spec in wildlife:
		var animal := Node3D.new()
		animal.name = str(spec["id"])
		animal.position = spec["at"]
		animal.add_to_group("mountain_wildlife")
		mountain.add_child(animal)
		_build_mountain_animal_mesh(animal, str(spec["kind"]), spec["color"])
		var label := Label3D.new()
		label.name = "WildlifeName"
		label.text = str(spec["label"])
		label.position = Vector3(0, 2.5, 0)
		label.font_size = 25
		label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		animal.add_child(label)
		mountain_wildlife_nodes.append(animal)
		mountain_wildlife_base_positions.append(animal.position)

func _build_mountain_animal_mesh(animal: Node3D, kind: String, coat: Color) -> void:
	var body := MeshInstance3D.new()
	body.name = "WildlifeBody"
	var body_mesh := SphereMesh.new()
	body_mesh.radius = 0.48 if kind != "camel" else 0.62
	body_mesh.height = body_mesh.radius * 2.0
	body_mesh.radial_segments = 7
	body_mesh.rings = 4
	body.mesh = body_mesh
	body.scale = Vector3(1.25, 0.9, 1.55)
	body.position = Vector3(0, 0.95, 0)
	body.material_override = _mat(coat)
	animal.add_child(body)

	var head := MeshInstance3D.new()
	head.name = "WildlifeHead"
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.25
	head_mesh.height = 0.5
	head_mesh.radial_segments = 7
	head_mesh.rings = 4
	head.mesh = head_mesh
	head.position = Vector3(0, 1.48, -0.58)
	head.material_override = _mat(coat.lightened(0.08))
	animal.add_child(head)

	if kind == "falcon":
		body.position.y = 1.0
		head.position = Vector3(0, 1.42, -0.35)
		for side in [-1.0, 1.0]:
			var wing := MeshInstance3D.new()
			wing.name = "FalconWing"
			var wing_mesh := BoxMesh.new()
			wing_mesh.size = Vector3(0.16, 0.12, 1.2)
			wing.mesh = wing_mesh
			wing.position = Vector3(side * 0.48, 1.05, 0.0)
			wing.rotation.z = side * -0.12
			wing.material_override = _mat(coat.darkened(0.12))
			animal.add_child(wing)
		return

	if kind == "camel":
		var hump := MeshInstance3D.new()
		hump.name = "CamelHump"
		var hump_mesh := SphereMesh.new()
		hump_mesh.radius = 0.38
		hump_mesh.height = 0.76
		hump.mesh = hump_mesh
		hump.position = Vector3(0, 1.55, 0.05)
		hump.material_override = _mat(coat.darkened(0.06))
		animal.add_child(hump)

	for side in [-1.0, 1.0]:
		for front_back in [-1.0, 1.0]:
			var leg := MeshInstance3D.new()
			leg.name = "WildlifeLeg"
			var leg_mesh := CylinderMesh.new()
			leg_mesh.top_radius = 0.07
			leg_mesh.bottom_radius = 0.10
			leg_mesh.height = 0.78
			leg_mesh.radial_segments = 6
			leg.mesh = leg_mesh
			leg.position = Vector3(side * 0.25, 0.42, front_back * 0.34)
			leg.material_override = _mat(coat.darkened(0.16))
			animal.add_child(leg)

	if kind == "oryx" or kind == "gazelle" or kind == "goat":
		for side in [-1.0, 1.0]:
			var horn := MeshInstance3D.new()
			horn.name = "WildlifeHorn"
			var horn_mesh := CylinderMesh.new()
			horn_mesh.top_radius = 0.015
			horn_mesh.bottom_radius = 0.075
			horn_mesh.height = 0.62 if kind != "oryx" else 0.9
			horn_mesh.radial_segments = 5
			horn.mesh = horn_mesh
			horn.position = Vector3(side * 0.16, 1.95, -0.58)
			horn.rotation.z = side * -0.16
			horn.material_override = _mat(Color(0.22, 0.17, 0.12))
			animal.add_child(horn)

	if kind == "fox":
		var tail := MeshInstance3D.new()
		tail.name = "FennecTail"
		var tail_mesh := SphereMesh.new()
		tail_mesh.radius = 0.22
		tail_mesh.height = 0.44
		tail.mesh = tail_mesh
		tail.position = Vector3(0, 0.95, 0.72)
		tail.scale = Vector3(0.85, 0.85, 1.8)
		tail.material_override = _mat(Color(0.94, 0.84, 0.68))
		animal.add_child(tail)

	if kind == "sheep":
		for i in range(4):
			var wool := MeshInstance3D.new()
			wool.name = "SheepWool"
			var wool_mesh := SphereMesh.new()
			wool_mesh.radius = 0.24
			wool_mesh.height = 0.48
			wool.mesh = wool_mesh
			wool.position = Vector3(float(i - 2) * 0.2, 1.2, 0.12)
			wool.material_override = _mat(coat.lightened(0.08))
			animal.add_child(wool)

func _build_city_lighting_and_wayfinding() -> void:
	# Low-cost decorative lamp posts mark the main pedestrian routes and plaza edges.
	var lamp_points := [
		Vector3(-48.00, 0, -63.00), Vector3(48.00, 0, -63.00),
		Vector3(-90.00, 0, -27.00), Vector3(90.00, 0, -27.00),
		Vector3(-90.00, 0, 27.00), Vector3(90.00, 0, 27.00),
		Vector3(-90.00, 0, 72.00), Vector3(90.00, 0, 72.00),
		Vector3(-160.00, 0, 51.00), Vector3(160.00, 0, 51.00)
	]
	var lamp_glow_material := _mat(Color(1.0, 0.72, 0.42), 0.18)
	lamp_glow_material.emission_enabled = true
	lamp_glow_material.emission = Color(1.0, 0.42, 0.12)
	lamp_glow_material.emission_energy_multiplier = 0.48
	var sign_gold_material := _mat(Color(0.88, 0.62, 0.25), 0.58)
	sign_gold_material.emission_enabled = true
	sign_gold_material.emission = Color(0.62, 0.30, 0.08)
	sign_gold_material.emission_energy_multiplier = 0.32
	for i in range(lamp_points.size()):
		var lamp := Node3D.new()
		lamp.name = "CityLamp_%02d" % i
		lamp.position = lamp_points[i]
		add_child(lamp)
		_box(lamp, "LampPost", Vector3(0.22, 4.2, 0.22), Vector3(0, 2.1, 0), GOLD)
		_box(lamp, "LampArm", Vector3(1.1, 0.16, 0.16), Vector3(0.48, 4.0, 0), GOLD)
		var lamp_head := _box(lamp, "LampHead", Vector3(0.7, 0.32, 0.55), Vector3(0.95, 3.85, 0), IVORY)
		lamp_head.material_override = lamp_glow_material
		_add_city_night_light(lamp, "CityLampNightLight", Vector3(0.95, 3.7, 0.0), 8.5)
	# Direction markers use clear English labels without adding standalone buildings.
	var sign_specs := [
		["Sign_RoyalSquare", Vector3(16.00, 0, -36.00), "ROYAL SQUARE"],
		["Sign_CommercialDistrict", Vector3(88.00, 0, -12.00), "COMMERCIAL DISTRICT"],
		["Sign_EntertainmentDistrict", Vector3(-88.00, 0, 72.00), "ENTERTAINMENT DISTRICT"],
		["Sign_Harbor", Vector3(40.00, 0, 105.00), "ROYAL HARBOR"],
		["Sign_KingsMountain", Vector3(176.00, 0, 93.00), "KINGS SUMMIT ROAD"]
	]
	for spec in sign_specs:
		var sign := Node3D.new()
		sign.name = str(spec[0])
		sign.position = spec[1]
		add_child(sign)
		_box(sign, "SignBoard", Vector3(7.4, 1.0, 0.18), Vector3(0, 2.8, 0), DARK)
		var sign_trim := _box(sign, "SignTopTrim", Vector3(7.6, 0.12, 0.22), Vector3(0, 3.35, 0), GOLD)
		sign_trim.material_override = sign_gold_material
		var label := Label3D.new()
		label.name = "DistrictLabel"
		label.text = str(spec[2])
		label.position = Vector3(0, 2.8, -0.13)
		label.font_size = 28
		label.pixel_size = 0.010
		label.modulate = Color(1.0, 0.93, 0.72)
		label.outline_size = 8
		label.outline_modulate = Color(0.025, 0.018, 0.012, 0.98)
		sign.add_child(label)


func _add_city_night_light(parent: Node3D, label: String, at: Vector3, radius: float) -> void:
	# Warm point lights stay disabled by day and never cast real-time shadows on Android.
	var light := OmniLight3D.new()
	light.name = label
	light.position = at
	light.light_color = Color(1.0, 0.66, 0.34)
	light.light_energy = 0.0
	light.omni_range = radius
	light.shadow_enabled = false
	light.add_to_group("city_night_lights")
	parent.add_child(light)



func _build_npc_population() -> void:
	var population_script := load("res://scripts/city_npc_population.gd") as Script
	if population_script == null:
		push_warning("تعذر تحميل نظام توزيع الشخصيات الافتراضية.")
		return
	var population := Node3D.new()
	population.name = "CityNPCPopulation"
	population.set_script(population_script)
	add_child(population)


func _build_royal_square_mosaic_mural() -> void:
	# Temporary first-pass in-world mosaic mural on the palace facade facing the royal square.
	# It is built from the same scene geometry (one colored MultiMesh), not a separate concept image.
	var palace := get_node_or_null("Approved_royal_palace") as Node3D
	if palace == null:
		push_warning("تعذر العثور على واجهة القصر لوضع جدارية الفسيفساء.")
		return

	var mural := Node3D.new()
	mural.name = "RoyalSquareHistoricalMosaicPreview"
	mural.position = Vector3(-4.80, 5.65, 8.03)
	# Keep the full panel between the palace column and doorway so no facade element hides it.
	mural.scale = Vector3(0.86, 0.86, 1.0)
	mural.add_to_group("royal_square_mosaic_preview")
	palace.add_child(mural)

	var tile_mesh := BoxMesh.new()
	tile_mesh.size = Vector3(0.086, 0.086, 0.045)
	var tile_material := StandardMaterial3D.new()
	tile_material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	tile_material.vertex_color_use_as_albedo = true
	tile_material.roughness = 0.82
	tile_material.metallic = 0.08
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = tile_mesh

	var columns := 60
	var rows := 34
	var transforms: Array[Transform3D] = []
	var colors: Array[Color] = []
	var blue := Color(0.035, 0.23, 0.34)
	var turquoise := Color(0.08, 0.48, 0.49)
	var gold := Color(0.88, 0.62, 0.22)
	var dark_gold := Color(0.47, 0.29, 0.10)
	var sandstone := Color(0.78, 0.62, 0.40)
	var skin := Color(0.86, 0.66, 0.45)
	var dark := Color(0.12, 0.10, 0.08)
	var red := Color(0.58, 0.16, 0.12)
	var ivory := Color(0.91, 0.82, 0.64)

	for row in range(rows):
		for column in range(columns):
			var u := float(column) / float(columns - 1)
			var v := float(row) / float(rows - 1)
			var color := blue if (column + row) % 3 != 0 else turquoise
			var border := column == 0 or column == columns - 1 or row == 0 or row == rows - 1
			if border:
				color = gold if (column + row) % 2 == 0 else dark_gold
			else:
				# A stylized pharaonic profile in the left half of the mosaic.
				var face_dx := (u - 0.34) / 0.19
				var face_dy := (v - 0.48) / 0.34
				if face_dx * face_dx + face_dy * face_dy < 1.0:
					color = skin
				if u > 0.24 and u < 0.47 and v > 0.18 and v < 0.31:
					color = gold if column % 3 == 0 else dark_gold
				if absf(u - 0.41) < 0.025 and absf(v - 0.47) < 0.025:
					color = dark
				if absf(u - 0.49) < 0.018 and v > 0.35 and v < 0.72:
					color = gold
				# Gold-and-red royal headdress stripes.
				if u > 0.18 and u < 0.52 and v > 0.16 and v < 0.28 and row % 2 == 0:
					color = red if column % 3 == 0 else gold
				# A horse and chariot procession occupies the lower-right area.
				var horse_body := u > 0.59 and u < 0.84 and v > 0.57 and v < 0.75
				var horse_neck := u > 0.77 and u < 0.86 and v > 0.42 and v < 0.64
				var horse_head := u > 0.82 and u < 0.91 and v > 0.38 and v < 0.49
				if horse_body or horse_neck or horse_head:
					color = sandstone
				if u > 0.62 and u < 0.68 and v > 0.72 and v < 0.91:
					color = dark_gold
				if u > 0.77 and u < 0.82 and v > 0.72 and v < 0.91:
					color = dark_gold
				# Chariot wheel and long reins.
				var wheel_dx := (u - 0.91) / 0.065
				var wheel_dy := (v - 0.75) / 0.12
				if wheel_dx * wheel_dx + wheel_dy * wheel_dy < 1.0:
					color = gold if absf(wheel_dx * wheel_dx + wheel_dy * wheel_dy - 0.55) < 0.32 else red
				if u > 0.50 and u < 0.83 and absf(v - (0.34 + (u - 0.50) * 0.55)) < 0.018:
					color = ivory
				# Small hieroglyphic-inspired gold marks along the upper field.
				if v < 0.18 and int(u * 100.0) % 7 < 2:
					color = gold

			var tile_x := -2.70 + float(column) * 0.093
			var tile_y := -1.49 + float(row) * 0.093
			transforms.append(Transform3D(Basis.IDENTITY, Vector3(tile_x, tile_y, 0.0)))
			colors.append(color)

	multi.instance_count = transforms.size()
	for index in range(transforms.size()):
		multi.set_instance_transform(index, transforms[index])
		multi.set_instance_color(index, colors[index])

	var tiles := MultiMeshInstance3D.new()
	tiles.name = "RoyalHistoricalMosaicTiles"
	tiles.multimesh = multi
	tiles.material_override = tile_material
	tiles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mural.add_child(tiles)

	# Slim, softly emissive inlays sit flush with the wall and finish all four mosaic edges.
	var mosaic_gold := _mat(gold, 0.62)
	mosaic_gold.emission_enabled = true
	mosaic_gold.emission = Color(0.46, 0.23, 0.055)
	mosaic_gold.emission_energy_multiplier = 0.28
	for side in [-1.0, 1.0]:
		var edge := MeshInstance3D.new()
		edge.name = "MosaicGoldSideInlay"
		var edge_mesh := BoxMesh.new()
		edge_mesh.size = Vector3(0.055, 3.22, 0.045)
		edge.mesh = edge_mesh
		edge.position = Vector3(side * 2.84, 0.0, 0.0)
		edge.material_override = mosaic_gold
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mural.add_child(edge)
	for side in [-1.0, 1.0]:
		var edge := MeshInstance3D.new()
		edge.name = "MosaicGoldHorizontalInlay"
		var edge_mesh := BoxMesh.new()
		edge_mesh.size = Vector3(5.72, 0.055, 0.045)
		edge.mesh = edge_mesh
		edge.position = Vector3(0.0, side * 1.61, 0.0)
		edge.material_override = mosaic_gold
		edge.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mural.add_child(edge)

func _interlock_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 stone_a : source_color = vec3(0.47, 0.39, 0.29);
uniform vec3 stone_b : source_color = vec3(0.61, 0.51, 0.39);
uniform vec3 joint : source_color = vec3(0.20, 0.16, 0.12);
void fragment() {
	vec2 grid = UV * vec2(38.0, 30.0);
	float row = floor(grid.y);
	float stagger = mod(row, 2.0) * 0.5;
	vec2 cell = fract(vec2(grid.x + stagger, grid.y));
	float edge = min(min(cell.x, 1.0-cell.x), min(cell.y, 1.0-cell.y));
	float gap = 1.0 - smoothstep(0.018, 0.052, edge);
	float tile_id = floor(grid.x + stagger) + row * 7.0;
	float variation = fract(sin(tile_id * 12.9898) * 43758.5453);
	float grain = fract(sin(dot(UV * 190.0, vec2(127.1, 311.7))) * 43758.5453);
	vec3 stone = mix(stone_a, stone_b, 0.18 + variation * 0.42);
	stone *= 0.96 + grain * 0.07;
	ALBEDO = mix(stone, joint, gap * 0.84);
	ROUGHNESS = 0.94;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material


func _asphalt_material() -> Material:
	# Reuse the uploaded ambientCG Asphalt 032 PBR maps across all vehicle roads.
	# The procedural shader remains a safe fallback if an imported map is missing.
	var color_path := "res://assets/textures/road_asphalt032/Asphalt032_Color.jpg"
	var normal_path := "res://assets/textures/road_asphalt032/Asphalt032_NormalGL.jpg"
	var roughness_path := "res://assets/textures/road_asphalt032/Asphalt032_Roughness.jpg"
	var color_map := load(color_path) as Texture2D if ResourceLoader.exists(color_path) else null
	var normal_map := load(normal_path) as Texture2D if ResourceLoader.exists(normal_path) else null
	var roughness_map := load(roughness_path) as Texture2D if ResourceLoader.exists(roughness_path) else null
	if color_map != null:
		var pbr := StandardMaterial3D.new()
		pbr.albedo_texture = color_map
		pbr.albedo_color = Color(0.78, 0.78, 0.78)
		pbr.roughness = 0.96
		pbr.uv1_scale = Vector3(3.0, 3.0, 1.0)
		if normal_map != null:
			pbr.normal_enabled = true
			pbr.normal_texture = normal_map
			pbr.normal_scale = 0.55
		if roughness_map != null:
			pbr.roughness_texture = roughness_map
		return pbr
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 asphalt_base : source_color = vec3(0.075, 0.085, 0.088);
void fragment() {
	float grain = fract(sin(dot(UV * 920.0, vec2(127.1, 311.7))) * 43758.5453);
	float broad = sin(UV.x * 83.0 + sin(UV.y * 41.0)) * 0.012;
	ALBEDO = asphalt_base * (0.91 + grain * 0.14) + vec3(broad);
	ROUGHNESS = 0.97;
}
"""
	var fallback := ShaderMaterial.new()
	fallback.shader = shader
	return fallback


func _build_city_side_boundaries() -> void:
	# Low-profile side markers occupy only the existing west/east ground strips.
	# The northern and southern gaps deliberately preserve the circular roads,
	# radial connectors, southern royal arc, buildings, and waterfront access.
	var stone := Color(0.58, 0.49, 0.37)
	var warm_gold := Color(0.88, 0.66, 0.29)
	var boundary_light_material := _mat(warm_gold, 0.68)
	boundary_light_material.emission_enabled = true
	boundary_light_material.emission = Color(0.72, 0.38, 0.12)
	boundary_light_material.emission_energy_multiplier = 0.75
	var side_x := [-260.0, 260.0]
	var safe_ranges := [
		Vector2(-420.0, -260.0),
		Vector2(390.0, 520.0)
	]
	for side_index in range(side_x.size()):
		var x: float = side_x[side_index]
		var side_label := "West" if side_index == 0 else "East"
		var section_index := 0
		for range_index in range(safe_ranges.size()):
			var span: Vector2 = safe_ranges[range_index]
			var z := span.x
			while z <= span.y:
				_box(
					self,
					"%sLowBoundaryStone_%d" % [side_label, section_index],
					Vector3(2.8, 0.72, 0.72),
					Vector3(x, 0.36, z),
					stone
				)
				var light := _box(
					self,
					"%sBoundaryGoldMarker_%d" % [side_label, section_index],
					Vector3(0.18, 0.045, 0.78),
					Vector3(x, 0.745, z),
					warm_gold
				)
				light.material_override = boundary_light_material
				section_index += 1
				z += 12.0

	# Sparse palms sit inward from the low stone markers, away from road edges.
	for side_index in range(side_x.size()):
		var sign_x := -1.0 if side_index == 0 else 1.0
		for palm_z in [-380.0, -300.0, 430.0, 500.0]:
			var palm := Node3D.new()
			palm.name = ("West" if sign_x < 0.0 else "East") + "RoyalSidePalm"
			palm.position = Vector3(sign_x * 244.0, 0.0, palm_z)
			palm.add_to_group("city_world_geometry")
			add_child(palm)
			var trunk := MeshInstance3D.new()
			trunk.name = "PalmTrunk"
			var trunk_mesh := CylinderMesh.new()
			trunk_mesh.top_radius = 0.22
			trunk_mesh.bottom_radius = 0.34
			trunk_mesh.height = 5.2
			trunk.mesh = trunk_mesh
			trunk.position.y = 2.6
			trunk.material_override = _mat(Color(0.39, 0.27, 0.16))
			trunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			palm.add_child(trunk)
			for leaf_index in range(6):
				var angle := TAU * float(leaf_index) / 6.0
				var leaf := MeshInstance3D.new()
				leaf.name = "PalmFrond"
				var leaf_mesh := BoxMesh.new()
				leaf_mesh.size = Vector3(0.28, 0.12, 3.4)
				leaf.mesh = leaf_mesh
				leaf.position = Vector3(cos(angle) * 1.25, 5.0, sin(angle) * 1.25)
				leaf.rotation = Vector3(-0.42, -angle, 0.0)
				leaf.material_override = _mat(Color(0.16, 0.34, 0.22))
				leaf.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				palm.add_child(leaf)
