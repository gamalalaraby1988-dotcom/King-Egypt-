extends SceneTree
## Diagnostic only: oriented-box SAT screening plus conservative AABB fallback for four unapproved outer-ring plots.
## This test never creates or changes production geometry and never approves a plot.

const CITY_CENTER := Vector2(0.0, -55.0)
const PLOT_RADIUS := 235.0
const PLOT_WIDTH := 16.0 # tangential
const PLOT_DEPTH := 18.0 # radial
const PLOT_HEIGHT := 16.0
const CANDIDATE_ANGLES := [45.0, 135.0, 225.0, 315.0]

var _errors := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_expect(packed != null, "Production main scene loads for candidate plot screening")
	if packed == null:
		quit(1)
		return
	var scene := packed.instantiate() as Node3D
	root.add_child(scene)
	await process_frame
	await physics_frame

	var geometry := get_nodes_in_group("city_world_geometry")
	_expect(geometry.size() > 100, "Production world geometry inventory is available")
	if _errors > 0:
		quit(1)
		return

	print("CANDIDATE_PLOT_SCREEN inventory_nodes=%d method=oriented_box_SAT_with_conservative_nonbox_AABB_fallback vertical_range=0..%.1fm" % [geometry.size(), PLOT_HEIGHT])
	for angle_degrees in CANDIDATE_ANGLES:
		_screen_candidate(float(angle_degrees), geometry)

	print("CANDIDATE_PLOT_SCREEN_RESULT diagnostic_only=true production_geometry_changed=false")
	print("IMPORTANT: BoxMesh contacts use 2D oriented-rectangle SAT after filtering boxes outside the candidate vertical band and applying world scale; non-BoxMesh contacts remain conservative world-AABB warnings. Detailed collision-shape checks and exact 3D clearance are not certified. No candidate is approved; paired 8m access corridors and live junction connectivity remain unbuilt and unverified.")
	quit(0)

func _screen_candidate(angle_degrees: float, geometry: Array) -> void:
	var angle := deg_to_rad(angle_degrees)
	var radial := Vector2(sin(angle), cos(angle))
	var center := CITY_CENTER + radial * PLOT_RADIUS
	# Local X is tangential and local +Z points radially outward.
	var half_x := PLOT_WIDTH * 0.5
	var half_z := PLOT_DEPTH * 0.5
	var c := absf(cos(angle))
	var s := absf(sin(angle))
	var half_world_x := c * half_x + s * half_z
	var half_world_z := s * half_x + c * half_z
	var candidate := AABB(
		Vector3(center.x - half_world_x, 0.0, center.y - half_world_z),
		Vector3(half_world_x * 2.0, PLOT_HEIGHT, half_world_z * 2.0)
	)
	var exact_box_contacts: Array[String] = []
	var conservative_other_contacts: Array[String] = []
	for node in geometry:
		if not (node is MeshInstance3D):
			continue
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null or str(mesh_node.name).begins_with("Ground_"):
			continue
		var node_label := "%s[%s]" % [str(mesh_node.name), str(mesh_node.get_parent().name) if mesh_node.get_parent() != null else "root"]
		if mesh_node.mesh is BoxMesh:
			var box := mesh_node.mesh as BoxMesh
			var world_bounds: AABB = mesh_node.global_transform * mesh_node.get_aabb()
			# Reject boxes entirely above or below the proposed building before 2D SAT.
			if world_bounds.position.y + world_bounds.size.y <= 0.0 or world_bounds.position.y >= PLOT_HEIGHT:
				continue
			var obstacle_center := Vector2(mesh_node.global_position.x, mesh_node.global_position.z)
			var world_scale := mesh_node.global_transform.basis.get_scale()
			var obstacle_half := Vector2(box.size.x * absf(world_scale.x), box.size.z * absf(world_scale.z)) * 0.5
			if _oriented_rectangles_overlap(
				Vector2(center.x, center.y), Vector2(half_x, half_z), angle,
				obstacle_center, obstacle_half, mesh_node.global_rotation.y, 0.02
			):
				exact_box_contacts.append(node_label)
		else:
			var world_bounds: AABB = mesh_node.global_transform * mesh_node.get_aabb()
			if candidate.intersects(world_bounds):
				conservative_other_contacts.append(node_label)
	exact_box_contacts.sort()
	conservative_other_contacts.sort()
	print("CANDIDATE_PLOT angle=%d center=(%.2f,%.2f) footprint=%.1fx%.1fm SAT_box_contacts=%d conservative_nonbox_AABB_contacts=%d access_front=NOT_BUILT access_rear=NOT_BUILT junction_connectivity=NOT_VERIFIED status=NOT_APPROVED" % [
		int(angle_degrees), center.x, center.y, PLOT_WIDTH, PLOT_DEPTH, exact_box_contacts.size(), conservative_other_contacts.size()
	])
	for contact in exact_box_contacts:
		print("CANDIDATE_PLOT_SAT_CONTACT angle=%d %s" % [int(angle_degrees), contact])
	for contact in conservative_other_contacts:
		print("CANDIDATE_PLOT_AABB_WARNING angle=%d %s" % [int(angle_degrees), contact])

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
