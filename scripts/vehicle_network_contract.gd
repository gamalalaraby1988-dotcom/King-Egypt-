extends RefCounted
## Pure server-side authorization and reservation rules for shared player vehicles.
## Callers must derive is_owner from trusted server-loaded ownership, never client payloads.

const PASSENGER_SEATS := ["front_passenger", "rear_left", "rear_right"]
const ALL_SEATS := ["driver", "front_passenger", "rear_left", "rear_right"]
const MAX_INPUT_RATE := 35
const INPUT_WINDOW_USEC := 1000000
const MAX_SEQUENCE_GAP := 10000


static func validate_board_request(authenticated: bool, vehicle_exists: bool, same_instance: bool, within_range: bool, is_owner: bool, seat_id: String, seat_available: bool) -> Dictionary:
	if not authenticated:
		return {"accepted": false, "reason": "unauthenticated"}
	if not vehicle_exists:
		return {"accepted": false, "reason": "vehicle_unavailable"}
	if not same_instance:
		return {"accepted": false, "reason": "different_instance"}
	if not within_range:
		return {"accepted": false, "reason": "out_of_range"}
	if not ALL_SEATS.has(seat_id):
		return {"accepted": false, "reason": "invalid_seat"}
	if not is_owner and not PASSENGER_SEATS.has(seat_id):
		return {"accepted": false, "reason": "owner_only_seat"}
	if not seat_available:
		return {"accepted": false, "reason": "seat_occupied"}
	return {"accepted": true, "role": "owner" if is_owner else "passenger", "seat_id": seat_id}


static func can_drive(authenticated: bool, owner_user_id: String, requester_user_id: String, seat_id: String) -> bool:
	return authenticated and not owner_user_id.is_empty() and requester_user_id == owner_user_id and seat_id == "driver"


static func reserve_seat(reservations: Dictionary, peer_id: int, seat_id: String) -> bool:
	if peer_id <= 0 or not ALL_SEATS.has(seat_id) or reservations.has(seat_id):
		return false
	for reserved_peer in reservations.values():
		if int(reserved_peer) == peer_id:
			return false
	reservations[seat_id] = peer_id
	return true


static func release_peer_seats(reservations: Dictionary, peer_id: int) -> void:
	for seat_id in reservations.keys():
		if int(reservations[seat_id]) == peer_id:
			reservations.erase(seat_id)


static func validate_driver_input(authenticated: bool, owner_user_id: String, requester_user_id: String, seat_id: String, throttle: Variant, brake: Variant, steering: Variant, sequence: int, last_sequence: int, now_usec: int, window_start_usec: int, window_count: int) -> Dictionary:
	if not can_drive(authenticated, owner_user_id, requester_user_id, seat_id):
		return {"accepted": false, "reason": "driver_permission_denied"}
	if not _is_finite_number(throttle) or not _is_finite_number(brake) or not _is_finite_number(steering):
		return {"accepted": false, "reason": "non_finite"}
	var safe_throttle := float(throttle)
	var safe_brake := float(brake)
	var safe_steering := float(steering)
	if safe_throttle < 0.0 or safe_throttle > 1.0 or safe_brake < 0.0 or safe_brake > 1.0 or absf(safe_steering) > 1.0:
		return {"accepted": false, "reason": "out_of_bounds"}
	if sequence <= 0 or sequence <= last_sequence or sequence - last_sequence > MAX_SEQUENCE_GAP:
		return {"accepted": false, "reason": "invalid_sequence"}
	if now_usec < 0 or window_start_usec < 0 or window_count < 0 or now_usec < window_start_usec:
		return {"accepted": false, "reason": "invalid_rate_state"}
	var safe_window_start := window_start_usec
	var safe_count := window_count
	if now_usec - safe_window_start >= INPUT_WINDOW_USEC:
		safe_window_start = now_usec
		safe_count = 0
	if safe_count >= MAX_INPUT_RATE:
		return {"accepted": false, "reason": "rate_limited", "window_start_usec": safe_window_start, "window_count": safe_count}
	return {
		"accepted": true,
		"throttle": safe_throttle,
		"brake": safe_brake,
		"steering": safe_steering,
		"sequence": sequence,
		"window_start_usec": safe_window_start,
		"window_count": safe_count + 1
	}


static func _is_finite_number(value: Variant) -> bool:
	return (value is float or value is int) and is_finite(float(value))
