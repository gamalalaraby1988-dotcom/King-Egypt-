extends SceneTree

var _failures := 0

func _initialize() -> void:
	call_deferred("_run_market_dual_gate_test")


func _run_market_dual_gate_test() -> void:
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
	var building := layout.get_node_or_null("Approved_market") as Node3D if layout != null else null
	_expect(building != null, "Existing market building is present")
	if building == null:
		quit(1)
		return

	var front_anchor := building.get_node_or_null("FrontActivityEntranceAnchor") as Node3D
	var rear_anchor := building.get_node_or_null("RearActivityEntranceAnchor") as Node3D
	var front_mission := scene.get_node_or_null("Functional_المتجر") as Node3D
	var shop_owner: Node3D = null
	for candidate in get_tree().get_nodes_in_group("city_service_staff"):
		if is_instance_valid(candidate) and candidate.has_method("is_shop_owner") and candidate.is_shop_owner():
			shop_owner = candidate as Node3D
			break

	_expect(front_anchor != null and rear_anchor != null, "Market retains front and rear entrance anchors")
	_expect(front_mission != null and front_mission.has_method("get_mission_data"), "Front entrance has the existing shopping-needs mission")
	_expect(shop_owner != null and shop_owner.has_method("get_interaction_data"), "Rear entrance has the existing shop owner interaction")
	if front_mission != null:
		_expect(str(front_mission.get("entrance_side")) == "front", "Shopping-needs mission identifies the front entrance")
	if shop_owner != null:
		_expect(str(shop_owner.get("entrance_side")) == "rear", "Shop owner identifies the rear entrance")
	if front_anchor != null and front_mission != null:
		_expect(front_mission.global_position.distance_to(front_anchor.global_position) < 0.25, "Front mission is positioned at the front gate")
	if rear_anchor != null and shop_owner != null:
		_expect(shop_owner.global_position.distance_to(rear_anchor.global_position) < 0.25, "Shop owner is positioned at the rear gate")

	var manager := scene.get_node_or_null("MissionManager")
	var player := scene.get_node_or_null("Player") as Node3D
	_expect(manager != null and player != null, "Mission manager and player exist")
	if manager != null and player != null and front_anchor != null and rear_anchor != null:
		player.global_position = front_anchor.global_position
		manager.call("_update_interaction_target")
		_expect(manager.get("nearest_interactable") == front_mission, "Front gate selects shopping-needs mission")
		player.global_position = rear_anchor.global_position
		manager.call("_update_interaction_target")
		_expect(manager.get("nearest_interactable") == shop_owner, "Rear gate selects shop owner")

	var shop_manager := manager.get("shop_manager") as Node if manager != null else null
	_expect(shop_manager != null and shop_manager.has_method("open_shop"), "Existing clothing shop UI is connected to MissionManager")
	if manager != null and shop_owner != null and player != null and shop_manager != null:
		player.global_position = shop_owner.global_position
		manager.call("open_interactable", shop_owner)
		var shop_panel := shop_manager.get("panel") as Control
		_expect(shop_panel != null and shop_panel.visible, "Interacting with rear shop owner opens the actual shop UI")

	if _failures > 0:
		push_error("Market dual-gate activity test failed: %d assertion(s)." % _failures)
		quit(1)
		return

	print("Market dual-gate activity passed: front shopping mission and rear clothing shop UI are independent.")
	quit(0)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	push_error(message)
