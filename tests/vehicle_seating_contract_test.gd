extends SceneTree

const REQUIRED_SEATS := ["driver", "front_passenger", "rear_left", "rear_right"]

func _initialize() -> void:
	call_deferred("_run_vehicle_seating_contract")

func _run_vehicle_seating_contract() -> void:
	var failures: Array[String] = []
	var packed := load("res://scenes/vehicle.tscn") as PackedScene
	if packed == null:
		push_error("Vehicle seating contract: could not load vehicle scene.")
		quit(1)
		return

	var vehicle := packed.instantiate() as CharacterBody3D
	if vehicle == null:
		push_error("Vehicle seating contract: scene root is not CharacterBody3D.")
		quit(1)
		return
	root.add_child(vehicle)

	var seat_markers := vehicle.get_node_or_null("SeatMarkers") as Node3D
	if seat_markers == null:
		failures.append("SeatMarkers node is missing.")
	else:
		var occupied_positions: Array[Vector3] = []
		for seat_id in REQUIRED_SEATS:
			var marker := seat_markers.get_node_or_null(seat_id) as Marker3D
			if marker == null:
				failures.append("Missing seat marker: %s." % seat_id)
				continue
			for previous_position in occupied_positions:
				if marker.position.distance_to(previous_position) < 0.1:
					failures.append("Seat marker overlaps another seat: %s." % seat_id)
			occupied_positions.append(marker.position)

		var seat_cushions := {
			"driver": "DriverSeatCushion",
			"front_passenger": "FrontPassengerSeatCushion",
			"rear_left": "RearLeftSeatCushion",
			"rear_right": "RearRightSeatCushion"
		}
		for seat_id in REQUIRED_SEATS:
			var marker := seat_markers.get_node_or_null(seat_id) as Marker3D
			var cushion := vehicle.get_node_or_null(seat_cushions[seat_id]) as MeshInstance3D
			if marker == null or cushion == null or cushion.mesh == null:
				continue
			var cushion_top := cushion.position.y + cushion.mesh.get_aabb().size.y * cushion.scale.y * 0.5
			if absf(marker.position.y - cushion_top) > 0.03:
				failures.append("Seat marker %s is not aligned with its cushion top." % seat_id)

	for mesh_name in ["DriverSeatCushion", "FrontPassengerSeatCushion", "RearLeftSeatCushion", "RearRightSeatCushion"]:
		if vehicle.get_node_or_null(mesh_name) == null:
			failures.append("Missing seat cushion mesh: %s." % mesh_name)

	for mesh_name in ["FrontPassengerSeatBack", "RearLeftSeatBack", "RearRightSeatBack"]:
		if vehicle.get_node_or_null(mesh_name) == null:
			failures.append("Missing passenger seat back: %s." % mesh_name)

	if not vehicle.has_method("set_drive") or not vehicle.has_method("set_brake") or not vehicle.has_method("set_reverse") or not vehicle.has_method("set_steering"):
		failures.append("Vehicle controller is missing one or more driving controls.")
	else:
		vehicle.call("set_drive", true)
		vehicle.call("set_reverse", true)
		vehicle.call("set_steering", 0.5)
		if not bool(vehicle.get("drive_pressed")) or not bool(vehicle.get("reverse_requested")):
			failures.append("Drive/reverse control state did not update.")
		if absf(float(vehicle.get("steering_input")) - 0.5) > 0.001:
			failures.append("Steering input did not update.")
		vehicle.call("set_brake", true)
		if not bool(vehicle.get("brake_pressed")) or bool(vehicle.get("reverse_requested")):
			failures.append("Brake must engage and cancel reverse.")
		vehicle.call("set_drive", false)
		if bool(vehicle.get("drive_pressed")) or bool(vehicle.get("reverse_requested")):
			failures.append("Releasing drive must clear drive/reverse state.")

	vehicle.queue_free()
	if failures.is_empty():
		print("VEHICLE_SEATING_CONTRACT_RESULT seats=4 controls=passenger_safe status=passed")
		quit(0)
	else:
		for failure in failures:
			push_error("Vehicle seating contract: " + failure)
		push_error("Vehicle seating contract failed: %d assertion(s)." % failures.size())
		quit(1)
