extends SceneTree
## Diagnostic 3D collision-shape screening for the two outer-band building plots.
## Tests hypothetical 8m corridors against production CollisionShape3D instances.
## Does not add or modify production geometry.

const CITY_CENTER := Vector2(0.0, -55.0)
const PLOT_RADIUS := 235.0
const PLOT_DEPTH := 18.0
const GATE_OFFSET_M := 1.35
const ACCESS_WIDTH_M := 8.0
const INNER_RING_RADIUS := 215.0
const OUTER_RING_RADIUS := 255.0
const ROAD_Y := 0.12
const CORRIDOR_THICKNESS := 0.22
const CANDIDATE_ANGLES := [135.0, 225.0]

var _errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_expect(packed != null, "Production scene loads for 3D collision screening")
	if packed == null:
		quit(1)
		return
	var scene := packed.instantiate() as Node3D
	root.add_child(scene)
	await process_frame
	await physics_frame

	var shapes: Array[CollisionShape3D] = []
	_collect_collision_shapes(scene, shapes)
	_expect(shapes.size() > 100, "Production collision-shape inventory is available")
	if _errors > 0:
		quit(1)
		return

	print("CANDIDATE_3D_COLLISION inventory_shapes=%d corridor_width=%.1fm" % [shapes.size(), ACCESS_WIDTH_M])
	for angle_value in CANDIDATE_ANGLES:
		_screen_site(float(angle_value), shapes)
	print("CANDIDATE_3D_COLLISION_RESULT diagnostic_only=true production_geometry_changed=false")
	print("IMPORTANT: BoxShape3D instances are checked with vertical filtering and 2D OBB SAT. Non-box shapes are reported for manual review when their world AABB intersects a corridor. Intended R2/R3 ring contacts remain junction-required, not approved.")
	quit(0)

func _collect_collision_shapes(node: Node, output: Array[CollisionShape3D]) -> void:
	if node is CollisionShape3D:
		var shape_node := node as CollisionShape3D
		if shape_node.shape != null and shape_node.is_inside_tree() and not shape_node.disabled:
			output.append(shape_node)
	for child in node.get_children():
		_collect_collision_shapes(child, output)

func _screen_site(angle_degrees: float, shapes: Array[CollisionShape3D]) -> void:
	var angle := deg_to_rad(angle_degrees)
	var radial := Vector2(sin(angle), cos(angle))
	var yaw := atan2(radial.x, radial.y)
	for side in ["INNER", "OUTER"]:
		var gate_radius := PLOT_RADIUS - PLOT_DEPTH * 0.5 - GATE_OFFSET_M if side == "INNER" else PLOT_RADIUS + PLOT_DEPTH * 0.5 + GATE_OFFSET_M
		var ring_radius := INNER_RING_RADIUS if side == "INNER" else OUTER_RING_RADIUS
		var corridor_length := absf(gate_radius - ring_radius)
		var center_radius := (gate_radius + ring_radius) * 0.5
		var center2 := CITY_CENTER + radial * center_radius
		var half2 := Vector2(ACCESS_WIDTH_M * 0.5, corridor_length * 0.5)
		var expected: Array[String] = []
		var conflicts: Array[String] = []
		var warnings: Array[String] = []
		for collision in shapes:
			var shape := collision.shape
			var label := _collision_label(collision)
			var world := collision.global_transform
			var bounds := world * shape.get_debug_mesh().get_aabb() if not (shape is BoxShape3D) else AABB(world.origin - Vector3((shape as BoxShape3D).size * world.basis.get_scale()) * 0.5, Vector3((shape as BoxShape3D).size * world.basis.get_scale()))
			if bounds.position.y + bounds.size.y <= ROAD_Y - CORRIDOR_THICKNESS * 0.5 or bounds.position.y >= ROAD_Y + CORRIDOR_THICKNESS * 0.5:
				continue
			if shape is BoxShape3D:
				var box := shape as BoxShape3D
				var scale := world.basis.get_scale().abs()
				var obstacle_half := Vector2(box.size.x * scale.x, box.size.z * scale.z) * 0.5
				if _obb_overlap(center2, half2, yaw, Vector2(world.origin.x, world.origin.z), obstacle_half, collision.global_rotation.y):
					if _is_expected_ring_collision(label, side):
						expected.append(label)
					else:
						conflicts.append(label)
			elif _rect_aabb_overlap(center2, half2, yaw, bounds):
				warnings.append(label)
		expected.sort()
		conflicts.sort()
		warnings.sort()
		print("CANDIDATE_3D_COLLISION angle=%d side=%s expected_ring_contacts=%d unexpected_box_conflicts=%d nonbox_warnings=%d status=NOT_APPROVED" % [int(angle_degrees), side, expected.size(), conflicts.size(), warnings.size()])
		for label in expected:
			print("CANDIDATE_3D_EXPECTED_JUNCTION angle=%d side=%s %s" % [int(angle_degrees), side, label])
		for label in conflicts:
			print("CANDIDATE_3D_CONFLICT angle=%d side=%s %s" % [int(angle_degrees), side, label])
		for label in warnings:
			print("CANDIDATE_3D_WARNING angle=%d side=%s %s" % [int(angle_degrees), side, label])

func _collision_label(collision: CollisionShape3D) -> String:
	var parent_name := str(collision.get_parent().name) if collision.get_parent() != null else "root"
	return "%s/%s" % [parent_name, str(collision.name)]

func _is_expected_ring_collision(label: String, side: String) -> bool:
	var ring := "RoyalCircularRoad_R2_" if side == "INNER" else "RoyalCircularRoad_R3_"
	return label.contains(ring)

func _obb_overlap(ca: Vector2, ha: Vector2, aa: float, cb: Vector2, hb: Vector2, ab: float) -> bool:
	var ax := Vector2(cos(aa), -sin(aa))
	var az := Vector2(sin(aa), cos(aa))
	var bx := Vector2(cos(ab), -sin(ab))
	var bz := Vector2(sin(ab), cos(ab))
	var delta := cb - ca
	for axis in [ax, az, bx, bz]:
		var ra := ha.x * absf(ax.dot(axis)) + ha.y * absf(az.dot(axis))
		var rb := hb.x * absf(bx.dot(axis)) + hb.y * absf(bz.dot(axis))
		if absf(delta.dot(axis)) >= ra + rb + 0.02:
			return false
	return true

func _rect_aabb_overlap(center: Vector2, half: Vector2, angle: float, bounds: AABB) -> bool:
	var c := absf(cos(angle))
	var s := absf(sin(angle))
	var hx := c * half.x + s * half.y
	var hz := s * half.x + c * half.y
	return Rect2(Vector2(center.x - hx, center.y - hz), Vector2(hx * 2.0, hz * 2.0)).intersects(Rect2(Vector2(bounds.position.x, bounds.position.z), Vector2(bounds.size.x, bounds.size.z)))

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_errors += 1
	push_error(message)
