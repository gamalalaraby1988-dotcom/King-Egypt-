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


static func validate_drive_input(vehicle: Dictionary, peer_id: int, user_id: String, seat_id: String, sequence: int, last_sequence: int, throttle: Variant, brake: Variant, steering: Variant, now_usec: int, window_start_usec: int, window_count: int) -> Dictionary:
	if not can_drive(vehicle, peer_id, user_id, seat_id) or sequence <= last_sequence:
		return {"accepted": false}
	if not (throttle is float or throttle is int) or not (brake is bool) or not (steering is float or steering is int):
		return {"accepted": false}
	var safe_throttle := float(throttle)
	var safe_steering := float(steering)
	if not is_finite(safe_throttle) or not is_finite(safe_steering) or absf(safe_throttle) > 1.0 or absf(safe_steering) > 1.0:
		return {"accepted": false}
	var safe_window_start := window_start_usec
	var safe_count := window_count
	if now_usec - safe_window_start >= 1000000 or now_usec < safe_window_start:
		safe_window_start = now_usec
		safe_count = 0
	safe_count += 1
	if safe_count > 35:
		return {"accepted": false, "window_start_usec": safe_window_start, "window_count": safe_count}
	return {
		"accepted": true,
		"throttle": safe_throttle,
		"brake": brake,
		"steering": safe_steering,
		"window_start_usec": safe_window_start,
		"window_count": safe_count
	}
