extends SceneTree
## CI contract: owner-only driving, friend passenger access, and exclusive seat claims.

const CONTRACT = preload("res://scripts/vehicle_network_contract.gd")


func _initialize() -> void:
	var failures: Array[String] = []
	var owner_driver := CONTRACT.validate_board_request(true, true, true, true, true, "driver", true)
	if not bool(owner_driver.get("accepted", false)):
		failures.append("Authenticated owner should be allowed to board the driver seat.")
	var owner_passenger := CONTRACT.validate_board_request(true, true, true, true, true, "front_passenger", true)
	if not bool(owner_passenger.get("accepted", false)):
		failures.append("Owner must be allowed to enter a passenger seat before promoting to driver.")
	var friend_passenger := CONTRACT.validate_board_request(true, true, true, true, false, "rear_left", true)
	if not bool(friend_passenger.get("accepted", false)) or str(friend_passenger.get("role", "")) != "passenger":
		failures.append("Friend should be allowed to board an available passenger seat.")
	if bool(CONTRACT.validate_board_request(true, true, true, true, false, "driver", true).get("accepted", false)):
		failures.append("A non-owner must never board the driver seat.")
	if bool(CONTRACT.validate_board_request(false, true, true, true, true, "driver", true).get("accepted", false)):
		failures.append("Unauthenticated peers must not board vehicles.")
	if bool(CONTRACT.validate_board_request(true, true, false, true, false, "front_passenger", true).get("accepted", false)):
		failures.append("Players from another city instance must not board this vehicle.")
	if bool(CONTRACT.validate_board_request(true, true, true, false, false, "front_passenger", true).get("accepted", false)):
		failures.append("Players outside boarding range must be rejected.")
	if bool(CONTRACT.validate_board_request(true, true, true, true, false, "front_passenger", false).get("accepted", false)):
		failures.append("An occupied seat must not be assigned twice.")

	if not CONTRACT.can_drive(true, "owner-1", "owner-1", "driver"):
		failures.append("Authenticated owner in driver seat should be allowed to drive.")
	if CONTRACT.can_drive(true, "owner-1", "friend-2", "driver"):
		failures.append("Friend must not drive another player's car.")
	if CONTRACT.can_drive(true, "owner-1", "owner-1", "front_passenger"):
		failures.append("Owner must occupy the driver seat before sending driving input.")

	var reservations := {}
	if not CONTRACT.reserve_seat(reservations, 10, "front_passenger"):
		failures.append("First passenger reservation should succeed.")
	if CONTRACT.reserve_seat(reservations, 11, "front_passenger"):
		failures.append("Two peers must not reserve the same seat.")
	if CONTRACT.reserve_seat(reservations, 10, "rear_left"):
		failures.append("One peer must not reserve two seats in the same vehicle.")
	CONTRACT.release_peer_seats(reservations, 10)
	if not reservations.is_empty():
		failures.append("Disconnect/exit must release all seats held by that peer.")
	if not CONTRACT.reserve_seat(reservations, 11, "front_passenger"):
		failures.append("A released seat should become available.")

	var valid_input := CONTRACT.validate_driver_input(true, "owner-1", "owner-1", "driver", 1.0, 0.0, -0.5, 1, 0, 1000000, 0, 0)
	if not bool(valid_input.get("accepted", false)):
		failures.append("Valid bounded owner driving input should be accepted.")
	if bool(CONTRACT.validate_driver_input(true, "owner-1", "friend-2", "driver", 1.0, 0.0, 0.0, 2, 1, 1100000, 1000000, 0).get("accepted", false)):
		failures.append("Friend driving input must be rejected even when controls are otherwise valid.")
	if bool(CONTRACT.validate_driver_input(true, "owner-1", "owner-1", "driver", 1.1, 0.0, 0.0, 2, 1, 1100000, 1000000, 0).get("accepted", false)):
		failures.append("Throttle above 1.0 must be rejected.")
	if bool(CONTRACT.validate_driver_input(true, "owner-1", "owner-1", "driver", 0.0, 0.0, 0.0, 1, 1, 1100000, 1000000, 0).get("accepted", false)):
		failures.append("Replayed driving input sequences must be rejected.")
	if bool(CONTRACT.validate_driver_input(true, "owner-1", "owner-1", "driver", 0.0, 0.0, 0.0, 2, 1, 1100000, 1000000, 35).get("accepted", false)):
		failures.append("Driving input above the per-second rate limit must be rejected.")

	if not failures.is_empty():
		for failure in failures:
			push_error("Vehicle network contract: " + failure)
		quit(1)
		return
	print("VEHICLE_NETWORK_CONTRACT_RESULT owner_driver_only=true friend_passengers_only=true seat_reservations=exclusive status=passed")
	quit(0)
