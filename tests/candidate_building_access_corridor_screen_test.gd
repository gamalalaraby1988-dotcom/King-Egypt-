extends SceneTree
## Diagnostic only: tests two opposing 8m access corridors for the 135/225 degree
## outer-band plot candidates. Expected contact is limited to the target R2/R3
## circular-road segments that will require explicit junction geometry.
## No production geometry is created or modified.

const CITY_CENTER := Vector2(0.0, -55.0)
const PLOT_RADIUS := 235.0
const PLOT_DEPTH := 18.0
const GATE_OFFSET_M := 1.35
const ACCESS_WIDTH_M := 8.0
const INNER_RING_RADIUS := 215.0
const OUTER_RING_RADIUS := 255.0
const ROAD_Y := 0.12
const ROAD_THICKNESS := 0.12
const CANDIDATE_ANGLES := [135.0, 225.0]

var _errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_expect(packed != null, "Production scene loads for access-corridor screening")
	if packed == null:
		quit(1)
		return
	var scene := packed.instantiate() as Node3D
	root.add_child(scene)
	await process_frame
	await physics_frame

	var geometry := get_nodes_in_group("city_world_geometry")
	_expect(geometry.size() > 100, "Production geometry inventory is available")
	if _errors > 0:
		quit(1)
		return

	print("CANDIDATE_ACCESS_SCREEN inventory_nodes=%d corridor_width=%.1fm gate_offset=%.2fm" % [
		geometry.size(), ACCESS_WIDTH_M, GATE_OFFSET_M
	])
	for angle_degrees in CANDIDATE_ANGLES:
		_screen_site(float(angle_degrees), geometry)

	print("CANDIDATE_ACCESS_SCREEN_RESULT diagnostic_only=true production_geometry_changed=false")
	print("IMPORTANT: corridor checks use 2D oriented-box SAT with vertical-band filtering for BoxMesh obstacles and conservative AABB warnings for non-BoxMesh obstacles. Only intended R2/R3 arc contacts are classed as junction targets. CollisionShape3D, doorway openings and graph connectivity still require separate verification.")
	quit(0)

func _screen_site(angle_degrees: float, geometry: Array) -> void:
	var angle := deg_to_rad(angle_degrees)
	var radial := Vector2(sin(angle), cos(angle))
	var yaw := atan2(radial.x, radial.y)
	var target_segments := _expected_ring_segments(angle_degrees)
	for side in ["INNER", "OUTER"]:
		var gate_radius := PLOT_RADIUS - PLOT_DEPTH * 0.5 - GATE_OFFSET_M if side == "INNER" else PLOT_RADIUS + PLOT_DEPTH * 0.5 + GATE_OFFSET_M
		var ring_radius := INNER_RING_RADIUS if side == "INNER" else OUTER_RING_RADIUS
		var center_radius := (gate_radius + ring_radius) * 0.5
		var corridor_length := absf(gate_radius - ring_radius)
		var corridor_center := CITY_CENTER + radial * center_radius
		var corridor_half := Vector2(ACCESS_WIDTH_M * 0.5, corridor_length * 0.5)
		var expected: Array[String] = []
		var sat_conflicts: Array[String] = []
		var aabb_warnings: Array[String] = []
		for node in geometry:
			if not (node is MeshInstance3D):
				continue
			var mesh_node := node as MeshInstance3D
			if mesh_node.mesh == null or str(mesh_node.name).begins_with("Ground_"):
				continue
			var label := "%s[%s]" % [str(mesh_node.name), str(mesh_node.get_parent().name) if mesh_node.get_parent() != null else "root"]
			var bounds: AABB = mesh_node.global_transform * mesh_node.get_aabb()
			if bounds.position.y + bounds.size.y <= ROAD_Y - ROAD_THICKNESS * 0.5 or bounds.position.y >= ROAD_Y + ROAD_THICKNESS * 0.5:
				continue
			if mesh_node.mesh is BoxMesh:
				var box := mesh_node.mesh as BoxMesh
				var world_scale := mesh_node.global_transform.basis.get_scale()
				var obstacle_half := Vector2(box.size.x * absf(world_scale.x), box.size.z * absf(world_scale.z)) * 0.5
				var obstacle_center := Vector2(mesh_node.global_position.x, mesh_node.global_position.z)
				if _oriented_rectangles_overlap(
					corridor_center, corridor_half, yaw,
					obstacle_center, obstacle_half, mesh_node.global_rotation.y, 0.02
				):
					if _is_expected_ring_contact(str(mesh_node.name), side, target_segments):
						expected.append(label)
					else:
						sat_conflicts.append(label)
			elif _corridor_aabb_overlap(corridor_center, corridor_half, yaw, bounds):
				aabb_warnings.append(label)
		expected.sort()
		sat_conflicts.sort()
		aabb_warnings.sort()
		print("CANDIDATE_ACCESS angle=%d side=%s corridor_length=%.2fm width=%.1fm intended_ring=%s expected_junction_contacts=%d unexpected_SAT_contacts=%d nonbox_AABB_warnings=%d status=NOT_APPROVED" % [
			int(angle_degrees), side, corridor_length, ACCESS_WIDTH_M,
			"R2" if side == "INNER" else "R3",
			expected.size(), sat_conflicts.size(), aabb_warnings.size()
		])
		for contact in expected:
			print("CANDIDATE_ACCESS_EXPECTED_JUNCTION angle=%d side=%s %s" % [int(angle_degrees), side, contact])
		for contact in sat_conflicts:
			print("CANDIDATE_ACCESS_SAT_CONFLICT angle=%d side=%s %s" % [int(angle_degrees), side, contact])
		for contact in aabb_warnings:
			print("CANDIDATE_ACCESS_AABB_WARNING angle=%d side=%s %s" % [int(angle_degrees), side, contact])

