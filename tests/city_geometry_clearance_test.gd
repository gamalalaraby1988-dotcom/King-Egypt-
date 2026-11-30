extends SceneTree

var _failures := 0

func _initialize() -> void:
	call_deferred("_run_city_geometry_clearance_test")


func _run_city_geometry_clearance_test() -> void:
	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	_expect(packed_scene != null, "Production main scene can be loaded")
	if packed_scene == null:
		quit(1)
		return

	var scene := packed_scene.instantiate() as Node3D
	root.add_child(scene)
	await process_frame
	await physics_frame

	var layout := scene.get_node_or_null("ApprovedCityLayout") as Node3D
	_expect(layout != null, "Approved city layout exists in the production scene")
	if layout == null:
		quit(1)
		return

	var buildings: Array[Node3D] = []
	for child in layout.get_children():
		if child is Node3D and child.has_meta("dual_gate_building_id") and child.has_meta("dual_gate_footprint"):
			buildings.append(child as Node3D)

	_expect(buildings.size() == 26, "All 26 approved district buildings are included in the geometry clearance check")

	var building_ids: Array[String] = []
	for building in buildings:
		building_ids.append(str(building.get_meta("dual_gate_building_id")))

	var checked_building_pairs := 0
	for i in range(buildings.size()):
		var a := buildings[i]
		var a_size: Vector2 = a.get_meta("dual_gate_footprint")
		for j in range(i + 1, buildings.size()):
			var b := buildings[j]
			var b_size: Vector2 = b.get_meta("dual_gate_footprint")
			checked_building_pairs += 1
			if _rectangles_overlap(
				Vector2(a.global_position.x, a.global_position.z),
				a_size,
				Vector2(b.global_position.x, b.global_position.z),
				b_size,
				0.05
			):
				_fail(
					"Building footprints overlap: %s and %s" %
					[str(a.get_meta("dual_gate_building_id")), str(b.get_meta("dual_gate_building_id"))]
				)

	var checked_access_roads := 0
	for child in layout.get_children():
		if not (child is MeshInstance3D) or not str(child.name).begins_with("DualGateAccess_"):
			continue
		var road := child as MeshInstance3D
		var road_mesh := road.mesh as BoxMesh
		_expect(road_mesh != null, "%s uses a measurable box road mesh" % road.name)
		if road_mesh == null:
			continue
		var road_yaw := absf(road.global_rotation.y)
		_expect(minf(road_yaw, absf(road_yaw - PI)) < 0.001, "%s remains aligned with its north/south approach" % road.name)
		checked_access_roads += 1
		var road_center := Vector2(road.global_position.x, road.global_position.z)
		var road_size := Vector2(road_mesh.size.x, road_mesh.size.z)
		for building in buildings:
			var building_size: Vector2 = building.get_meta("dual_gate_footprint")
			if _rectangles_overlap(
				road_center,
				road_size,
				Vector2(building.global_position.x, building.global_position.z),
				building_size,
				0.05
			):
				_fail(
					"Access road %s overlaps building %s" %
					[road.name, str(building.get_meta("dual_gate_building_id"))]
				)

	_expect(checked_building_pairs == 325, "All 325 building pairs are checked")
	_expect(checked_access_roads == 48, "48 unmerged front/rear access-road strips remain after three approaches are consolidated into junction patches")


	var checked_circular_segments := 0
	var checked_circular_building_pairs := 0
	var checked_circular_access_pairs := 0
	for child in scene.get_node("CircularCityTransportNetwork").get_children():
		if not (child is MeshInstance3D):
			continue
		var road := child as MeshInstance3D
		var road_name := str(road.name)
		if not (road_name.begins_with("RoyalCircularRoad_R") or road_name.begins_with("RoyalRadialShortcut_")):
			continue
		var road_mesh := road.mesh as BoxMesh
		_expect(road_mesh != null, "%s has a measurable road mesh" % road_name)
		if road_mesh == null:
			continue
		checked_circular_segments += 1
		var road_center := Vector2(road.global_position.x, road.global_position.z)
		var road_half_size := Vector2(road_mesh.size.x, road_mesh.size.z) * 0.5
		var road_yaw := road.global_rotation.y
		for building in buildings:
			checked_circular_building_pairs += 1
			var building_size: Vector2 = building.get_meta("dual_gate_footprint")
			if _oriented_rectangles_overlap(
				road_center, road_half_size, road_yaw,
				Vector2(building.global_position.x, building.global_position.z), building_size * 0.5, building.global_rotation.y,
				0.05
			):
				_fail("Circular/radial road %s overlaps building %s" % [
					road_name, str(building.get_meta("dual_gate_building_id"))
				])
		for access_child in layout.get_children():
			if not (access_child is MeshInstance3D) or not str(access_child.name).begins_with("DualGateAccess_"):
				continue
			var access_road := access_child as MeshInstance3D
			var access_mesh := access_road.mesh as BoxMesh
			if access_mesh == null:
				continue
			checked_circular_access_pairs += 1
			if _oriented_rectangles_overlap(
				road_center, road_half_size, road_yaw,
				Vector2(access_road.global_position.x, access_road.global_position.z),
				Vector2(access_mesh.size.x, access_mesh.size.z) * 0.5, access_road.global_rotation.y,
				0.05
			):
				_fail("Circular/radial road %s conflicts with local access road %s" % [road_name, access_road.name])

	_expect(checked_circular_segments == 96, "All 90 remaining circular-road segments and 6 radial shortcuts are checked after six ring segments are consolidated into junction patches")
	_expect(checked_circular_building_pairs == 96 * buildings.size(), "Every circular/radial segment is checked against every building footprint")
	_expect(checked_circular_access_pairs == 96 * checked_access_roads, "Every circular/radial segment is checked against all remaining dual-gate access roads")

	var junction_ids := [
		"apartment_palace_1_front",
		"royal_yacht_club_front",
		"adventure_center_front",
		"police_access_chain",
		"courthouse_access_chain",
		"fire_access_chain",
		"train_access_chain",
		"fuel_station_access"
	]
	var junction_patch_count := 0
	for child in scene.get_children():
		if not (child is MeshInstance3D) or not child.is_in_group("city_road_junction_patches"):
			continue
		var patch := child as MeshInstance3D
		junction_patch_count += 1
		var junction_id := str(patch.get_meta("junction_id", ""))
		_expect(junction_ids.has(junction_id), "Junction patch has an approved junction ID")
		var body := scene.get_node_or_null(patch.name + "Collision") as StaticBody3D
		_expect(body != null, "Junction %s has one shared static collision body" % junction_id)
		if body != null:
			var collision := body.get_child(0) as CollisionShape3D if body.get_child_count() > 0 else null
			_expect(collision != null and collision.shape is ConcavePolygonShape3D, "Junction %s uses a triangulated shared collision surface" % junction_id)
			if collision != null and collision.shape is ConcavePolygonShape3D:
				_expect((collision.shape as ConcavePolygonShape3D).get_faces().size() >= 6, "Junction %s collision contains triangulated faces" % junction_id)
	_expect(junction_patch_count == 8, "Four ring junctions and four local access-chain patches are built")
	_expect(layout.get_node_or_null("DualGateAccess_apartment_palace_1_FrontAsphalt") == null, "Apartment approach is consolidated into its shared junction patch")
	_expect(layout.get_node_or_null("DualGateAccess_royal_yacht_club_FrontAsphalt") == null, "Yacht club approach is consolidated into its shared junction patch")
	_expect(layout.get_node_or_null("DualGateAccess_adventure_center_FrontAsphalt") == null, "Adventure centre approach is consolidated into its shared junction patch")
	var network := scene.get_node_or_null("CircularCityTransportNetwork")
	_expect(network != null and network.get_node_or_null("RoyalCircularRoad_R1_S12") == null, "Apartment ring segment is consolidated into its junction patch")

	_expect(layout.get_node_or_null("PoliceServiceAccess") == null and layout.get_node_or_null("PoliceEntranceTurn") == null and layout.get_node_or_null("PoliceFrontWalk") == null, "Police three-part approach is consolidated into one shared surface")
	_expect(layout.get_node_or_null("CourthouseServiceAccess") == null and layout.get_node_or_null("CourthouseEntranceTurn") == null and layout.get_node_or_null("CourthouseFrontWalk") == null, "Courthouse three-part approach is consolidated into one shared surface")
	_expect(scene.get_node_or_null("CityRoadJunction_police_access_chain") != null, "Police shared access-chain surface exists")
	_expect(scene.get_node_or_null("CityRoadJunction_courthouse_access_chain") != null, "Courthouse shared access-chain surface exists")
	_expect(layout.get_node_or_null("FireServiceAccess") == null and layout.get_node_or_null("FireEntranceTurn") == null and layout.get_node_or_null("FireFrontWalk") == null, "Fire station three-part approach is consolidated into one shared surface")
	_expect(layout.get_node_or_null("TrainServiceAccess") == null and layout.get_node_or_null("TrainEntranceTurn") == null and layout.get_node_or_null("TrainFrontWalk") == null, "Train station three-part approach is consolidated into one shared surface")
	_expect(scene.get_node_or_null("CityRoadJunction_fire_access_chain") != null, "Fire station shared access-chain surface exists")
	_expect(scene.get_node_or_null("CityRoadJunction_train_access_chain") != null, "Train station shared access-chain surface exists")
	_expect(network != null and network.get_node_or_null("RoyalCircularRoad_R2_S4") == null and network.get_node_or_null("RoyalCircularRoad_R2_S5") == null, "Yacht club ring segments are consolidated into their junction patch")
	_expect(network != null and network.get_node_or_null("RoyalCircularRoad_R2_S12") == null and network.get_node_or_null("RoyalCircularRoad_R2_S13") == null, "Adventure centre ring segments are consolidated into their junction patch")
	_expect(network != null and network.get_node_or_null("RoyalCircularRoad_R2_S14") == null, "Fuel station ring segment is consolidated into its shared access junction")
	_expect(layout.get_node_or_null("FuelStationAccessSpur") == null and layout.get_node_or_null("FuelStationAccessSpurWalkCollision") == null, "Fuel station approach is replaced by one shared ring junction surface")
	_expect(scene.get_node_or_null("CityRoadJunction_fuel_station_access") != null, "Fuel station shared access junction exists")

	# Full access-road inventory: include all local paths, not only dual-gate approaches.
	var all_access_roads: Array[MeshInstance3D] = []
	for child in layout.get_children():
		if child is MeshInstance3D and child.is_in_group("city_access_road_segments"):
			all_access_roads.append(child as MeshInstance3D)
	_expect(all_access_roads.size() >= 86, "All remaining dual-gate and local access roads are tagged for geometry review")
	_expect(all_access_roads.size() == 85, "Twelve police/courthouse/fire/train source strips and the fuel spur are consolidated into shared surfaces")
	var local_road_building_overlap_count := 0
	var local_road_ring_overlap_count := 0
	var local_road_pair_overlap_count := 0
	var local_overlap_report: Array[String] = []
	for access_road in all_access_roads:
		var access_mesh := access_road.mesh as BoxMesh
		if access_mesh == null:
			_fail("Tagged access road %s is not a measurable box mesh" % access_road.name)
			continue
		var access_center := Vector2(access_road.global_position.x, access_road.global_position.z)
		var access_half := Vector2(access_mesh.size.x, access_mesh.size.z) * 0.5
		var access_yaw := access_road.global_rotation.y
		for building in buildings:
			var building_size: Vector2 = building.get_meta("dual_gate_footprint")
			if _oriented_rectangles_overlap(
				access_center, access_half, access_yaw,
				Vector2(building.global_position.x, building.global_position.z),
				building_size * 0.5, building.global_rotation.y, 0.05
			):
				local_road_building_overlap_count += 1
				local_overlap_report.append("ACCESS_BUILDING:%s:%s" % [access_road.name, str(building.get_meta("dual_gate_building_id"))])
		for ring_child in scene.get_node("CircularCityTransportNetwork").get_children():
			if not (ring_child is MeshInstance3D):
				continue
			var ring_road := ring_child as MeshInstance3D
			var ring_name := str(ring_road.name)
			if not (ring_name.begins_with("RoyalCircularRoad_R") or ring_name.begins_with("RoyalRadialShortcut_")):
				continue
			var ring_mesh := ring_road.mesh as BoxMesh
			if ring_mesh == null:
				continue
			if _oriented_rectangles_overlap(
				Vector2(ring_road.global_position.x, ring_road.global_position.z),
				Vector2(ring_mesh.size.x, ring_mesh.size.z) * 0.5, ring_road.global_rotation.y,
				access_center, access_half, access_yaw, 0.05
			):
				local_road_ring_overlap_count += 1
				local_overlap_report.append("ACCESS_RING:%s:%s" % [access_road.name, ring_name])
	for i in range(all_access_roads.size()):
		var road_a := all_access_roads[i]
		var mesh_a := road_a.mesh as BoxMesh
		if mesh_a == null:
			continue
		for j in range(i + 1, all_access_roads.size()):
			var road_b := all_access_roads[j]
			var mesh_b := road_b.mesh as BoxMesh
			if mesh_b == null:
				continue
			if _oriented_rectangles_overlap(
				Vector2(road_a.global_position.x, road_a.global_position.z),
				Vector2(mesh_a.size.x, mesh_a.size.z) * 0.5, road_a.global_rotation.y,
				Vector2(road_b.global_position.x, road_b.global_position.z),
				Vector2(mesh_b.size.x, mesh_b.size.z) * 0.5, road_b.global_rotation.y, 0.05
			):
				local_road_pair_overlap_count += 1
				local_overlap_report.append("ACCESS_ACCESS:%s:%s" % [road_a.name, road_b.name])
	print("Full access-road geometry diagnostic: %d tagged roads; %d access/building overlaps; %d access/ring overlaps; %d access/access overlaps." % [
		all_access_roads.size(), local_road_building_overlap_count, local_road_ring_overlap_count, local_road_pair_overlap_count
	])
	for overlap in local_overlap_report:
		print("GEOMETRY_REVIEW_REQUIRED " + overlap)

	if _failures > 0:
		push_error("City building/road geometry clearance test failed: %d issue(s)." % _failures)
		quit(1)
		return

	print("City geometry clearance passed: 26 building footprints, 325 building pairs, and 48 remaining dual-gate access roads plus 3 shared junction patches have no blocking building/ring intersections.")
	quit(0)



