extends SceneTree

var _failures := 0

func _initialize() -> void:
	call_deferred("_run_employment_dual_gate_test")


func _run_employment_dual_gate_test() -> void:
	var packed_scene := load("res://scenes/main.tscn") as PackedScene
	_expect(packed_scene != null, "Production main scene loads")
	if packed_scene == null:
		quit(1)
		return

	var scene := packed_scene.instantiate() as Node3D
	root.add_child(scene)
	await process_frame
	await physics_frame

	var layout := scene.get_node_or_null("ApprovedCityLayout") as Node3D
	var building := layout.get_node_or_null("Approved_employment_center") as Node3D if layout != null else null
	_expect(building != null, "Existing employment-centre building is present")
	if building == null:
		quit(1)
		return

	var front_anchor := building.get_node_or_null("FrontActivityEntranceAnchor") as Node3D
	var rear_anchor := building.get_node_or_null("RearActivityEntranceAnchor") as Node3D
	var front_registration := scene.get_node_or_null("Functional_مركز التوظيف") as Node3D
	var rear_jobs := scene.get_node_or_null("JobBoard_city_jobs_hub") as Node3D

	_expect(front_anchor != null and rear_anchor != null, "Employment centre retains both entrance anchors")
	_expect(front_registration != null and front_registration.has_method("get_mission_data"), "Front gate is connected to the existing registration mission")
	_expect(rear_jobs != null and rear_jobs.has_method("get_job_data"), "Rear gate is connected to the existing seven-job board")
	if front_registration != null:
		_expect(str(front_registration.get("entrance_side")) == "front", "Registration explicitly identifies the front entrance")
	if rear_jobs != null:
		_expect(str(rear_jobs.get("entrance_side")) == "rear", "Job board explicitly identifies the rear entrance")

	if front_anchor != null and front_registration != null:
		_expect(front_registration.global_position.distance_to(front_anchor.global_position) < 0.25, "Registration interaction is positioned at the front gate")
	if rear_anchor != null and rear_jobs != null:
		_expect(rear_jobs.global_position.distance_to(rear_anchor.global_position) < 0.25, "Job board interaction is positioned at the rear gate")

	if front_registration != null and rear_jobs != null:
		_expect(front_registration != rear_jobs, "Front registration and rear job board are independent interactions")
		_expect(front_registration.global_position.distance_to(rear_jobs.global_position) > 8.0, "The two activities do not overlap at the building centre")

	var manager := scene.get_node_or_null("MissionManager")
	var player := scene.get_node_or_null("Player") as Node3D
	_expect(manager != null and player != null, "Mission manager and player exist for live interaction targeting")
	if manager != null and player != null and front_anchor != null and rear_anchor != null:
		player.global_position = front_anchor.global_position
		manager.call("_update_interaction_target")
		_expect(manager.get("nearest_interactable") == front_registration, "Standing at the front gate selects registration")
		player.global_position = rear_anchor.global_position
		manager.call("_update_interaction_target")
		_expect(manager.get("nearest_interactable") == rear_jobs, "Standing at the rear gate selects the job board")

	if _failures > 0:
		push_error("Employment dual-gate activity test failed: %d assertion(s)." % _failures)
		quit(1)
		return

	print("Employment dual-gate activity passed: front registration and rear job selection are independent.")
	quit(0)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	push_error(message)
