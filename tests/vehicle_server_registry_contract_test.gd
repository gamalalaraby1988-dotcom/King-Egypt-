extends SceneTree

const Contract = preload("res://scripts/vehicle_server_registry_contract.gd")

func _initialize() -> void:
	var failures: Array[String] = []
	var vehicle := {
		"owner_peer_id": 10,
		"owner_user_id": "owner-user",
		"seats": {"driver": 10}
	}
	if not Contract.can_spawn(true, ["toyota_corolla"], "toyota_corolla"):
		failures.append("Authoritative owner inventory should permit an owned vehicle.")
	if Contract.can_spawn(false, ["toyota_corolla"], "toyota_corolla"):
		failures.append("Vehicle spawn must fail until authoritative ownership is ready.")
	if Contract.can_spawn(true, ["toyota_corolla"], "rolls_royce_phantom"):
		failures.append("Client must not spawn a vehicle absent from authoritative inventory.")
	if not Contract.can_reserve_seat(vehicle, 20, "friend-user", "front_passenger"):
		failures.append("A friend should be able to reserve an available passenger seat.")
	vehicle["seats"]["front_passenger"] = 20
	if Contract.can_reserve_seat(vehicle, 21, "other-user", "front_passenger"):
		failures.append("An occupied passenger seat must not be reservable twice.")
	if Contract.can_reserve_seat(vehicle, 20, "friend-user", "driver"):
		failures.append("A friend must never reserve the owner-only driver seat.")
	if not Contract.can_drive(vehicle, 10, "owner-user", "driver"):
		failures.append("The owner in the driver seat should be authorized to drive.")
	if Contract.can_drive(vehicle, 20, "friend-user", "front_passenger"):
		failures.append("A passenger must never be authorized to drive.")
	if Contract.can_drive(vehicle, 20, "owner-user", "driver"):
		failures.append("A different peer must not impersonate the owner.")
	var valid_drive := Contract.validate_drive_input(vehicle, 10, "owner-user", "driver", 2, 1, 0.8, false, -0.4, 1000000, 1000000, 0)
	if not bool(valid_drive.get("accepted", false)):
		failures.append("Owner driver input should pass server validation.")
	var passenger_drive := Contract.validate_drive_input(vehicle, 20, "friend-user", "front_passenger", 2, 1, 1.0, false, 0.0, 1000000, 1000000, 0)
	if bool(passenger_drive.get("accepted", false)):
		failures.append("Passenger input must never authorize driving.")
	var replayed_drive := Contract.validate_drive_input(vehicle, 10, "owner-user", "driver", 1, 1, 1.0, false, 0.0, 1000000, 1000000, 0)
	if bool(replayed_drive.get("accepted", false)):
		failures.append("Replayed or out-of-order driving input must be rejected.")
	var invalid_drive := Contract.validate_drive_input(vehicle, 10, "owner-user", "driver", 3, 2, 1.5, false, 0.0, 1000000, 1000000, 0)
	if bool(invalid_drive.get("accepted", false)):
		failures.append("Out-of-range throttle must be rejected.")
	var rate_limited_drive := Contract.validate_drive_input(vehicle, 10, "owner-user", "driver", 40, 2, 1.0, false, 0.0, 1500000, 1000000, 35)
	if bool(rate_limited_drive.get("accepted", false)):
		failures.append("Driving input rate must be capped at 35 updates per second.")
	if failures.is_empty():
		print("SHARED_VEHICLE_SERVER_REGISTRY_CONTRACT_RESULT status=passed")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
