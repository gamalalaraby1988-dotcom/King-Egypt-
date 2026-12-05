extends SceneTree

var _failures := 0

func _initialize() -> void:
	call_deferred("_run_dual_gate_building_access_test")


func _run_dual_gate_building_access_test() -> void:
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

	var checked_buildings := 0
	var checked_rear_roads := 0
	for building in layout.get_children():
		if not building.has_meta("dual_gate_building_id"):
			continue
		checked_buildings += 1
		var building_id := str(building.get_meta("dual_gate_building_id"))
		_expect(building.get_node_or_null("Entrance") != null, "%s keeps its front entrance" % building_id)
		_expect(building.get_node_or_null("RearEntrance") != null, "%s has a rear entrance" % building_id)
		_expect(building.get_node_or_null("FrontActivityEntranceAnchor") != null, "%s has a front activity anchor" % building_id)
		_expect(building.get_node_or_null("RearActivityEntranceAnchor") != null, "%s has a rear activity anchor" % building_id)

		var shell := building.get_node_or_null("BuildingCollisionShell")
		_expect(shell != null, "%s has a collision shell" % building_id)
		if shell != null:
			_expect(shell.get_node_or_null("BackLeftWall") != null, "%s rear-left wall preserves the doorway opening" % building_id)
			_expect(shell.get_node_or_null("BackRightWall") != null, "%s rear-right wall preserves the doorway opening" % building_id)
			_expect(shell.get_node_or_null("BackDoorLintel") != null, "%s rear doorway has a collision lintel" % building_id)
			_expect(shell.get_node_or_null("BackWall") == null, "%s has no solid wall across the rear doorway" % building_id)

		var junction_id := ""
		match building_id:
			"apartment_palace_1":
				junction_id = "apartment_palace_1_front"
			"royal_yacht_club":
				junction_id = "royal_yacht_club_front"
			"adventure_center":
				junction_id = "adventure_center_front"
		if junction_id.is_empty():
			_expect(layout.get_node_or_null("DualGateAccess_%s_FrontAsphalt" % building_id) != null, "%s front approach road exists" % building_id)
		else:
			var shared_patch := scene.get_node_or_null("CityRoadJunction_" + junction_id) as MeshInstance3D
			_expect(shared_patch != null and shared_patch.is_in_group("city_road_junction_patches"), "%s front approach is consolidated into a shared ring-road junction" % building_id)
		if building_id == "adventure_center":
			_expect(str(building.get_meta("rear_access_mode", "")) == "shared_fuel_forecourt", "Adventure centre reuses the adjacent paved fuel forecourt")
		else:
			_expect(layout.get_node_or_null("DualGateAccess_%s_RearAsphalt" % building_id) != null, "%s rear approach road exists" % building_id)
			checked_rear_roads += 1

	_expect(checked_buildings == 26, "All 26 existing district buildings use the dual-entrance generator")
	_expect(checked_rear_roads == 25, "25 rear asphalt approaches are added; one rear gate reuses the existing fuel forecourt")

	if _failures > 0:
		push_error("Dual-gate building access test failed: %d assertion(s)." % _failures)
		quit(1)
		return

	print("Dual-gate building access passed: 26 existing buildings retain their front entrance and gain a rear activity entrance.")
	quit(0)


func _expect(condition: bool, message: String) -> void:
	if condition:
		return
	_failures += 1
	push_error(message)
