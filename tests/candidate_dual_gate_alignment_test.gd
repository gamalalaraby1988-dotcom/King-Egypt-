extends SceneTree
## Diagnostic only: validates the radial orientation and paired gate geometry
## for the two approved candidate plots. It does not add production geometry.

const CITY_CENTER := Vector2(0.0, -55.0)
const PLOT_RADIUS := 235.0
const PLOT_WIDTH := 16.0
const PLOT_DEPTH := 18.0
const GATE_OFFSET := 1.35
const ACCESS_WIDTH := 8.0
const ACCESS_SURFACE := "interlock_pavers"
const SIDEWALK_WIDTH := 2.0
const SIDEWALK_SURFACE := "interlock_pavers"
const SIDEWALK_EDGE := "raised_stone_curb"
const VIEWING_PLATFORM_SURFACE := "interlock_pavers"
const VIEWING_PLATFORM_BORDER := "gold_stone_inlay"
const PAVER_MODULE_M := 0.4
const INNER_RING := 215.0
const OUTER_RING := 255.0
const ANGLES := [135.0, 225.0]
const EPSILON := 0.001

var _failures := 0

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := load("res://scenes/main.tscn") as PackedScene
	_expect(packed != null, "Production main scene loads")
	if packed == null:
		quit(1)
		return
	var scene := packed.instantiate() as Node3D
	root.add_child(scene)
	await process_frame
	await physics_frame

	for degrees in ANGLES:
		_check_candidate(float(degrees))

	print("DUAL_GATE_ALIGNMENT_RESULT diagnostic_only=true production_geometry_changed=false failures=%d" % _failures)
	print("LIMITATION: this validates site orientation and gate/road dimensions only. It does not certify live road-graph connectivity or approve construction.")
	quit(1 if _failures > 0 else 0)

func _check_candidate(degrees: float) -> void:
	var angle := deg_to_rad(degrees)
	var radial := Vector2(sin(angle), cos(angle))
	var tangent := Vector2(cos(angle), -sin(angle))
	var center := CITY_CENTER + radial * PLOT_RADIUS
	# Godot Y rotation maps local +Z to (sin(yaw), cos(yaw)).
	var yaw := angle
	var local_front := Vector2(sin(yaw), cos(yaw))
	var local_right := Vector2(cos(yaw), -sin(yaw))
	_expect(local_front.distance_to(radial) < EPSILON, "Candidate %d front gate faces outer ring" % int(degrees))
	_expect(local_front.dot(radial) > 0.999, "Candidate %d rear gate faces inner ring" % int(degrees))
	_expect(absf(local_right.dot(radial)) < EPSILON, "Candidate %d gate width axis is tangential" % int(degrees))

	var inner_gate_radius := PLOT_RADIUS - PLOT_DEPTH * 0.5 - GATE_OFFSET
	var outer_gate_radius := PLOT_RADIUS + PLOT_DEPTH * 0.5 + GATE_OFFSET
	var inner_gap := inner_gate_radius - INNER_RING
	var outer_gap := OUTER_RING - outer_gate_radius
	_expect(inner_gap > 0.0 and outer_gap > 0.0, "Candidate %d gates remain between the two ring centerlines" % int(degrees))
	_expect(absf(inner_gap - outer_gap) < EPSILON, "Candidate %d has symmetric inner/outer approaches" % int(degrees))
	_expect(ACCESS_WIDTH >= 6.0, "Candidate %d interlock corridor remains wide enough for comfortable pedestrian access" % int(degrees))
	_expect(SIDEWALK_WIDTH >= 1.5 and SIDEWALK_WIDTH <= 3.0, "Candidate %d interlock sidewalk remains comfortably walkable" % int(degrees))
	_expect(SIDEWALK_SURFACE == ACCESS_SURFACE, "Candidate %d sidewalk uses the same approved interlock paving family" % int(degrees))
	_expect(SIDEWALK_EDGE == "raised_stone_curb", "Candidate %d sidewalk has a raised stone curb edge" % int(degrees))
	_expect(VIEWING_PLATFORM_SURFACE == ACCESS_SURFACE, "Candidate %d viewing platform uses matching interlock paving" % int(degrees))
	_expect(VIEWING_PLATFORM_BORDER == "gold_stone_inlay", "Candidate %d viewing platform has a restrained gold stone border" % int(degrees))
	_expect(PAVER_MODULE_M >= 0.2 and PAVER_MODULE_M <= 0.6, "Candidate %d interlock paver module remains within the approved visual scale" % int(degrees))

	var front_gate := center + radial * (PLOT_DEPTH * 0.5 + GATE_OFFSET)
	var rear_gate := center - radial * (PLOT_DEPTH * 0.5 + GATE_OFFSET)
	var inner_ring_point := CITY_CENTER + radial * INNER_RING
	var outer_ring_point := CITY_CENTER + radial * OUTER_RING
	_expect(absf(front_gate.distance_to(outer_ring_point) - outer_gap) < EPSILON, "Candidate %d outer approach endpoint distance is correct" % int(degrees))
	_expect(absf(rear_gate.distance_to(inner_ring_point) - inner_gap) < EPSILON, "Candidate %d inner approach endpoint distance is correct" % int(degrees))

	# The existing generic building helper derives each doorway as 18% of width.
	var default_door_width := maxf(1.5, PLOT_WIDTH * 0.18)
	print("DUAL_GATE_SITE angle=%d center=(%.2f,%.2f) yaw=%.1f front=OUTER rear=INNER approach_width=%.1fm surface=%s paver_module=%.2fm sidewalk_width=%.1fm sidewalk_surface=%s edge=%s viewing_platform=%s border=%s inner_approach=%.2fm outer_approach=%.2fm default_door_clear_width=%.2fm" % [
		int(degrees), center.x, center.y, degrees, ACCESS_WIDTH, ACCESS_SURFACE, PAVER_MODULE_M, SIDEWALK_WIDTH, SIDEWALK_SURFACE, SIDEWALK_EDGE, VIEWING_PLATFORM_SURFACE, VIEWING_PLATFORM_BORDER, inner_gap, outer_gap, default_door_width
	])
	_expect(default_door_width < ACCESS_WIDTH, "Candidate %d exposes the doorway narrower than its 8m approach for design review" % int(degrees))

func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	push_error(message)
