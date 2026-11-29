extends SceneTree
## Diagnostic only: conservative AABB screening for four unapproved outer-ring plots.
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

	print("CANDIDATE_PLOT_SCREEN inventory_nodes=%d method=conservative_world_AABB vertical_range=0..%.1fm" % [geometry.size(), PLOT_HEIGHT])
	for angle_degrees in CANDIDATE_ANGLES:
		_screen_candidate(float(angle_degrees), geometry)

	print("CANDIDATE_PLOT_SCREEN_RESULT diagnostic_only=true production_geometry_changed=false")
	print("IMPORTANT: AABB contacts are conservative warnings, not exact SAT collision verdicts. No candidate is approved; paired 8m access corridors and live junction connectivity remain unbuilt and unverified.")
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
	var contacts: Array[String] = []
	for node in geometry:
		if not (node is MeshInstance3D):
			continue
		var mesh_node := node as MeshInstance3D
		if mesh_node.mesh == null or str(mesh_node.name).begins_with("Ground_"):
			continue
		var world_bounds: AABB = mesh_node.global_transform * mesh_node.get_aabb()
		if candidate.intersects(world_bounds, true):
			contacts.append("%s[%s]" % [str(mesh_node.name), str(mesh_node.get_parent().name) if mesh_node.get_parent() != null else "root"])
	contacts.sort()
	print("CANDIDATE_PLOT angle=%d center=(%.2f,%.2f) footprint=%.1fx%.1fm conservative_contacts=%d access_front=NOT_BUILT access_rear=NOT_BUILT junction_connectivity=NOT_VERIFIED status=NOT_APPROVED" % [
		int(angle_degrees), center.x, center.y, PLOT_WIDTH, PLOT_DEPTH, contacts.size()
	])
	for contact in contacts:
		print("CANDIDATE_PLOT_CONTACT angle=%d %s" % [int(angle_degrees), contact])

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_errors += 1
	push_error(message)
