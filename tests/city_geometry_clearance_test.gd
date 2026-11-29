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
	_expect(checked_access_roads == 51, "All 51 front/rear access-road strips are checked")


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

	_expect(checked_circular_segments == 102, "All 96 circular-road segments and 6 radial shortcuts are checked")
	_expect(checked_circular_building_pairs == 102 * buildings.size(), "Every circular/radial segment is checked against every building footprint")
	_expect(checked_circular_access_pairs == 102 * checked_access_roads, "Every circular/radial segment is checked against all 51 dual-gate access roads")

	if _failures > 0:
		push_error("City building/road geometry clearance test failed: %d issue(s)." % _failures)
		quit(1)
		return

	print("City geometry clearance passed: 26 building footprints, 325 building pairs, and 51 access roads have no unintended building intersections.")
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