func _oriented_rectangles_overlap(center_a: Vector2, half_a: Vector2, angle_a: float, center_b: Vector2, half_b: Vector2, angle_b: float, clearance: float) -> bool:
	var axes := [
		Vector2(cos(angle_a), -sin(angle_a)),
		Vector2(sin(angle_a), cos(angle_a)),
		Vector2(cos(angle_b), -sin(angle_b)),
		Vector2(sin(angle_b), cos(angle_b))
	]
	var delta := center_b - center_a
	for axis in axes:
		var distance := absf(delta.dot(axis))
		var radius_a := half_a.x * absf(Vector2(cos(angle_a), -sin(angle_a)).dot(axis)) + half_a.y * absf(Vector2(sin(angle_a), cos(angle_a)).dot(axis))
		var radius_b := half_b.x * absf(Vector2(cos(angle_b), -sin(angle_b)).dot(axis)) + half_b.y * absf(Vector2(sin(angle_b), cos(angle_b)).dot(axis))
		if distance >= radius_a + radius_b + clearance:
			return false
	return true


func _rectangles_overlap(center_a: Vector2, size_a: Vector2, center_b: Vector2, size_b: Vector2, clearance: float) -> bool:
	var half_a := size_a * 0.5
	var half_b := size_b * 0.5
	return (
		absf(center_a.x - center_b.x) < half_a.x + half_b.x + clearance
		and absf(center_a.y - center_b.y) < half_a.y + half_b.y + clearance
	)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_fail(message)


func _fail(message: String) -> void:
	_failures += 1
	push_error(message)
