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
	if Contract.can_reserve_seat(vehicle, 21, "other-user", "front_passenger") and vehicle["seats"].has("front_passenger"):
		failures.append("An occupied passenger seat must not be reservable twice.")
	if Contract.can_reserve_seat(vehicle, 20, "friend-user", "driver"):
		failures.append("A friend must never reserve the owner-only driver seat.")
	if not Contract.can_drive(vehicle, 10, "owner-user", "driver"):
		failures.append("The owner in the driver seat should be authorized to drive.")
	if Contract.can_drive(vehicle, 20, "friend-user", "front_passenger"):
		failures.append("A passenger must never be authorized to drive.")
	if Contract.can_drive(vehicle, 20, "owner-user", "driver"):
		failures.append("A different peer must not impersonate the owner.")
	if failures.is_empty():
		print("SHARED_VEHICLE_SERVER_REGISTRY_CONTRACT_RESULT status=passed")
		quit(0)
	else:
		for failure in failures:
			push_error(failure)
		quit(1)
