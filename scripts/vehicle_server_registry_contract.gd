extends RefCounted
## Pure authorization rules for shared vehicle ownership and seat reservations.

const SEAT_IDS := ["driver", "front_passenger", "rear_left", "rear_right"]

static func can_spawn(ownership_ready: bool, owned_vehicle_ids: Array, vehicle_id: String) -> bool:
	return ownership_ready and not vehicle_id.is_empty() and owned_vehicle_ids.has(vehicle_id)

static func can_reserve_seat(vehicle: Dictionary, peer_id: int, user_id: String, seat_id: String) -> bool:
	if peer_id <= 0 or user_id.is_empty() or not SEAT_IDS.has(seat_id):
		return false
	if str(vehicle.get("owner_user_id", "")) == "" or not (vehicle.get("seats", {}) is Dictionary):
		return false
	var seats: Dictionary = vehicle.get("seats", {})
	if seats.has(seat_id):
		return int(seats[seat_id]) == peer_id
	if seat_id == "driver":
		return int(vehicle.get("owner_peer_id", 0)) == peer_id and str(vehicle.get("owner_user_id", "")) == user_id
	return true

static func can_drive(vehicle: Dictionary, peer_id: int, user_id: String, seat_id: String) -> bool:
	var seats: Dictionary = vehicle.get("seats", {})
	return seat_id == "driver" and int(vehicle.get("owner_peer_id", 0)) == peer_id and str(vehicle.get("owner_user_id", "")) == user_id and int(seats.get("driver", 0)) == peer_id
