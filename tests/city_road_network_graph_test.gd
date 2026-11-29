extends SceneTree

var _failures := 0

func _initialize() -> void:
	call_deferred("_run_graph_manifest_test")


func _run_graph_manifest_test() -> void:
	var file := FileAccess.open("res://data/city_road_network_graph.json", FileAccess.READ)
	_expect(file != null, "Core road graph manifest exists")
	if file == null:
		quit(1)
		return

	var parsed: Variant = JSON.parse_string(file.get_as_text())
	_expect(parsed is Dictionary, "Core road graph manifest is valid JSON")
	if not (parsed is Dictionary):
		quit(1)
		return

	var graph: Dictionary = parsed
	var nodes: Array = graph.get("nodes", [])
	var edges: Array = graph.get("edges", [])
	_expect(nodes.size() == 18, "Three rings expose six declared junctions each")
	_expect(edges.size() == 31, "Core graph contains 18 ring arcs, 12 radial links, and one elevated panorama arc")
	_expect(float(graph.get("road_width_policy", {}).get("ring_roads_m", 0.0)) == 10.0, "Approved circular road width is 10m")
	_expect(float(graph.get("road_width_policy", {}).get("radial_connectors_m", 0.0)) == 9.0, "Approved radial connector width is 9m")
	_expect(float(graph.get("road_width_policy", {}).get("building_access_roads_m", 0.0)) == 8.0, "Approved building access width is at least 8m")
	_expect(int(graph.get("ring_width_m", 0)) == 10, "Graph circular road width is 10m")
	_expect(int(graph.get("spoke_width_m", 0)) == 9, "Graph radial connector width is 9m")
	for edge in edges:
		if str(edge.get("kind", "")) == "circular_arc":
			_expect(float(edge.get("width_m", 0.0)) == 10.0, "Circular arc %s is 10m wide" % str(edge.get("id", "")))
		elif str(edge.get("kind", "")) == "radial_link":
			_expect(float(edge.get("width_m", 0.0)) == 9.0, "Radial link %s is 9m wide" % str(edge.get("id", "")))

	var node_ids := {}
	for node in nodes:
		var node_id := str(node.get("id", ""))
		_expect(not node_id.is_empty(), "Every junction has an ID")
		_expect(not node_ids.has(node_id), "Junction IDs are unique: %s" % node_id)
		node_ids[node_id] = true

	var adjacency := {}
	for node_id in node_ids.keys():
		adjacency[node_id] = []

	var edge_ids := {}
	for edge in edges:
		var edge_id := str(edge.get("id", ""))
		var from_id := str(edge.get("from", ""))
		var to_id := str(edge.get("to", ""))
		_expect(not edge_ids.has(edge_id), "Road edge IDs are unique: %s" % edge_id)
		edge_ids[edge_id] = true
		_expect(node_ids.has(from_id), "Road edge %s has a valid start junction" % edge_id)
		_expect(node_ids.has(to_id), "Road edge %s has a valid end junction" % edge_id)
		_expect(float(edge.get("width_m", 0.0)) > 0.0, "Road edge %s has positive width" % edge_id)
		if node_ids.has(from_id) and node_ids.has(to_id):
			adjacency[from_id].append(to_id)
			adjacency[to_id].append(from_id)

	var visited := {}
	var queue: Array = []
	if node_ids.size() > 0:
		var first_id: String = str(node_ids.keys()[0])
		visited[first_id] = true
		queue.append(first_id)
	while not queue.is_empty():
		var current: String = str(queue.pop_front())
		for neighbour in adjacency[current]:
			if not visited.has(neighbour):
				visited[neighbour] = true
				queue.append(neighbour)
	_expect(visited.size() == node_ids.size(), "All declared core ring and radial junctions are connected")


	var perimeter_candidates: Array = graph.get("perimeter_intersection_candidates", [])
	_expect(perimeter_candidates.size() == 9, "Eight side crossings and the northern overlap are mapped")
	var perimeter_candidate_ids := {}
	for candidate in perimeter_candidates:
		var candidate_id := str(candidate.get("id", ""))
		_expect(not candidate_id.is_empty(), "Every perimeter candidate has an ID")
		_expect(not perimeter_candidate_ids.has(candidate_id), "Perimeter candidate IDs are unique: %s" % candidate_id)
		perimeter_candidate_ids[candidate_id] = true
		_expect(str(candidate.get("level", "")) == "ground", "Perimeter candidate %s is on the ground level" % candidate_id)
		_expect(bool(candidate.get("junction_required", false)), "Perimeter candidate %s requires an explicit junction" % candidate_id)
	_expect(bool(graph.get("integration_status", {}).get("perimeter_geometry_mapped", false)), "Perimeter geometry is marked as mapped")
	_expect(not bool(graph.get("integration_status", {}).get("perimeter_junctions_built", true)), "Candidate mapping is not misreported as built junction geometry")

	var access_segments: Array = graph.get("existing_access_segments", [])
	_expect(access_segments.size() == 93, "All 93 source-verified access segments remain inventoried")
	var dual_gate_count := 0
	for access in access_segments:
		if str(access.get("kind", "")).begins_with("dual_gate"):
			dual_gate_count += 1
			_expect(float(access.get("width_m", 0.0)) == 8.0, "Dual-gate access %s is 8m wide" % str(access.get("id", "")))
	_expect(dual_gate_count == 51, "All 51 dual-gate approaches are widened to 8m")

	var access_candidates: Array = graph.get("access_ring_intersection_candidates", [])
	_expect(access_candidates.size() == 14, "All 14 access-to-ring candidate intersections are retained")
	var compound_groups := {}
	var compound_candidate_count := 0
	for candidate in access_candidates:
		var group_id := str(candidate.get("junction_group_id", ""))
		if not group_id.is_empty():
			compound_groups[group_id] = true
			compound_candidate_count += 1
			_expect(str(candidate.get("review_status", "")) == "compound_overlap_cluster", "Grouped access candidate %s is marked as a compound overlap cluster" % str(candidate.get("id", "")))
			_expect(not bool(candidate.get("junction_built", true)), "Compound candidate %s remains unbuilt pending coordinated geometry" % str(candidate.get("id", "")))
	_expect(compound_groups.size() == 2, "Police and courthouse crossings are grouped into two compound junction reviews")
	_expect(compound_candidate_count == 6, "All six police/courthouse candidate records belong to the two compound reviews")
	_expect(int(graph.get("access_ring_intersection_summary", {}).get("compound_review", {}).get("reviewed_groups", 0)) == 2, "Compound review summary records two reviewed groups")
	_expect(not bool(graph.get("access_ring_intersection_summary", {}).get("compound_review", {}).get("junctions_built", true)), "Compound review does not claim junction geometry is built")

	var width_screening_count := 0
	var minimum_screened_clearance := INF
	for candidate in access_candidates:
		var screen: Dictionary = candidate.get("crossing_point_width_screening", {})
		_expect(not screen.is_empty(), "Access candidate %s has width-aware crossing-point screening" % str(candidate.get("id", "")))
		if not screen.is_empty():
			width_screening_count += 1
			_expect(str(screen.get("status", "")) == "not_yet_passed", "Screening is not misreported as a full clearance pass")
			_expect(str(screen.get("scope", "")) == "screening_only_not_full_swept_path_or_SAT_test", "Screening scope explicitly excludes full swept-path/SAT validation")
			var residual := float(screen.get("residual_at_crossing_point_m", -INF))
			minimum_screened_clearance = minf(minimum_screened_clearance, residual)
			_expect(residual > 0.0, "Crossing-point width screen remains positive for %s" % str(candidate.get("id", "")))
	_expect(width_screening_count == 14, "All 14 access-ring candidates have width-aware screening metadata")
	_expect(absf(minimum_screened_clearance - 5.135) < 0.002, "Minimum crossing-point residual is recorded as 5.135m")
	_expect(str(graph.get("access_ring_intersection_summary", {}).get("width_screening", {}).get("all_candidates_status", "")) == "screening_only_not_full_swept_path_or_SAT_test", "Graph summary does not claim full swept-path validation")
	for candidate in access_candidates:
		if str(candidate.get("junction_group_id", "")) in ["police_west_compound_ring_crossing", "courthouse_east_compound_ring_crossing"]:
			var threshold: Dictionary = candidate.get("building_threshold_review", {})
			_expect(not threshold.is_empty(), "Police/courthouse doorway threshold is explicitly reviewed")
			_expect(not bool(threshold.get("waived", true)), "Police/courthouse doorway overlap is not automatically waived")


	var diagnostic: Dictionary = graph.get("full_access_road_geometry_diagnostic", {})
	var overlap_details: Dictionary = diagnostic.get("overlap_details", {})
	var ring_details: Array = overlap_details.get("ring_vs_access", [])
	var access_pair_details: Array = overlap_details.get("access_vs_access", [])
	var building_details: Array = overlap_details.get("access_vs_building", [])
	_expect(ring_details.size() == 34, "All 34 measured access/ring overlaps are individually classified")
	_expect(access_pair_details.size() == 23, "All 23 measured access/access overlaps are individually classified")
	_expect(building_details.size() == 8, "All 8 measured access/building contacts are individually classified")
	var blocking_ring_pairs := 0
	for pair in ring_details:
		if str(pair.get("status", "")) == "must_resolve_before_junction_approval":
			blocking_ring_pairs += 1
		_expect(not bool(pair.get("automatically_approved", true)), "No access/ring overlap is automatically approved")
	_expect(blocking_ring_pairs == 3, "Exactly three measured access/ring overlaps remain hard blockers")
	var run_record: Dictionary = diagnostic.get("run", {})
	_expect(str(run_record.get("result", "")) == "failure", "Latest measured geometry run remains honestly recorded as failed")
	_expect(int(run_record.get("actual_blocking_failures", 0)) == 3, "Run record preserves the three hard clearance failures")

	var blocking_geometry: Dictionary = graph.get("blocking_junction_geometry_review", {})
	var blocking_junctions: Array = blocking_geometry.get("junctions", [])
	_expect(str(blocking_geometry.get("status", "")) == "measured_candidate_geometry_only_not_built", "Blocking junction measurements are not misreported as built geometry")
	_expect(blocking_junctions.size() == 3, "All three blocking ring junctions have measured candidate geometry")
	var expected_gaps := {
		"apartment_palace_1_front_to_R1": 8.116,
		"royal_yacht_club_front_to_R2": 10.679,
		"adventure_center_front_to_R2": 10.679
	}
	for junction in blocking_junctions:
		var junction_id := str(junction.get("id", ""))
		_expect(expected_gaps.has(junction_id), "Blocking junction %s has a recognized measured ID" % junction_id)
		if expected_gaps.has(junction_id):
			_expect(absf(float(junction.get("remaining_approach_distance_m", 0.0)) - float(expected_gaps[junction_id])) < 0.002, "Blocking junction %s retains its measured approach gap" % junction_id)
		_expect(str(junction.get("required_design", "")).contains("shared junction surface/collision"), "Blocking junction %s requires a shared surface/collision design" % junction_id)

	var expected_centreline_segments := {
		"apartment_palace_1_front_to_R1": "RoyalCircularRoad_R1_S12",
		"royal_yacht_club_front_to_R2": "RoyalCircularRoad_R2_S5",
		"adventure_center_front_to_R2": "RoyalCircularRoad_R2_S12"
	}
	for junction in blocking_junctions:
		var junction_id := str(junction.get("id", ""))
		_expect(str(junction.get("ring_segment", "")) == str(expected_centreline_segments.get(junction_id, "")), "Blocking junction %s uses its corrected centreline segment" % junction_id)
		_expect(str(junction.get("reported_swept_box_conflict_segment", "")) != "", "Blocking junction %s preserves the CI swept-box conflict segment" % junction_id)
	var elevated_edges := 0
	for edge in edges:
		if str(edge.get("level", "")) == "elevated_route":
			elevated_edges += 1
			_expect(bool(edge.get("connects_only_at_endpoints", false)), "Elevated panorama route connects only at its declared endpoints")
	_expect(elevated_edges == 1, "Only the approved elevated panorama route is grade-separated in this core graph")

	if _failures > 0:
		push_error("City road graph manifest test failed: %d issue(s)." % _failures)
		quit(1)
		return

	print("City road graph manifest passed: 18 junctions, 31 edges, connected core rings/radials, and one endpoint-only elevated route.")
	quit(0)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	push_error(message)