func _expected_ring_segments(angle_degrees: float) -> Array[String]:
	# Circular-road generator uses x=cos(theta), z=sin(theta), while the
	# candidate bearings use x=sin(bearing), z=cos(bearing).
	var road_angle := fposmod(90.0 - angle_degrees, 360.0)
	var segment_index := int(round(road_angle / 11.25)) % 32
	var before := (segment_index - 1 + 32) % 32
	var after := segment_index % 32
	return ["S%d" % (before + 1), "S%d" % (after + 1)]

func _is_expected_ring_contact(node_name: String, side: String, segments: Array[String]) -> bool:
	var ring_prefix := "RoyalCircularRoad_R2_" if side == "INNER" else "RoyalCircularRoad_R3_"
	if not node_name.begins_with(ring_prefix):
		return false
	for segment in segments:
		if node_name.ends_with(segment):
			return true
	return false

func _corridor_aabb_overlap(center: Vector2, half: Vector2, yaw: float, obstacle: AABB) -> bool:
	var c := absf(cos(yaw))
	var s := absf(sin(yaw))
	var half_x := c * half.x + s * half.y
	var half_z := s * half.x + c * half.y
	var corridor_bounds := Rect2(Vector2(center.x - half_x, center.y - half_z), Vector2(half_x * 2.0, half_z * 2.0))
	var obstacle_bounds := Rect2(Vector2(obstacle.position.x, obstacle.position.z), Vector2(obstacle.size.x, obstacle.size.z))
	return corridor_bounds.intersects(obstacle_bounds)

func _oriented_rectangles_overlap(center_a: Vector2, half_a: Vector2, angle_a: float, center_b: Vector2, half_b: Vector2, angle_b: float, clearance: float) -> bool:
	var axis_a_x := Vector2(cos(angle_a), -sin(angle_a))
	var axis_a_z := Vector2(sin(angle_a), cos(angle_a))
	var axis_b_x := Vector2(cos(angle_b), -sin(angle_b))
	var axis_b_z := Vector2(sin(angle_b), cos(angle_b))
	var delta := center_b - center_a
	for axis in [axis_a_x, axis_a_z, axis_b_x, axis_b_z]:
		var distance := absf(delta.dot(axis))
		var radius_a := half_a.x * absf(axis_a_x.dot(axis)) + half_a.y * absf(axis_a_z.dot(axis))
		var radius_b := half_b.x * absf(axis_b_x.dot(axis)) + half_b.y * absf(axis_b_z.dot(axis))
		if distance >= radius_a + radius_b + clearance:
			return false
	return true

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_errors += 1
	push_error(message)
