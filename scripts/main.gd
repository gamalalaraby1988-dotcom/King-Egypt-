extends Node3D

const ProfileConfigStore = preload("res://scripts/profile_config_store.gd")
const RemotePlayerVisual = preload("res://scripts/remote_player_visual.gd")

@export var city_half_size: int = 3
@export var block_spacing: float = 24.0

var interior_root: Node3D = null
var interior_player: CharacterBody3D = null
var interior_return_transform: Transform3D
var interior_palace_room: Node3D = null
var interior_palace_room_id := ""
var palace_hub_return_transform: Transform3D
var interior_loading_layer: CanvasLayer
var interior_loading_label: Label
var interior_loading_progress: ProgressBar
var interior_loading_tween: Tween
var interior_exit_button: Button
var palace_navigation_layer: CanvasLayer
var palace_navigation_button: Button
var palace_navigation_popup: PopupMenu
var interior_transition_busy := false
var interior_loading_message_key := "interior_loading"
var interior_hidden_world_states: Dictionary = {}
var city_vehicle: CharacterBody3D = null
var vehicle_interaction_button: Button = null
var vehicle_exit_button: Button = null
var vehicle_summon_button: Button = null
var scooter_toggle_button: Button = null
var city_scooter: CharacterBody3D = null
var scooter_occupied := false
var city_jet_ski: CharacterBody3D = null
var jet_ski_occupied := false
var _jet_ski_unmount_pending := false
var _jet_ski_saved_collision_layer := 1
var _jet_ski_saved_collision_mask := 1
const JET_SKI_LAUNCH_POSITION := Vector3(0.0, 0.34, -514.0)
const JET_SKI_BOARDING_RADIUS := 8.0
var _scooter_saved_collision_layer := 1
var _scooter_saved_collision_mask := 1
var vehicle_occupied := false
var _vehicle_current_seat_id := ""
var _vehicle_local_seat_reservations: Dictionary = {}
var _vehicle_key_was_down := false
var _player_saved_collision_layer := 1
var _player_saved_collision_mask := 1
var _last_safe_player_position := Vector3(0.0, 1.0, -42.0)
var _initial_player_spawn_position := Vector3(0.0, 1.0, -42.0)
var _initial_player_spawn_captured := false
var _remote_player_views: Dictionary = {}
var _shared_vehicle_views: Dictionary = {}
var _online_shared_vehicle_key := ""
var _online_shared_vehicle_seat := ""
var _online_vehicle_request_pending := false
var _online_driver_promotion_pending := false
var _city_matchmaking_request: HTTPRequest
var _pending_city_reservation_id := ""
const PLAYER_RECOVERY_FALL_LIMIT := -3.0
const CITY_SAFE_X_LIMIT := 280.0
const CITY_SAFE_Z_MIN := -850.0
const CITY_SAFE_Z_MAX := 600.0
const INTERIOR_WORLD_POSITION := Vector3(1000.0, 0.0, 1000.0)

func _ready() -> void:
	if AuthoritativeGameServer.is_dedicated_server_requested():
		_create_ground()
		_create_city()
		_create_circular_city_transport_network()
		_create_approved_city_layout()
		_build_approved_road_junctions()
		_build_connected_access_chains()
		_create_city_signage()
		var local_player := get_node_or_null("Player")
		if is_instance_valid(local_player):
			remove_child(local_player)
			local_player.queue_free()
		_create_interactive_buildings()
		_create_desert_camp()
		_create_pyramids_area()
		return
	_create_ground()
	_create_city()
	_create_circular_city_transport_network()
	_create_approved_city_layout()
	_build_approved_road_junctions()
	_build_connected_access_chains()
	_create_city_signage()
	_create_mobile_hud()
	var initial_player := get_node_or_null("Player") as CharacterBody3D
	if is_instance_valid(initial_player):
		_last_safe_player_position = initial_player.global_position
		_initial_player_spawn_position = initial_player.global_position
		_initial_player_spawn_captured = true
	var key_light := get_node_or_null("DirectionalLight3D")
	if key_light:
		key_light.add_to_group("quality_shadow_light")
	_create_interactive_buildings()
	_create_desert_camp()
	_create_pyramids_area()
	_create_city_npc_population()
	_create_navigation_destinations()
	_create_interior_transition_ui()
	_create_palace_navigation_ui()
	_create_player_vehicle()
	_create_mode_selection_ui()
	_create_founder_update_panel()
	GameModeManager.status_changed.connect(_on_mode_status_changed)
	GameModeManager.online_connected.connect(_on_mode_connected)
	AuthoritativeGameServer.authentication_completed.connect(_on_player_server_authenticated)
	AuthoritativeGameServer.remote_players_received.connect(_on_remote_players_received)
	AuthoritativeGameServer.shared_vehicles_received.connect(_on_shared_vehicles_received)
	AuthoritativeGameServer.shared_vehicle_request_result.connect(_on_shared_vehicle_request_result_received)
	AuthoritativeGameServer.jet_ski_mount_result_received.connect(_on_jet_ski_mount_result_received)
	AuthoritativeGameServer.jet_ski_unmount_result_received.connect(_on_jet_ski_unmount_result_received)
	AuthoritativeGameServer.jet_ski_authoritative_state_received.connect(_on_jet_ski_authoritative_state_received)
	GameModeManager.online_disconnected.connect(_on_mode_disconnected)


func _build_approved_road_junctions() -> void:
	# Merge the three approved front approaches into their circular roads.
	# Build and validate every union before removing any source mesh/collision.
	var network := get_node_or_null("CircularCityTransportNetwork") as Node3D
	var layout := get_node_or_null("ApprovedCityLayout") as Node3D
	if network == null or layout == null:
		push_error("Road junction builder requires both the circular network and approved city layout.")
		return
	var junction_specs := [
		{
			"id": "apartment_palace_1_front",
			"access": "DualGateAccess_apartment_palace_1_FrontAsphalt",
			"ring_segments": ["RoyalCircularRoad_R1_S12"]
		},
		{
			"id": "royal_yacht_club_front",
			"access": "DualGateAccess_royal_yacht_club_FrontAsphalt",
			"ring_segments": ["RoyalCircularRoad_R2_S4", "RoyalCircularRoad_R2_S5"]
		},
		{
			"id": "adventure_center_front",
			"access": "DualGateAccess_adventure_center_FrontAsphalt",
			"ring_segments": ["RoyalCircularRoad_R2_S12", "RoyalCircularRoad_R2_S13"]
		},
		{
			"id": "fuel_station_access",
			"access": "FuelStationAccessSpur",
			"ring_segments": ["RoyalCircularRoad_R2_S14"],
			"finish": Vector3(-183.52, 0.12, 57.00)
		}
	]
	for spec in junction_specs:
		var access := layout.get_node_or_null(str(spec["access"])) as MeshInstance3D
		if access == null:
			push_error("Road junction source approach is missing: " + str(spec["access"]))
			continue
		var start: Vector3 = access.get_meta("access_road_start")
		var width := float(access.get_meta("access_road_width_m"))
		var finish: Vector3
		if spec.has("finish"):
			finish = spec["finish"]
		else:
			var target_z := -55.0 + sqrt(pow(175.0 if str(spec["id"]) == "apartment_palace_1_front" else 215.0, 2.0) - pow(start.x, 2.0))
			finish = Vector3(start.x, 0.12, target_z)
		var delta := finish - start
		if delta.length() <= 0.1:
			push_error("Road junction approach has invalid extension length: " + str(spec["id"]))
			continue
		var merged: Array[PackedVector2Array] = []
		var source_ring_meshes: Array[MeshInstance3D] = []
		var source_ring_bodies: Array[Node] = []
		var source_valid := true
		for ring_name_variant in spec["ring_segments"]:
			var ring_name := str(ring_name_variant)
			var ring_mesh := network.get_node_or_null(ring_name) as MeshInstance3D
			var ring_body := network.get_node_or_null(ring_name + "Collision")
			if ring_mesh == null or ring_body == null or not (ring_mesh.mesh is BoxMesh):
				source_valid = false
				push_error("Road junction ring source is incomplete: " + ring_name)
				break
			var ring_box := ring_mesh.mesh as BoxMesh
			var ring_polygon := _road_rectangle_polygon(
				Vector2(ring_mesh.global_position.x, ring_mesh.global_position.z),
				ring_box.size.x, ring_box.size.z, ring_mesh.global_rotation.y
			)
			if merged.is_empty():
				merged.append(ring_polygon)
			else:
				var combined: Array[PackedVector2Array] = Geometry2D.merge_polygons(merged[0], ring_polygon)
				if combined.size() != 1:
					source_valid = false
					push_error("Adjacent circular road segments did not form one continuous polygon: " + str(spec["id"]))
					break
				merged = combined
			source_ring_meshes.append(ring_mesh)
			source_ring_bodies.append(ring_body)
		if not source_valid or merged.size() != 1:
			continue
		var access_polygon := _road_rectangle_polygon(
			Vector2((start.x + finish.x) * 0.5, (start.z + finish.z) * 0.5),
			width, delta.length(), atan2(delta.x, delta.z)
		)
		var final_union: Array[PackedVector2Array] = Geometry2D.merge_polygons(merged[0], access_polygon)
		if final_union.size() != 1 or Geometry2D.triangulate_polygon(final_union[0]).is_empty():
			push_error("Road junction union is not a single triangulatable surface: " + str(spec["id"]))
			continue
		var patch := _create_road_junction_surface(str(spec["id"]), final_union[0], 0.12)
		if patch == null:
			push_error("Road junction surface/collision creation failed: " + str(spec["id"]))
			continue
		# Only after the merged surface and collision exist do we remove source boxes.
		access.free()
		var access_body := layout.get_node_or_null(str(spec["access"]) + "WalkCollision")
		if access_body != null:
			access_body.free()
		for index in range(source_ring_meshes.size()):
			source_ring_meshes[index].free()
			source_ring_bodies[index].free()
		print("Built shared road junction: %s" % str(spec["id"]))



func _build_connected_access_chains() -> void:
	var layout := get_node_or_null("ApprovedCityLayout") as Node3D
	if layout == null:
		push_error("Connected access-chain builder requires ApprovedCityLayout.")
		return
	var chains := [
		{"id": "police_access_chain", "segments": ["PoliceServiceAccess", "PoliceEntranceTurn", "PoliceFrontWalk"]},
		{"id": "courthouse_access_chain", "segments": ["CourthouseServiceAccess", "CourthouseEntranceTurn", "CourthouseFrontWalk"]},
		{"id": "fire_access_chain", "segments": ["FireServiceAccess", "FireEntranceTurn", "FireFrontWalk"]},
		{"id": "train_access_chain", "segments": ["TrainServiceAccess", "TrainEntranceTurn", "TrainFrontWalk"]}
	]
	for chain in chains:
		var merged: Array[PackedVector2Array] = []
		var source_meshes: Array[MeshInstance3D] = []
		var source_bodies: Array[Node] = []
		var valid := true
		for segment_name_variant in chain["segments"]:
			var segment_name := str(segment_name_variant)
			var road := layout.get_node_or_null(segment_name) as MeshInstance3D
			var body := layout.get_node_or_null(segment_name + "WalkCollision")
			if road == null or body == null or not (road.mesh is BoxMesh):
				valid = false
				push_error("Connected access chain source missing: " + segment_name)
				break
			var road_box := road.mesh as BoxMesh
			var road_polygon := _road_rectangle_polygon(Vector2(road.global_position.x, road.global_position.z), road_box.size.x, road_box.size.z, road.global_rotation.y)
			if merged.is_empty():
				merged.append(road_polygon)
			else:
				var combined := Geometry2D.merge_polygons(merged[0], road_polygon)
				if combined.size() != 1:
					valid = false
					push_error("Access chain does not form one continuous polygon: " + str(chain["id"]))
					break
				merged = combined
			source_meshes.append(road)
			source_bodies.append(body)
		if not valid or merged.size() != 1 or Geometry2D.triangulate_polygon(merged[0]).is_empty():
			continue
		var patch := _create_road_junction_surface(str(chain["id"]), merged[0], 0.12)
		if patch == null:
			push_error("Could not create shared access-chain surface: " + str(chain["id"]))
			continue
		patch.set_meta("junction_kind", "local_access_chain")
		for index in range(source_meshes.size()):
			source_meshes[index].free()
			source_bodies[index].free()
		print("Built shared access chain: %s" % str(chain["id"]))


func _road_rectangle_polygon(center: Vector2, width: float, length: float, yaw: float) -> PackedVector2Array:
	var axis_x := Vector2(cos(yaw), -sin(yaw))
	var axis_z := Vector2(sin(yaw), cos(yaw))
	var half_x := axis_x * width * 0.5
	var half_z := axis_z * length * 0.5
	return PackedVector2Array([
		center - half_x - half_z,
		center + half_x - half_z,
		center + half_x + half_z,
		center - half_x + half_z
	])


func _create_road_junction_surface(junction_id: String, polygon: PackedVector2Array, surface_y: float) -> MeshInstance3D:
	var indices := Geometry2D.triangulate_polygon(polygon)
	if indices.is_empty() or indices.size() % 3 != 0:
		return null
	var signed_area := 0.0
	for index in range(polygon.size()):
		var a := polygon[index]
		var b := polygon[(index + 1) % polygon.size()]
		signed_area += a.x * b.y - b.x * a.y
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var faces := PackedVector3Array()
	for index in range(0, indices.size(), 3):
		var p0 := polygon[indices[index]]
		var p1 := polygon[indices[index + 1]]
		var p2 := polygon[indices[index + 2]]
		if signed_area > 0.0:
			var swap_point := p1
			p1 = p2
			p2 = swap_point
		var v0 := Vector3(p0.x, surface_y, p0.y)
		var v1 := Vector3(p1.x, surface_y, p1.y)
		var v2 := Vector3(p2.x, surface_y, p2.y)
		surface.add_vertex(v0)
		surface.add_vertex(v1)
		surface.add_vertex(v2)
		faces.append(v0)
		faces.append(v1)
		faces.append(v2)
	surface.generate_normals()
	var road_mesh := surface.commit()
	if road_mesh == null or faces.is_empty():
		return null
	var patch := MeshInstance3D.new()
	patch.name = "CityRoadJunction_" + junction_id
	patch.mesh = road_mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.105, 0.12, 0.14)
	material.roughness = 0.82
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	patch.material_override = material
	patch.add_to_group("city_world_geometry")
	patch.add_to_group("city_road_junction_patches")
	patch.set_meta("junction_id", junction_id)
	patch.set_meta("junction_surface_y", surface_y)
	add_child(patch)
	var body := StaticBody3D.new()
	body.name = patch.name + "Collision"
	body.add_to_group("city_world_geometry")
	var collision := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	patch.set_meta("collision_node", body.name)
	return patch


func _create_city_npc_population() -> void:
	# NPC citizens are client-side ambience; dedicated servers do not simulate them.
	var population_script := load("res://scripts/city_npc_population.gd") as Script
	if population_script == null:
		push_warning("تعذر تحميل نظام الشخصيات الافتراضية للمدينة.")
		return
	var population := Node3D.new()
	population.name = "CityNPCPopulation"
	population.set_script(population_script)
	add_child(population)


func _create_circular_city_transport_network() -> void:
	var network_script := load("res://scripts/circular_city_transport_network.gd") as Script
	if network_script == null:
		push_warning("تعذر تحميل شبكة الطرق الدائرية والطريق الملكي المرتفع.")
		return
	var network := Node3D.new()
	network.name = "CircularCityTransportNetwork"
	network.set_script(network_script)
	add_child(network)


func _create_approved_city_layout() -> void:
	var layout_script := load("res://scripts/approved_city_layout.gd") as Script
	if layout_script == null:
		push_warning("تعذر تحميل تخطيط المدينة المعتمد.")
		return
	var layout := Node3D.new()
	layout.name = "ApprovedCityLayout"
	layout.set_script(layout_script)
	add_child(layout)
	DevelopmentManager.register_city_layout(layout)


func _process(_delta: float) -> void:
	# One door button handles both building exits and car dismounting.
	if is_instance_valid(interior_exit_button):
		interior_exit_button.visible = vehicle_occupied or (is_instance_valid(interior_root) and not interior_transition_busy)
	if GameModeManager.is_online_ready():
		var online_player := get_node_or_null("Player") as CharacterBody3D
		var near_jet_ski_gate := is_instance_valid(online_player) and online_player.global_position.distance_to(JET_SKI_LAUNCH_POSITION) <= JET_SKI_BOARDING_RADIUS
		if is_instance_valid(vehicle_interaction_button):
			vehicle_interaction_button.visible = jet_ski_occupied or (near_jet_ski_gate and not vehicle_occupied and not scooter_occupied)
			vehicle_interaction_button.text = "🚪↗" if jet_ski_occupied else "🏄"
			vehicle_interaction_button.tooltip_text = "النزول من الجت سكي" if jet_ski_occupied and CityLanguage.get_language() == "ar" else ("Exit jet ski" if jet_ski_occupied else ("ركوب الجت سكي الملكية" if CityLanguage.get_language() == "ar" else "Ride royal jet ski"))
		if jet_ski_occupied or near_jet_ski_gate:
			pass
		elif vehicle_occupied:
			_update_online_vehicle_controls()
		else:
			_update_online_vehicle_proximity_controls()
		if is_instance_valid(vehicle_summon_button):
			vehicle_summon_button.visible = false
		if is_instance_valid(vehicle_exit_button):
			vehicle_exit_button.visible = false
		if is_instance_valid(scooter_toggle_button):
			scooter_toggle_button.visible = false
		return
	_guard_player_safety()
	# السيارة تظل خارج المباني؛ السكوتر متاح داخلها حسب نظام الحركة المعتمد.
	if interior_transition_busy or is_instance_valid(interior_root):
		if is_instance_valid(vehicle_interaction_button):
			# Scooter dismount is handled only by the foot button.
			vehicle_interaction_button.visible = false
		if is_instance_valid(vehicle_summon_button):
			vehicle_summon_button.visible = false
		if is_instance_valid(vehicle_exit_button):
			vehicle_exit_button.visible = false
		if is_instance_valid(scooter_toggle_button):
			scooter_toggle_button.visible = not interior_transition_busy
			scooter_toggle_button.text = "👣" if scooter_occupied else "🛴"
			scooter_toggle_button.tooltip_text = ("النزول من السكوتر" if CityLanguage.get_language() == "ar" else "Dismount scooter") if scooter_occupied else ("استدعاء السكوتر الكهربائي" if CityLanguage.get_language() == "ar" else "Call electric scooter")
		return
	if vehicle_occupied and (not is_instance_valid(city_vehicle) or not is_instance_valid(get_node_or_null("Player"))):
		_recover_vehicle_occupancy()
	if scooter_occupied and (not is_instance_valid(city_scooter) or not is_instance_valid(city_scooter.get_node_or_null("Player"))):
		_recover_scooter_occupancy()
	if jet_ski_occupied and (not is_instance_valid(city_jet_ski) or not is_instance_valid(city_jet_ski.get_node_or_null("Player"))):
		_recover_jet_ski_occupancy()
	var player := get_node_or_null("Player") as CharacterBody3D
	if vehicle_occupied:
		_sync_vehicle_occupant_pose()
		_try_promote_vehicle_passenger_to_driver()
	var player_needs_exit: bool = is_instance_valid(player) and (player.get("sitting") == true or player.get("animal_riding") == true)
	if vehicle_occupied or scooter_occupied or jet_ski_occupied or player_needs_exit:
		if is_instance_valid(vehicle_interaction_button):
			# The scooter's foot button is its sole dismount control.
			vehicle_interaction_button.visible = not scooter_occupied
			if jet_ski_occupied:
				vehicle_interaction_button.text = "🚪↗"
				vehicle_interaction_button.tooltip_text = "النزول من الجت سكي" if CityLanguage.get_language() == "ar" else "Exit jet ski"
			elif vehicle_occupied:
				vehicle_interaction_button.text = "🦶\n▰"
				vehicle_interaction_button.add_theme_font_size_override("font_size", 20)
				vehicle_interaction_button.tooltip_text = ""
			else:
				vehicle_interaction_button.text = "🚪↗"
				vehicle_interaction_button.tooltip_text = "الخروج" if CityLanguage.get_language() == "ar" else "Exit"
		if is_instance_valid(vehicle_exit_button):
			vehicle_exit_button.visible = vehicle_occupied
		if is_instance_valid(vehicle_summon_button):
			vehicle_summon_button.visible = false
		if is_instance_valid(scooter_toggle_button):
			scooter_toggle_button.visible = scooter_occupied
			if scooter_occupied:
				scooter_toggle_button.text = "👣"
				scooter_toggle_button.tooltip_text = "النزول من السكوتر" if CityLanguage.get_language() == "ar" else "Dismount scooter"
		return
	# زر الباب مخصص للخروج فقط؛ ركوب المركبات يتم من زر التفاعل الموحد داخل MissionManager.
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.visible = false
	if is_instance_valid(vehicle_exit_button):
		vehicle_exit_button.visible = false
	if is_instance_valid(vehicle_summon_button):
		vehicle_summon_button.visible = true
		vehicle_summon_button.text = "🚗"
		vehicle_summon_button.tooltip_text = "إحضار السيارة" if CityLanguage.get_language() == "ar" else "Call vehicle"
	if is_instance_valid(scooter_toggle_button):
		# السكوتر متاح داخل المباني وخارجها.
		scooter_toggle_button.visible = true
		scooter_toggle_button.text = "👣" if is_instance_valid(city_scooter) else "🛴"
		scooter_toggle_button.tooltip_text = ("النزول من السكوتر" if CityLanguage.get_language() == "ar" else "Dismount scooter") if is_instance_valid(city_scooter) else ("استدعاء السكوتر الكهربائي" if CityLanguage.get_language() == "ar" else "Call electric scooter")


func return_player_to_start_position() -> bool:
	if interior_transition_busy or is_instance_valid(interior_root) or vehicle_occupied or scooter_occupied or jet_ski_occupied:
		return false
	if GameModeManager.is_online_ready():
		# Online recovery is requested from the authority; never teleport locally.
		return AuthoritativeGameServer.request_safe_return()
	var player := get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player) or not _initial_player_spawn_captured:
		return false
	player.velocity = Vector3.ZERO
	player.mobile_move = Vector2.ZERO
	player.mobile_sprint = false
	player.sitting = false
	player.global_position = _initial_player_spawn_position
	player.reset_physics_interpolation()
	_last_safe_player_position = _initial_player_spawn_position
	return true


func _guard_player_safety() -> void:
	# Offline recovery only; online movement remains server-authoritative.
	if interior_transition_busy or is_instance_valid(interior_root) or vehicle_occupied or scooter_occupied or jet_ski_occupied:
		return
	var player := get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player) or not player.is_physics_processing():
		return
	var position := player.global_position
	var outside_city := absf(position.x) > CITY_SAFE_X_LIMIT or position.z < CITY_SAFE_Z_MIN or position.z > CITY_SAFE_Z_MAX
	if position.y < PLAYER_RECOVERY_FALL_LIMIT or outside_city:
		var recovery := _last_safe_player_position
		if not _is_safe_city_position(recovery):
			recovery = Vector3(0.0, 1.0, -42.0)
		player.global_position = recovery + Vector3.UP * 0.15
		player.velocity = Vector3.ZERO
		player.mobile_move = Vector2.ZERO
		player.mobile_sprint = false
		player.sitting = false
		return
	if player.is_on_floor() and position.y > -0.25 and _is_safe_city_position(position):
		_last_safe_player_position = position


func _is_safe_city_position(position: Vector3) -> bool:
	return position.y > PLAYER_RECOVERY_FALL_LIMIT and absf(position.x) <= CITY_SAFE_X_LIMIT and position.z >= CITY_SAFE_Z_MIN and position.z <= CITY_SAFE_Z_MAX

func _is_local_city_interaction_allowed() -> bool:
	# Interior teleports and local vehicle control are not yet server-authoritative.
	return not GameModeManager.is_online_ready()


func _unhandled_input(event: InputEvent) -> void:
	if GameModeManager.is_online_ready():
		return
	if event is InputEventKey and event.keycode == KEY_E:
		if event.pressed and not event.echo and not _vehicle_key_was_down:
			_vehicle_key_was_down = true
			if vehicle_occupied:
				_exit_player_vehicle()
		elif not event.pressed:
			_vehicle_key_was_down = false

func _create_player_vehicle() -> void:
	# لا يتم إنشاء السيارة عند بداية اللعبة؛ اللاعب هو من يستدعيها عند الحاجة.
	var layer := CanvasLayer.new()
	layer.name = "VehicleInteractionLayer"
	layer.layer = 20
	add_child(layer)

	# أزرار المركبة صغيرة ومثبتة أسفل اليمين؛ زر السيارة أعلى زر الركوب/الخروج.
	var viewport_size := get_viewport().get_visible_rect().size
	var control_scale := clampf(minf(viewport_size.x, viewport_size.y) / 720.0, 0.58, 1.0)
	var control_width := 142.0 * control_scale
	var control_height := 36.0 * control_scale
	var control_gap := 4.0 * control_scale
	var right_margin := 7.0 * control_scale
	var bottom_margin := 8.0 * control_scale

	vehicle_summon_button = Button.new()
	vehicle_summon_button.name = "VehicleSummonButton"
	vehicle_summon_button.text = "🚗"
	vehicle_summon_button.tooltip_text = "إحضار السيارة"
	vehicle_summon_button.custom_minimum_size = Vector2(control_width, control_height)
	vehicle_summon_button.anchor_left = 1.0
	vehicle_summon_button.anchor_right = 1.0
	vehicle_summon_button.anchor_top = 1.0
	vehicle_summon_button.anchor_bottom = 1.0
	vehicle_summon_button.offset_left = -control_width - right_margin
	vehicle_summon_button.offset_right = -right_margin
	vehicle_summon_button.offset_top = -(bottom_margin + control_height * 2.0 + control_gap)
	vehicle_summon_button.offset_bottom = -(bottom_margin + control_height + control_gap)
	vehicle_summon_button.add_theme_font_size_override("font_size", 22)
	vehicle_summon_button.pressed.connect(_summon_player_vehicle)
	layer.add_child(vehicle_summon_button)

	scooter_toggle_button = Button.new()
	scooter_toggle_button.name = "ElectricScooterToggleButton"
	scooter_toggle_button.text = "🛴"
	scooter_toggle_button.custom_minimum_size = Vector2(control_width, control_height)
	scooter_toggle_button.anchor_left = 1.0
	scooter_toggle_button.anchor_right = 1.0
	scooter_toggle_button.anchor_top = 1.0
	scooter_toggle_button.anchor_bottom = 1.0
	scooter_toggle_button.offset_left = -control_width - right_margin
	scooter_toggle_button.offset_right = -right_margin
	scooter_toggle_button.offset_top = -(bottom_margin + control_height * 3.0 + control_gap * 2.0)
	scooter_toggle_button.offset_bottom = -(bottom_margin + control_height * 2.0 + control_gap * 2.0)
	scooter_toggle_button.add_theme_font_size_override("font_size", 18)
	scooter_toggle_button.tooltip_text = "استدعاء السكوتر الكهربائي"
	scooter_toggle_button.pressed.connect(_on_scooter_toggle_pressed)
	layer.add_child(scooter_toggle_button)

	vehicle_interaction_button = Button.new()
	vehicle_interaction_button.name = "VehicleInteractionButton"
	vehicle_interaction_button.text = "🚪↗"
	vehicle_interaction_button.custom_minimum_size = Vector2(control_width, control_height)
	vehicle_interaction_button.anchor_left = 1.0
	vehicle_interaction_button.anchor_right = 1.0
	vehicle_interaction_button.anchor_top = 1.0
	vehicle_interaction_button.anchor_bottom = 1.0
	vehicle_interaction_button.offset_left = -control_width - right_margin
	vehicle_interaction_button.offset_right = -right_margin
	vehicle_interaction_button.offset_top = -(bottom_margin + control_height)
	vehicle_interaction_button.offset_bottom = -bottom_margin
	vehicle_interaction_button.add_theme_font_size_override("font_size", 12)
	vehicle_interaction_button.visible = false
	vehicle_interaction_button.pressed.connect(_on_contextual_interaction_pressed)
	vehicle_interaction_button.button_down.connect(_on_contextual_interaction_down)
	vehicle_interaction_button.button_up.connect(_on_contextual_interaction_up)
	layer.add_child(vehicle_interaction_button)

func _summon_player_vehicle() -> void:
	if not GameModeManager.is_online_ready() and not _is_local_city_interaction_allowed():
		return
	if interior_transition_busy or is_instance_valid(interior_root) or vehicle_occupied:
		return
	var selected_vehicle_id := VehicleStoreManager.get_selected_vehicle_id()
	if selected_vehicle_id.is_empty():
		push_warning("اختر مركبة أولًا.")
		return
	if GameModeManager.is_online_ready():
		if _online_vehicle_request_pending or vehicle_occupied:
			return
		_online_vehicle_request_pending = true
		AuthoritativeGameServer.request_shared_vehicle_spawn(selected_vehicle_id)
		return
	if not VehicleStoreManager.has_vehicle(selected_vehicle_id):
		push_warning("لا يمكن استدعاء مركبة غير مملوكة.")
		return
	var player := get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player):
		return
	if not is_instance_valid(city_vehicle):
		var packed := load("res://scenes/vehicle.tscn") as PackedScene
		if packed == null:
			push_warning("تعذر تحميل مشهد المركبة.")
			return
		city_vehicle = packed.instantiate() as CharacterBody3D
		if city_vehicle == null:
			return
		city_vehicle.name = "PlayerVehicle"
		city_vehicle.set_meta("vehicle_id", selected_vehicle_id)
		add_child(city_vehicle)
		city_vehicle.set_physics_process(false)
		var vehicle_hud := city_vehicle.get_node_or_null("VehicleHUDLayer/VehicleHUD") as Control
		if is_instance_valid(vehicle_hud):
			if vehicle_hud.has_method("_clear_controls"):
				vehicle_hud.call("_clear_controls")
			vehicle_hud.visible = false
		var vehicle_camera := city_vehicle.get_node_or_null("VehicleCameraPivot/SpringArm3D/VehicleCamera") as Camera3D
		if is_instance_valid(vehicle_camera):
			vehicle_camera.current = false

	# سجل معرف المركبة المختارة مع الاستدعاء؛ لا يُسمح باختيار مركبة غير مملوكة.
	city_vehicle.set_meta("vehicle_id", selected_vehicle_id)
	city_vehicle.call("set_vehicle_model", selected_vehicle_id)
	# تظهر المركبة بجانب اللاعب عند الاستدعاء، ويمكن إحضارها مجددًا إذا تُركت بعيدًا.
	var side := player.global_transform.basis.x.normalized()
	var summon_position := player.global_position + side * 3.5
	summon_position.y = player.global_position.y
	city_vehicle.global_position = summon_position
	city_vehicle.global_rotation.y = player.global_rotation.y
	city_vehicle.velocity = Vector3.ZERO
	city_vehicle.call("set_drive", false)
	city_vehicle.call("set_brake", true)
	city_vehicle.call("set_reverse", false)
	city_vehicle.call("set_steering", 0.0)
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.visible = false
	# Vehicle summon now completes the entry action: place the player inside immediately.
	_toggle_vehicle_use("driver")

func _remove_unoccupied_scooter() -> void:
	if not is_instance_valid(city_scooter):
		return
	var scooter_to_remove := city_scooter
	city_scooter = null
	scooter_to_remove.call("clear_controls")
	scooter_to_remove.set_physics_process(false)
	scooter_to_remove.visible = false
	scooter_to_remove.collision_layer = 0
	scooter_to_remove.collision_mask = 0
	if scooter_to_remove.get_parent() != null:
		scooter_to_remove.get_parent().remove_child(scooter_to_remove)
	scooter_to_remove.queue_free()

func _on_scooter_toggle_pressed() -> void:
	if scooter_occupied:
		# Foot button means return to walking and dismiss the scooter completely.
		_exit_player_scooter(true)
		return
	if is_instance_valid(city_scooter):
		_remove_unoccupied_scooter()
		if is_instance_valid(scooter_toggle_button):
			scooter_toggle_button.text = "🛴"
			scooter_toggle_button.tooltip_text = "استدعاء السكوتر الكهربائي" if CityLanguage.get_language() == "ar" else "Call electric scooter"
		return
	_summon_electric_scooter()

func _summon_electric_scooter() -> void:
	if not _is_local_city_interaction_allowed() or scooter_occupied or vehicle_occupied:
		return
	if interior_transition_busy:
		return
	var player := get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player):
		return
	if not is_instance_valid(city_scooter):
		var packed := load("res://scenes/electric_scooter.tscn") as PackedScene
		if packed == null:
			push_warning("تعذر تحميل مشهد السكوتر الكهربائي.")
			return
		city_scooter = packed.instantiate() as CharacterBody3D
		if city_scooter == null:
			return
		city_scooter.name = "PlayerElectricScooter"
		add_child(city_scooter)
		city_scooter.set_physics_process(false)
	var side := player.global_transform.basis.x.normalized()
	city_scooter.global_position = player.global_position + side * 2.2
	city_scooter.global_position.y = player.global_position.y
	city_scooter.global_rotation.y = player.global_rotation.y
	city_scooter.velocity = Vector3.ZERO
	city_scooter.call("clear_controls")
	# Calling the scooter now places the player directly on it.
	_mount_player_scooter()
	if not scooter_occupied:
		_remove_unoccupied_scooter()
		if is_instance_valid(scooter_toggle_button):
			scooter_toggle_button.text = "🛴"
			scooter_toggle_button.tooltip_text = "استدعاء السكوتر الكهربائي" if CityLanguage.get_language() == "ar" else "Call electric scooter"

func try_enter_summoned_vehicle() -> bool:
	# Board the personal watercraft only from the marked start gate on the royal sea course.
	if jet_ski_occupied:
		return true
	if scooter_occupied:
		return true
	if not vehicle_occupied and not scooter_occupied and _is_local_city_interaction_allowed():
		var launch_player := get_node_or_null("Player") as CharacterBody3D
		if is_instance_valid(launch_player) and launch_player.global_position.distance_to(JET_SKI_LAUNCH_POSITION) <= JET_SKI_BOARDING_RADIUS:
			if not is_instance_valid(city_jet_ski):
				var jet_ski_scene := load("res://scenes/jet_ski.tscn") as PackedScene
				if jet_ski_scene == null:
					push_warning("تعذر تحميل الجت سكي الملكي.")
					return false
				city_jet_ski = jet_ski_scene.instantiate() as CharacterBody3D
				if city_jet_ski == null:
					return false
				city_jet_ski.name = "PlayerRoyalJetSki"
				add_child(city_jet_ski)
			city_jet_ski.global_position = JET_SKI_LAUNCH_POSITION
			city_jet_ski.global_rotation.y = launch_player.global_rotation.y
			_mount_player_jet_ski()
			return jet_ski_occupied
	if is_instance_valid(city_scooter) and not vehicle_occupied and _is_local_city_interaction_allowed():
		var scooter_player := get_node_or_null("Player") as CharacterBody3D
		if is_instance_valid(scooter_player) and scooter_player.global_position.distance_to(city_scooter.global_position) <= 5.0:
			_mount_player_scooter()
			return scooter_occupied
	if GameModeManager.is_online_ready():
		return _request_enter_nearest_online_vehicle()
	if vehicle_occupied or not _is_local_city_interaction_allowed() or not is_instance_valid(city_vehicle):
		return false
	var player := get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player) or player.global_position.distance_to(city_vehicle.global_position) > 5.0:
		return false
	var nearest_passenger_seat := _get_nearest_available_passenger_seat(player)
	_toggle_vehicle_use(nearest_passenger_seat if not nearest_passenger_seat.is_empty() else "driver")
	return vehicle_occupied

func _on_contextual_interaction_pressed() -> void:
	if jet_ski_occupied:
		_request_jet_ski_unmount()
		return
	if GameModeManager.is_online_ready():
		var online_player := get_node_or_null("Player") as CharacterBody3D
		if is_instance_valid(online_player) and online_player.global_position.distance_to(JET_SKI_LAUNCH_POSITION) <= JET_SKI_BOARDING_RADIUS:
			AuthoritativeGameServer.request_jet_ski_mount()
		elif vehicle_occupied:
			AuthoritativeGameServer.request_shared_vehicle_leave()
		else:
			_request_enter_nearest_online_vehicle()
		return
	if jet_ski_occupied:
		_request_jet_ski_unmount()
		return
	if vehicle_occupied:
		return
	if GameModeManager.is_online_ready():
		AuthoritativeGameServer.request_jet_ski_mount()
		return
	_exit_contextual_state()

func _on_contextual_interaction_down() -> void:
	if GameModeManager.is_online_ready() and vehicle_occupied and _online_shared_vehicle_seat == "driver" and is_instance_valid(city_vehicle):
		var hud := city_vehicle.get_node_or_null("VehicleHUDLayer/VehicleHUD")
		if is_instance_valid(hud) and hud.has_method("set_external_brake"):
			hud.call("set_external_brake", true)
	elif vehicle_occupied and is_instance_valid(city_vehicle):
		city_vehicle.call("set_brake", true)

func _on_contextual_interaction_up() -> void:
	if GameModeManager.is_online_ready() and vehicle_occupied and _online_shared_vehicle_seat == "driver" and is_instance_valid(city_vehicle):
		var hud := city_vehicle.get_node_or_null("VehicleHUDLayer/VehicleHUD")
		if is_instance_valid(hud) and hud.has_method("set_external_brake"):
			hud.call("set_external_brake", false)
	elif vehicle_occupied and is_instance_valid(city_vehicle):
		city_vehicle.call("set_brake", false)

func _get_nearest_available_passenger_seat(player: CharacterBody3D) -> String:
	if not is_instance_valid(player) or not is_instance_valid(city_vehicle):
		return ""
	var nearest_id := ""
	var nearest_distance := INF
	for seat_id in ["front_passenger", "rear_left", "rear_right"]:
		if not _vehicle_is_seat_available(seat_id):
			continue
		var marker := city_vehicle.get_node_or_null("SeatMarkers/" + seat_id) as Marker3D
		if not is_instance_valid(marker):
			continue
		var distance := player.global_position.distance_squared_to(marker.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_id = seat_id
	return nearest_id

func _vehicle_is_seat_available(seat_id: String) -> bool:
	if not is_instance_valid(city_vehicle):
		return false
	var seat_marker := city_vehicle.get_node_or_null("SeatMarkers/" + seat_id) as Marker3D
	if not is_instance_valid(seat_marker):
		return false
	return not _vehicle_local_seat_reservations.has(seat_id)

func _set_vehicle_occupant_seat(seat_id: String) -> bool:
	if not vehicle_occupied or not is_instance_valid(city_vehicle):
		return false
	var player := get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player):
		return false
	if seat_id != _vehicle_current_seat_id and not _vehicle_is_seat_available(seat_id):
		return false
	_vehicle_local_seat_reservations.erase(_vehicle_current_seat_id)
	_vehicle_local_seat_reservations[seat_id] = player.get_instance_id()
	_vehicle_current_seat_id = seat_id
	_sync_vehicle_occupant_pose()
	var touch_hud := get_node_or_null("MobileHUD/TouchControls")
	if is_instance_valid(touch_hud):
		touch_hud.set("vehicle_driver_enabled", seat_id == "driver")
		if seat_id != "driver" and touch_hud.has_method("_clear_touch_state"):
			touch_hud.call("_clear_touch_state")
	return true

func _try_promote_vehicle_passenger_to_driver() -> void:
	if not vehicle_occupied or _vehicle_current_seat_id == "driver":
		return
	var touch_hud := get_node_or_null("MobileHUD/TouchControls")
	if not is_instance_valid(touch_hud):
		return
	var joystick: Variant = touch_hud.get("joystick_vector")
	if joystick is Vector2 and joystick.length() > 0.16:
		_set_vehicle_occupant_seat("driver")

func _sync_vehicle_occupant_pose() -> void:
	if not vehicle_occupied or not is_instance_valid(city_vehicle):
		return
	var player := get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player):
		return
	var seat_marker := city_vehicle.get_node_or_null("SeatMarkers/" + _vehicle_current_seat_id) as Marker3D
	if not is_instance_valid(seat_marker):
		seat_marker = city_vehicle.get_node_or_null("SeatMarkers/driver") as Marker3D
	if not is_instance_valid(seat_marker):
		return
	player.global_position = seat_marker.global_position
	player.global_rotation.y = city_vehicle.global_rotation.y
func _on_jet_ski_mount_result_received(success: bool, message: String) -> void:
	_on_mode_status_changed(message)
	if not success:
		return
	if not is_instance_valid(city_jet_ski):
		var jet_ski_scene := load("res://scenes/jet_ski.tscn") as PackedScene
		if jet_ski_scene == null:
			push_warning("تعذر تحميل الجت سكي بعد تأكيد الخادم.")
			AuthoritativeGameServer.request_jet_ski_unmount()
			return
		city_jet_ski = jet_ski_scene.instantiate() as CharacterBody3D
		if not is_instance_valid(city_jet_ski):
			AuthoritativeGameServer.request_jet_ski_unmount()
			return
		city_jet_ski.name = "LocalAuthoritativeRoyalJetSki"
		add_child(city_jet_ski)
	var local_player := get_node_or_null("Player") as CharacterBody3D
	if is_instance_valid(local_player):
		city_jet_ski.global_position = JET_SKI_LAUNCH_POSITION
		city_jet_ski.global_rotation.y = local_player.global_rotation.y
	_mount_player_jet_ski()


func _on_jet_ski_unmount_result_received(success: bool, server_position: Vector3) -> void:
	_jet_ski_unmount_pending = false
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.disabled = false
	if not success:
		_on_mode_status_changed("تعذر تأكيد النزول من الخادم. ما زلت على الجت سكي.")
		return
	if jet_ski_occupied:
		_exit_player_jet_ski(server_position)


func _on_jet_ski_authoritative_state_received(position: Vector3, rotation_y: float, _velocity: Vector3) -> void:
	if not jet_ski_occupied or not is_instance_valid(city_jet_ski):
		return
	if city_jet_ski.has_method("reconcile_authoritative_state"):
		city_jet_ski.call("reconcile_authoritative_state", position, rotation_y, _velocity)
	else:
		city_jet_ski.global_position = position
		city_jet_ski.global_rotation.y = rotation_y


func _on_unified_exit_pressed() -> void:
	if vehicle_occupied:
		if GameModeManager.is_online_ready():
			AuthoritativeGameServer.request_shared_vehicle_leave()
		else:
			_exit_player_vehicle()
		return
	if is_instance_valid(interior_root):
		return_from_building_interior()
		return
	_exit_contextual_state()


func _exit_contextual_state() -> void:
	if jet_ski_occupied:
		_request_jet_ski_unmount()
		return
	if scooter_occupied:
		# Scooter dismount is exclusively handled by the foot button.
		return
	if vehicle_occupied:
		_exit_player_vehicle()
		return
	var player := get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player):
		return
	if player.get("animal_riding") == true and player.has_method("end_animal_ride"):
		player.call("end_animal_ride")
	elif player.get("sitting") == true and player.has_method("toggle_sit"):
		player.call("toggle_sit")
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.visible = false
	if is_instance_valid(vehicle_summon_button):
		vehicle_summon_button.visible = true

func _mount_player_scooter() -> void:
	if scooter_occupied or not is_instance_valid(city_scooter):
		return
	var player := get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player) or player.get("animal_riding") == true or player.get("sitting") == true:
		return
	_scooter_saved_collision_layer = player.collision_layer
	_scooter_saved_collision_mask = player.collision_mask
	player.set_mobile_move(Vector2.ZERO)
	player.set_mobile_sprint(false)
	player.velocity = Vector3.ZERO
	player.collision_layer = 0
	player.collision_mask = 0
	player.reparent(city_scooter, true)
	player.position = Vector3(0.0, 0.48, 0.0)
	player.rotation = Vector3.ZERO
	player.call("set_mounted_scooter", city_scooter)
	city_scooter.set_physics_process(true)
	scooter_occupied = true
	if is_instance_valid(vehicle_summon_button):
		vehicle_summon_button.visible = false
	if is_instance_valid(scooter_toggle_button):
		scooter_toggle_button.visible = true
		scooter_toggle_button.text = "👣"
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.visible = false

func _exit_player_scooter(remove_scooter: bool = false) -> void:
	if not scooter_occupied or not is_instance_valid(city_scooter):
		return
	var scooter_to_remove := city_scooter
	var player := scooter_to_remove.get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player):
		player = get_node_or_null("Player") as CharacterBody3D
	if is_instance_valid(player):
		player.call("set_mounted_scooter", null)
		if player.get_parent() == scooter_to_remove:
			# Keep the rider's exact world transform when dismounting; do not offset to the side.
			player.reparent(self, true)
		player.velocity = Vector3.ZERO
		player.collision_layer = _scooter_saved_collision_layer
		player.collision_mask = _scooter_saved_collision_mask
		player.set_physics_process(true)
	scooter_to_remove.call("clear_controls")
	scooter_to_remove.set_physics_process(false)
	scooter_occupied = false
	if remove_scooter:
		# Hide and detach immediately; queue_free alone leaves the node visible until frame end.
		scooter_to_remove.visible = false
		scooter_to_remove.collision_layer = 0
		scooter_to_remove.collision_mask = 0
		if scooter_to_remove.get_parent() != null:
			scooter_to_remove.get_parent().remove_child(scooter_to_remove)
		scooter_to_remove.queue_free()
		city_scooter = null
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.visible = false
	if is_instance_valid(scooter_toggle_button):
		scooter_toggle_button.visible = true
		scooter_toggle_button.text = "🛴" if remove_scooter or not is_instance_valid(city_scooter) else "👣"
		scooter_toggle_button.tooltip_text = ("استدعاء السكوتر الكهربائي" if CityLanguage.get_language() == "ar" else "Call electric scooter") if remove_scooter or not is_instance_valid(city_scooter) else ("النزول من السكوتر" if CityLanguage.get_language() == "ar" else "Dismount scooter")
	if is_instance_valid(vehicle_summon_button):
		vehicle_summon_button.visible = true

func _recover_scooter_occupancy() -> void:
	# Recover safely even if the scooter or its rider node disappeared unexpectedly.
	var scooter := city_scooter
	var player := scooter.get_node_or_null("Player") as CharacterBody3D if is_instance_valid(scooter) else null
	if not is_instance_valid(player):
		player = get_node_or_null("Player") as CharacterBody3D
	if is_instance_valid(player):
		player.call("set_mounted_scooter", null)
		if is_instance_valid(scooter) and player.get_parent() == scooter:
			player.reparent(self, true)
			player.global_position = scooter.global_position + scooter.global_transform.basis.x.normalized() * 1.35 + Vector3.UP * 0.1
		player.velocity = Vector3.ZERO
		player.collision_layer = _scooter_saved_collision_layer
		player.collision_mask = _scooter_saved_collision_mask
		player.set_physics_process(true)
	if is_instance_valid(scooter):
		scooter.call("clear_controls")
		scooter.set_physics_process(false)
		scooter.visible = false
		scooter.collision_layer = 0
		scooter.collision_mask = 0
		if scooter.get_parent() != null:
			scooter.get_parent().remove_child(scooter)
		scooter.queue_free()
	city_scooter = null
	scooter_occupied = false
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.visible = false
	if is_instance_valid(scooter_toggle_button):
		scooter_toggle_button.visible = true
		scooter_toggle_button.text = "🛴"
		scooter_toggle_button.tooltip_text = "استدعاء السكوتر الكهربائي" if CityLanguage.get_language() == "ar" else "Call electric scooter"

func _toggle_vehicle_use(requested_seat_id: String = "front_passenger") -> void:
	if not _is_local_city_interaction_allowed():
		return
	if interior_transition_busy or is_instance_valid(interior_root):
		return
	if vehicle_occupied:
		_exit_player_vehicle()
		return
	var player := get_node_or_null("Player") as CharacterBody3D
	if is_instance_valid(player) and player.get("animal_riding") == true:
		if player.has_method("end_animal_ride"):
			player.call("end_animal_ride")
		if is_instance_valid(vehicle_interaction_button):
			vehicle_interaction_button.visible = false
		if is_instance_valid(vehicle_summon_button):
			vehicle_summon_button.visible = true
		return
	if is_instance_valid(player) and player.get("sitting") == true:
		if player.has_method("toggle_sit"):
			player.call("toggle_sit")
		if is_instance_valid(vehicle_interaction_button):
			vehicle_interaction_button.visible = false
		if is_instance_valid(vehicle_summon_button):
			vehicle_summon_button.visible = true
		return
	if not is_instance_valid(player) or not is_instance_valid(city_vehicle):
		return
	if player.global_position.distance_to(city_vehicle.global_position) > 5.0:
		return
	if player.get("animal_riding") == true or player.get("sitting") == true:
		return
	var seat_id := requested_seat_id
	if not _vehicle_is_seat_available(seat_id):
		seat_id = "front_passenger" if _vehicle_is_seat_available("front_passenger") else "driver"
	if not _vehicle_is_seat_available(seat_id):
		return
	_vehicle_local_seat_reservations[seat_id] = player.get_instance_id()
	_vehicle_current_seat_id = seat_id
	vehicle_occupied = true
	_set_mobile_hud_active(true)
	_player_saved_collision_layer = player.collision_layer
	_player_saved_collision_mask = player.collision_mask
	player.set_mobile_move(Vector2.ZERO)
	player.set_mobile_sprint(false)
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	player.visible = true
	player.collision_layer = 0
	player.collision_mask = 0
	_sync_vehicle_occupant_pose()
	var avatar_visual := player.get_node_or_null("AvatarVisual")
	if is_instance_valid(avatar_visual) and avatar_visual.has_method("set_motion_state"):
		avatar_visual.call("set_motion_state", "sit", 0.0)
	var player_camera := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if is_instance_valid(player_camera):
		player_camera.current = false
	city_vehicle.call("set_brake", false)
	city_vehicle.call("set_drive", false)
	city_vehicle.set_physics_process(true)
	var vehicle_hud := city_vehicle.get_node_or_null("VehicleHUDLayer/VehicleHUD") as Control
	if is_instance_valid(vehicle_hud):
		if vehicle_hud.has_method("_clear_controls"):
			vehicle_hud.call("_clear_controls")
		vehicle_hud.visible = false
	var vehicle_camera := city_vehicle.get_node_or_null("VehicleCameraPivot/SpringArm3D/VehicleCamera") as Camera3D
	if is_instance_valid(vehicle_camera):
		vehicle_camera.current = true
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.text = "🦶\n▰"
		vehicle_interaction_button.add_theme_font_size_override("font_size", 20)
		vehicle_interaction_button.tooltip_text = ""
		vehicle_interaction_button.visible = true
	if is_instance_valid(vehicle_exit_button):
		vehicle_exit_button.visible = true

func _request_jet_ski_unmount() -> void:
	if GameModeManager.is_online_ready():
		if _jet_ski_unmount_pending:
			return
		_jet_ski_unmount_pending = true
		if is_instance_valid(vehicle_interaction_button):
			vehicle_interaction_button.disabled = true
		AuthoritativeGameServer.request_jet_ski_unmount()
	else:
		_exit_player_jet_ski()


func _mount_player_jet_ski() -> void:
	if jet_ski_occupied or not is_instance_valid(city_jet_ski):
		return
	var player := get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player) or player.get("animal_riding") == true or player.get("sitting") == true:
		return
	_jet_ski_saved_collision_layer = player.collision_layer
	_jet_ski_saved_collision_mask = player.collision_mask
	_set_mobile_hud_active(false)
	player.set_mobile_move(Vector2.ZERO)
	player.set_mobile_sprint(false)
	player.velocity = Vector3.ZERO
	player.collision_layer = 0
	player.collision_mask = 0
	player.set_physics_process(false)
	player.reparent(city_jet_ski, true)
	player.position = Vector3(0.0, 0.88, 0.28)
	player.rotation = Vector3.ZERO
	player.visible = true
	player.sitting = true
	var player_camera := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if is_instance_valid(player_camera):
		player_camera.current = false
	var jet_camera := city_jet_ski.get_node_or_null("CameraPivot/SpringArm3D/JetSkiCamera") as Camera3D
	if is_instance_valid(jet_camera):
		jet_camera.current = true
	var jet_hud := city_jet_ski.get_node_or_null("JetSkiHUDLayer") as CanvasLayer
	if is_instance_valid(jet_hud):
		jet_hud.visible = true
	# Online mode predicts locally from the same water controls, then reconciles against server snapshots.
	city_jet_ski.set_physics_process(true)
	jet_ski_occupied = true
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.text = "🚪↗"
		vehicle_interaction_button.tooltip_text = "النزول من الجت سكي" if CityLanguage.get_language() == "ar" else "Exit jet ski"
		vehicle_interaction_button.visible = true
	if is_instance_valid(vehicle_summon_button):
		vehicle_summon_button.visible = false
	if is_instance_valid(scooter_toggle_button):
		scooter_toggle_button.visible = false


func _exit_player_jet_ski(server_position: Variant = null) -> void:
	if not jet_ski_occupied or not is_instance_valid(city_jet_ski):
		return
	var player := city_jet_ski.get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player):
		_recover_jet_ski_occupancy()
		return
	var exit_position := city_jet_ski.global_position + city_jet_ski.global_transform.basis.x.normalized() * 2.0 + Vector3.UP * 0.15
	if server_position is Vector3 and is_finite(server_position.x) and is_finite(server_position.y) and is_finite(server_position.z):
		exit_position = server_position
	player.reparent(self, true)
	player.global_position = exit_position
	_jet_ski_unmount_pending = false
	player.velocity = Vector3.ZERO
	player.sitting = false
	player.collision_layer = _jet_ski_saved_collision_layer
	player.collision_mask = _jet_ski_saved_collision_mask
	player.set_physics_process(true)
	var jet_camera := city_jet_ski.get_node_or_null("CameraPivot/SpringArm3D/JetSkiCamera") as Camera3D
	if is_instance_valid(jet_camera):
		jet_camera.current = false
	var player_camera := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if is_instance_valid(player_camera):
		player_camera.current = true
	var jet_hud := city_jet_ski.get_node_or_null("JetSkiHUDLayer") as CanvasLayer
	if is_instance_valid(jet_hud):
		var controls := jet_hud.get_node_or_null("JetSkiHUD") as Control
		if is_instance_valid(controls) and controls.has_method("_clear_controls"):
			controls.call("_clear_controls")
		jet_hud.visible = false
	city_jet_ski.call("clear_controls")
	city_jet_ski.set_physics_process(false)
	jet_ski_occupied = false
	_jet_ski_unmount_pending = false
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.disabled = false
	_set_mobile_hud_active(true)
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.visible = false
	if is_instance_valid(vehicle_summon_button):
		vehicle_summon_button.visible = true
	if is_instance_valid(scooter_toggle_button):
		scooter_toggle_button.visible = true


func _recover_jet_ski_occupancy() -> void:
	var player := city_jet_ski.get_node_or_null("Player") as CharacterBody3D if is_instance_valid(city_jet_ski) else null
	if is_instance_valid(player):
		player.reparent(self, true)
		player.sitting = false
		player.collision_layer = _jet_ski_saved_collision_layer
		player.collision_mask = _jet_ski_saved_collision_mask
		player.set_physics_process(true)
		var player_camera := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
		if is_instance_valid(player_camera):
			player_camera.current = true
	if is_instance_valid(city_jet_ski):
		city_jet_ski.call("clear_controls")
		city_jet_ski.set_physics_process(false)
		var jet_camera := city_jet_ski.get_node_or_null("CameraPivot/SpringArm3D/JetSkiCamera") as Camera3D
		if is_instance_valid(jet_camera):
			jet_camera.current = false
		var jet_hud := city_jet_ski.get_node_or_null("JetSkiHUDLayer") as CanvasLayer
		if is_instance_valid(jet_hud):
			jet_hud.visible = false
	jet_ski_occupied = false
	_set_mobile_hud_active(is_instance_valid(player))


func _recover_vehicle_occupancy() -> void:
	# لا تترك حالة الركوب عالقة إذا حُذفت السيارة أو اللاعب أثناء القيادة.
	var player := get_node_or_null("Player") as CharacterBody3D
	if is_instance_valid(city_vehicle):
		city_vehicle.call("set_drive", false)
		city_vehicle.call("set_brake", true)
		city_vehicle.call("set_reverse", false)
		city_vehicle.call("set_steering", 0.0)
		city_vehicle.set_physics_process(false)
		var vehicle_hud := city_vehicle.get_node_or_null("VehicleHUDLayer/VehicleHUD") as Control
		if is_instance_valid(vehicle_hud):
			if vehicle_hud.has_method("_clear_controls"):
				vehicle_hud.call("_clear_controls")
			vehicle_hud.visible = false
		var vehicle_camera := city_vehicle.get_node_or_null("VehicleCameraPivot/SpringArm3D/VehicleCamera") as Camera3D
		if is_instance_valid(vehicle_camera):
			vehicle_camera.current = false
	if is_instance_valid(player):
		player.visible = true
		player.collision_layer = _player_saved_collision_layer
		player.collision_mask = _player_saved_collision_mask
		player.set_physics_process(true)
		var player_camera := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
		if is_instance_valid(player_camera):
			player_camera.current = true
	_vehicle_local_seat_reservations.clear()
	_vehicle_current_seat_id = ""
	vehicle_occupied = false
	_set_mobile_hud_active(is_instance_valid(player))
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.visible = false
		vehicle_interaction_button.text = "🚪 ركوب السيارة" if CityLanguage.get_language() == "ar" else "Enter vehicle"
		vehicle_interaction_button.tooltip_text = "ركوب السيارة" if CityLanguage.get_language() == "ar" else "Enter vehicle"
	if is_instance_valid(vehicle_exit_button):
		vehicle_exit_button.visible = false
	if is_instance_valid(vehicle_summon_button):
		vehicle_summon_button.visible = is_instance_valid(player)

func _exit_player_vehicle() -> void:
	if not vehicle_occupied:
		return
	var player := get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player) or not is_instance_valid(city_vehicle):
		return
	var side := city_vehicle.global_transform.basis.x.normalized()
	var exit_position := city_vehicle.global_position + side * 2.1 + Vector3.UP * 0.15
	player.global_position = exit_position
	player.velocity = Vector3.ZERO
	player.visible = true
	var avatar_visual := player.get_node_or_null("AvatarVisual")
	if is_instance_valid(avatar_visual) and avatar_visual.has_method("set_motion_state"):
		avatar_visual.call("set_motion_state", "idle", 0.0)
	player.collision_layer = _player_saved_collision_layer
	player.collision_mask = _player_saved_collision_mask
	player.set_physics_process(true)
	var vehicle_camera := city_vehicle.get_node_or_null("VehicleCameraPivot/SpringArm3D/VehicleCamera") as Camera3D
	if is_instance_valid(vehicle_camera):
		vehicle_camera.current = false
	var player_camera := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if is_instance_valid(player_camera):
		player_camera.current = true
	var vehicle_hud := city_vehicle.get_node_or_null("VehicleHUDLayer/VehicleHUD") as Control
	if is_instance_valid(vehicle_hud):
		if vehicle_hud.has_method("_clear_controls"):
			vehicle_hud.call("_clear_controls")
		vehicle_hud.visible = false
	city_vehicle.call("set_drive", false)
	city_vehicle.call("set_brake", true)
	city_vehicle.call("set_reverse", false)
	city_vehicle.call("set_steering", 0.0)
	city_vehicle.set_physics_process(false)
	_vehicle_local_seat_reservations.clear()
	_vehicle_current_seat_id = ""
	vehicle_occupied = false
	_set_mobile_hud_active(true)
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.visible = false
	if is_instance_valid(vehicle_exit_button):
		vehicle_exit_button.visible = false

func _create_interior_transition_ui() -> void:
	interior_loading_layer = CanvasLayer.new()
	interior_loading_layer.name = "InteriorTransitionUI"
	interior_loading_layer.layer = 30
	add_child(interior_loading_layer)
	var backdrop := ColorRect.new()
	backdrop.name = "LoadingBackdrop"
	backdrop.color = Color(0.035, 0.025, 0.018, 0.98)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.visible = false
	interior_loading_layer.add_child(backdrop)
	# إطار فرعوني ذهبي وزخارف هندسية خفيفة بدل خلفية فارغة.
	var frame := Panel.new()
	frame.name = "PharaonicFrame"
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.offset_left = 22
	frame.offset_top = 22
	frame.offset_right = -22
	frame.offset_bottom = -22
	var frame_style := StyleBoxFlat.new()
	frame_style.bg_color = Color(0.07, 0.045, 0.025, 0.0)
	frame_style.border_color = Color(0.78, 0.57, 0.23, 0.95)
	frame_style.set_border_width_all(3)
	frame_style.set_corner_radius_all(12)
	frame.add_theme_stylebox_override("panel", frame_style)
	backdrop.add_child(frame)
	for side in [-1, 1]:
		var hieroglyphs := Label.new()
		hieroglyphs.name = "HieroglyphColumn_%d" % side
		hieroglyphs.text = "𓂀\n𓆣\n𓋹\n𓊖\n𓇳"
		hieroglyphs.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		hieroglyphs.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		hieroglyphs.size = Vector2(86, 390)
		hieroglyphs.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT if side < 0 else Control.PRESET_CENTER_RIGHT)
		hieroglyphs.position = Vector2(34 if side < 0 else -120, -195)
		hieroglyphs.add_theme_font_size_override("font_size", 38)
		hieroglyphs.add_theme_color_override("font_color", Color(0.78, 0.58, 0.27, 0.22))
		backdrop.add_child(hieroglyphs)
	var ornament := Label.new()
	ornament.name = "PharaonicOrnament"
	ornament.text = "𓂀     𓆣     𓋹     𓂀"
	ornament.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ornament.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	ornament.position = Vector2(-190, 95)
	ornament.size = Vector2(380, 60)
	ornament.add_theme_font_size_override("font_size", 38)
	ornament.add_theme_color_override("font_color", Color(0.88, 0.68, 0.31))
	backdrop.add_child(ornament)
	var content := VBoxContainer.new()
	content.name = "LoadingContent"
	content.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	content.position = Vector2(-230, -55)
	content.size = Vector2(460, 190)
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 18)
	backdrop.add_child(content)
	interior_loading_label = Label.new()
	interior_loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	interior_loading_label.add_theme_font_size_override("font_size", 27)
	interior_loading_label.add_theme_color_override("font_color", Color(0.98, 0.82, 0.48))
	content.add_child(interior_loading_label)
	var hint := Label.new()
	hint.text = "𓂀   KING OF EGYPT CITY   𓂀"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 17)
	hint.add_theme_color_override("font_color", Color(0.91, 0.84, 0.68))
	content.add_child(hint)
	interior_loading_progress = ProgressBar.new()
	interior_loading_progress.name = "LoadingProgress"
	interior_loading_progress.custom_minimum_size = Vector2(420, 20)
	interior_loading_progress.min_value = 0.0
	interior_loading_progress.max_value = 100.0
	interior_loading_progress.value = 0.0
	interior_loading_progress.show_percentage = true
	var progress_style := StyleBoxFlat.new()
	progress_style.bg_color = Color(0.12, 0.09, 0.06)
	progress_style.border_color = Color(0.78, 0.57, 0.23)
	progress_style.set_border_width_all(2)
	progress_style.set_corner_radius_all(8)
	interior_loading_progress.add_theme_stylebox_override("background", progress_style)
	var fill_style := StyleBoxFlat.new()
	fill_style.bg_color = Color(0.86, 0.65, 0.27)
	fill_style.set_corner_radius_all(6)
	interior_loading_progress.add_theme_stylebox_override("fill", fill_style)
	content.add_child(interior_loading_progress)
	interior_exit_button = Button.new()
	interior_exit_button.name = "InteriorDoorExitButton"
	interior_exit_button.text = "🚪"
	interior_exit_button.tooltip_text = CityLanguage.translate("interior_exit")
	interior_exit_button.visible = false
	var exit_viewport_size := get_viewport().get_visible_rect().size
	var exit_control_scale := clampf(minf(exit_viewport_size.x, exit_viewport_size.y) / 720.0, 0.58, 1.0)
	var exit_control_width := 142.0 * exit_control_scale
	var exit_control_height := 36.0 * exit_control_scale
	var exit_control_gap := 4.0 * exit_control_scale
	var exit_right_margin := 7.0 * exit_control_scale
	var exit_bottom_margin := 8.0 * exit_control_scale
	interior_exit_button.custom_minimum_size = Vector2(exit_control_width, exit_control_height)
	interior_exit_button.anchor_left = 1.0
	interior_exit_button.anchor_right = 1.0
	interior_exit_button.anchor_top = 1.0
	interior_exit_button.anchor_bottom = 1.0
	interior_exit_button.offset_left = -exit_control_width - exit_right_margin
	interior_exit_button.offset_right = -exit_right_margin
	# ضع زر الباب فوق زر اليد مع ترك مسافة واضحة؛ كلاهما يظل بنفس شكل وحجم أزرار التحكم المعتمدة.
	var exit_stack_offset := exit_control_height + exit_control_gap + 34.0 * exit_control_scale
	interior_exit_button.offset_top = -(exit_bottom_margin + exit_control_height + exit_stack_offset)
	interior_exit_button.offset_bottom = -(exit_bottom_margin + exit_stack_offset)
	interior_exit_button.add_theme_font_size_override("font_size", 18)
	interior_exit_button.pressed.connect(_on_unified_exit_pressed)
	interior_loading_layer.add_child(interior_exit_button)
	CityLanguage.language_changed.connect(_refresh_interior_ui_language)

func _refresh_interior_ui_language() -> void:
	if is_instance_valid(interior_loading_label):
		interior_loading_label.text = CityLanguage.translate(interior_loading_message_key)
	if is_instance_valid(interior_exit_button):
		interior_exit_button.text = "🚪"
		interior_exit_button.tooltip_text = CityLanguage.translate("interior_exit")

func _show_interior_loading(show_exit: bool = false, message_key: String = "interior_loading") -> void:
	if not is_instance_valid(interior_loading_layer):
		return
	interior_loading_message_key = message_key
	if is_instance_valid(palace_navigation_layer):
		palace_navigation_layer.visible = false
		if is_instance_valid(palace_navigation_popup):
			palace_navigation_popup.hide()
	var backdrop := interior_loading_layer.get_node_or_null("LoadingBackdrop") as ColorRect
	if is_instance_valid(backdrop):
		backdrop.visible = not show_exit
	interior_exit_button.visible = show_exit
	if not show_exit and is_instance_valid(interior_loading_progress):
		if is_instance_valid(interior_loading_tween):
			interior_loading_tween.kill()
		interior_loading_progress.value = 0.0
		interior_loading_tween = create_tween()
		interior_loading_tween.tween_property(interior_loading_progress, "value", 100.0, 0.65)
	_refresh_interior_ui_language()

func _hide_interior_loading() -> void:
	var backdrop: ColorRect = null
	if is_instance_valid(interior_loading_layer):
		backdrop = interior_loading_layer.get_node_or_null("LoadingBackdrop") as ColorRect
	if is_instance_valid(backdrop):
		backdrop.visible = false
	interior_exit_button.visible = is_instance_valid(interior_root)
	if is_instance_valid(interior_loading_tween):
		interior_loading_tween.kill()
	if is_instance_valid(interior_root) and bool(interior_root.get_meta("royal_palace", false)):
		_set_palace_navigation_visible(true)

func enter_building_interior(building: Node3D, actor: Node3D) -> void:
	if not _is_local_city_interaction_allowed():
		return
	var body := actor as CharacterBody3D
	if interior_transition_busy or is_instance_valid(interior_root) or vehicle_occupied:
		return
	if not is_instance_valid(building) or building.is_queued_for_deletion() or not is_instance_valid(body) or body.is_queued_for_deletion():
		return
	var building_data: Dictionary = building.get_mission_data() if building.has_method("get_mission_data") else {}
	if not bool(building_data.get("requires_interior", false)):
		return
	# نظام المدينة الرئيسي هو المصدر الوحيد لحالة الانتقال؛ امنع الانتقال من وضعية غير آمنة.
	if bool(body.get("sitting")) or bool(body.get("animal_riding")):
		return
	var manager := get_node_or_null("MissionManager")
	if is_instance_valid(manager) and (bool(manager.get("mission_running")) or bool(manager.get("job_running"))):
		return
	var radius_value: Variant = building.get("interaction_radius")
	var allowed_distance := float(radius_value) if radius_value != null else 4.5
	if body.global_position.distance_to(building.global_position) > clampf(allowed_distance, 0.5, 4.8) + 0.65:
		return
	interior_transition_busy = true
	# اخفِ أزرار المركبات داخل المبنى؛ زر اليد يظل متاحًا لبوابات القصر.
	if is_instance_valid(vehicle_summon_button):
		vehicle_summon_button.visible = false
	if is_instance_valid(scooter_toggle_button):
		scooter_toggle_button.visible = false
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.visible = false
	if is_instance_valid(vehicle_exit_button):
		vehicle_exit_button.visible = false
	interior_player = body
	interior_return_transform = body.global_transform
	body.set_physics_process(false)
	_show_interior_loading(false)
	await get_tree().create_timer(0.65).timeout
	# أعد التحقق بعد التحميل؛ لا تنقل لاعبًا أو مبنى حُذف أثناء الانتظار.
	if not is_inside_tree() or not is_instance_valid(building) or building.is_queued_for_deletion() or not is_instance_valid(body) or body.is_queued_for_deletion():
		if is_instance_valid(body):
			body.set_physics_process(true)
		interior_transition_busy = false
		interior_player = null
		_hide_interior_loading()
		if is_instance_valid(body):
			if is_instance_valid(vehicle_summon_button):
				vehicle_summon_button.visible = true
			if is_instance_valid(scooter_toggle_button):
				scooter_toggle_button.visible = true
		return
	_set_city_world_hidden(true)
	_create_building_interior(str(building.get("building_title")))
	body.global_position = INTERIOR_WORLD_POSITION + Vector3(0, 1.05, 2.8)
	body.velocity = Vector3.ZERO
	body.rotation.y = PI
	body.set_physics_process(true)
	interior_transition_busy = false
	_set_palace_navigation_visible(str(building.get("building_title")) == "القصر الملكي")
	await get_tree().create_timer(0.15).timeout
	_hide_interior_loading()

func _set_city_world_hidden(hidden: bool) -> void:
	if hidden:
		interior_hidden_world_states.clear()
		for item in get_tree().get_nodes_in_group("city_world_geometry"):
			if not is_instance_valid(item):
				continue
			var state: Dictionary = {"visible": item.visible if item is Node3D else true}
			if item is CollisionObject3D:
				state["collision_layer"] = item.collision_layer
				state["collision_mask"] = item.collision_mask
				item.collision_layer = 0
				item.collision_mask = 0
			if item is Node3D:
				item.visible = false
			interior_hidden_world_states[item] = state
	else:
		for item in interior_hidden_world_states.keys():
			if not is_instance_valid(item):
				continue
			var state: Dictionary = interior_hidden_world_states[item]
			if item is CollisionObject3D:
				item.collision_layer = int(state.get("collision_layer", 1))
				item.collision_mask = int(state.get("collision_mask", 1))
			if item is Node3D:
				item.visible = bool(state.get("visible", true))
		interior_hidden_world_states.clear()

func _create_building_interior(building_title: String) -> void:
	if is_instance_valid(interior_root):
		interior_root.queue_free()
	interior_root = Node3D.new()
	interior_root.name = "GeneratedBuildingInterior"
	interior_root.position = INTERIOR_WORLD_POSITION
	interior_root.set_meta("royal_palace", building_title == "القصر الملكي")
	add_child(interior_root)
	if building_title == "القصر الملكي":
		_create_royal_palace_interior(interior_root)
		return
	# غرفة أولية خفيفة مبنية من المجسمات البدائية الموجودة بالفعل في المشروع.
	_create_box(interior_root, "InteriorFloor", Vector3(14, 0.35, 14), Vector3(0, 0, 0), Color(0.48, 0.39, 0.27), true)
	_create_box(interior_root, "BackWall", Vector3(14, 5, 0.35), Vector3(0, 2.5, -7), Color(0.69, 0.59, 0.43), true)
	_create_box(interior_root, "LeftWall", Vector3(0.35, 5, 14), Vector3(-7, 2.5, 0), Color(0.63, 0.53, 0.39), true)
	_create_box(interior_root, "RightWall", Vector3(0.35, 5, 14), Vector3(7, 2.5, 0), Color(0.63, 0.53, 0.39), true)
	_create_box(interior_root, "FrontWallLeft", Vector3(4.6, 5, 0.35), Vector3(-4.7, 2.5, 7), Color(0.69, 0.59, 0.43), true)
	_create_box(interior_root, "FrontWallRight", Vector3(4.6, 5, 0.35), Vector3(4.7, 2.5, 7), Color(0.69, 0.59, 0.43), true)
	_create_box(interior_root, "DoorLintel", Vector3(4.0, 1.1, 0.35), Vector3(0, 4.45, 7), Color(0.76, 0.58, 0.25), true)
	_create_box(interior_root, "ReceptionDesk", Vector3(4.2, 1.15, 1.1), Vector3(0, 0.75, -2.4), Color(0.30, 0.20, 0.12), true)
	_create_box(interior_root, "GoldWallBand", Vector3(13.8, 0.18, 0.22), Vector3(0, 3.9, -6.78), Color(0.86, 0.67, 0.30))
	var title := Label3D.new()
	title.text = building_title
	title.position = Vector3(0, 3.25, -6.78)
	title.font_size = 44
	title.pixel_size = 0.012
	title.modulate = Color(1.0, 0.88, 0.58)
	title.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	# Interior wall title remains aligned with the wall-mounted plaque.
	interior_root.add_child(title)
	_create_interior_furnishings(interior_root, building_title)
	_create_interior_staff(interior_root, building_title)
	var light := OmniLight3D.new()
	light.position = Vector3(0, 4.2, 0)
	light.light_color = Color(1.0, 0.82, 0.57)
	light.light_energy = 1.2
	light.omni_range = 18.0
	interior_root.add_child(light)
	_create_palace_portal(interior_root, "BuildingCityExitGate", "الخروج إلى المدينة", Vector3(0,0,6.8), "city_exit")

func _create_royal_palace_interior(root: Node3D) -> void:
	_create_box(root, "PalaceMarbleFloor", Vector3(34, 0.35, 30), Vector3(0, 0, 0), Color(0.72, 0.66, 0.54), true)
	_create_box(root, "PalaceBackWall", Vector3(34, 6.5, 0.4), Vector3(0, 3.25, -15), Color(0.78, 0.70, 0.56), true)
	_create_box(root, "PalaceLeftWall", Vector3(0.4, 6.5, 30), Vector3(-17, 3.25, 0), Color(0.70, 0.61, 0.47), true)
	_create_box(root, "PalaceRightWall", Vector3(0.4, 6.5, 30), Vector3(17, 3.25, 0), Color(0.70, 0.61, 0.47), true)
	_create_box(root, "PalaceFrontLeft", Vector3(12, 6.5, 0.4), Vector3(-11, 3.25, 15), Color(0.78, 0.70, 0.56), true)
	_create_box(root, "PalaceFrontRight", Vector3(12, 6.5, 0.4), Vector3(11, 3.25, 15), Color(0.78, 0.70, 0.56), true)
	_create_box(root, "PalaceEntranceLintel", Vector3(10, 1.0, 0.45), Vector3(0, 5.9, 15), Color(0.86, 0.67, 0.30), true)
	_create_box(root, "PalaceLobbyFloor", Vector3(13, 0.18, 9), Vector3(0, 0.09, 0), Color(0.83, 0.75, 0.61))
	_create_box(root, "PalaceLobbyGoldInlay", Vector3(9, 0.07, 6), Vector3(0, 0.215, 0), Color(0.86, 0.67, 0.30))
	var lobby_title := Label3D.new()
	lobby_title.name = "PalaceLobbyTitle"
	lobby_title.text = "الردهة الملكية"
	lobby_title.position = Vector3(0, 3.7, -3.9)
	lobby_title.font_size = 42
	lobby_title.pixel_size = 0.012
	lobby_title.modulate = Color(1.0, 0.88, 0.58)
	lobby_title.outline_size = 7
	root.add_child(lobby_title)
	_create_palace_portal(root, "EuropeanCasinoDoor", "دخول الكازينو", Vector3(-5.0,0,-4.65), "casino")
	_create_palace_portal(root, "VIPLoungeDoor", "دخول كازينو VIP", Vector3(5.0,0,-4.65), "vip")
	_create_palace_portal(root, "PalaceCityExitGate", "العودة إلى المدينة", Vector3(0,0,13.0), "city_exit")
	_create_palace_lobby_slot_machines(root)
	var title := Label3D.new()
	title.name = "RoyalPalaceInteriorTitle"
	title.text = "القصر الملكي"
	title.position = Vector3(0,5.1,-14.6)
	title.font_size = 54
	title.pixel_size = 0.012
	title.modulate = Color(1.0,0.88,0.58)
	root.add_child(title)
	var light := OmniLight3D.new()
	light.position = Vector3(0,5.2,0)
	light.light_color = Color(1.0,0.82,0.57)
	light.light_energy = 1.6
	light.omni_range = 42.0
	root.add_child(light)

func _create_palace_room_shell(root: Node3D, room_id: String, center: Vector3, door_side: String, room_color: Color) -> void:
	var width := 9.5
	var depth := 8.0
	var height := 5.2
	var wall_color := Color(0.76,0.68,0.54)
	_create_box(root, room_id + "Floor", Vector3(width,0.3,depth), center + Vector3(0,0.025,0), room_color.lightened(0.32), true)
	_create_box(root, room_id + "LeftWall", Vector3(0.3,height,depth), center + Vector3(-width*0.5,height*0.5,0), wall_color, true)
	_create_box(root, room_id + "RightWall", Vector3(0.3,height,depth), center + Vector3(width*0.5,height*0.5,0), wall_color, true)
	var door_width := 2.8
	if door_side == "south":
		_create_box(root, room_id + "BackWall", Vector3(width,height,0.3), center + Vector3(0,height*0.5,-depth*0.5), wall_color, true)
		_create_box(root, room_id + "FrontWallLeft", Vector3((width-door_width)*0.5,height,0.3), center + Vector3(-(width+door_width)*0.25,height*0.5,depth*0.5), wall_color, true)
		_create_box(root, room_id + "FrontWallRight", Vector3((width-door_width)*0.5,height,0.3), center + Vector3((width+door_width)*0.25,height*0.5,depth*0.5), wall_color, true)
		_create_box(root, room_id + "DoorLintel", Vector3(door_width,0.7,0.34), center + Vector3(0,height-0.35,depth*0.5), Color(0.86,0.67,0.30), true)
	else:
		_create_box(root, room_id + "FrontWall", Vector3(width,height,0.3), center + Vector3(0,height*0.5,depth*0.5), wall_color, true)
		_create_box(root, room_id + "BackWallLeft", Vector3((width-door_width)*0.5,height,0.3), center + Vector3(-(width+door_width)*0.25,height*0.5,-depth*0.5), wall_color, true)
		_create_box(root, room_id + "BackWallRight", Vector3((width-door_width)*0.5,height,0.3), center + Vector3((width+door_width)*0.25,height*0.5,-depth*0.5), wall_color, true)
		_create_box(root, room_id + "DoorLintel", Vector3(door_width,0.7,0.34), center + Vector3(0,height-0.35,-depth*0.5), Color(0.86,0.67,0.30), true)


func _create_palace_lobby_slot_machines(root: Node3D) -> void:
	var slot_script := load("res://scripts/arcade_slot_machine.gd") as Script
	if slot_script == null:
		push_warning("تعذر تحميل ماكينات صالة القصر الملكي.")
		return
	var definitions := [
		{"id":"palace_lobby_classic", "title":"Royal Hall", "subtitle":"PALACE SLOT", "accent":Color(0.82,0.62,0.25), "body":Color(0.055,0.075,0.09), "offset":Vector3(-2.0,0,2.0)},
		{"id":"palace_lobby_gold", "title":"Golden Hall", "subtitle":"ROYAL SPIN", "accent":Color(0.92,0.72,0.28), "body":Color(0.12,0.055,0.035), "offset":Vector3(2.0,0,2.0)}
	]
	for definition in definitions:
		var machine := Node3D.new()
		machine.name = str(definition["id"])
		machine.set_script(slot_script)
		machine.set("machine_id", str(definition["id"]))
		machine.set("zone_id", "royal_palace_lobby")
		machine.set("machine_title", str(definition["title"]))
		machine.set("machine_subtitle", str(definition["subtitle"]))
		machine.set("accent_color", definition["accent"])
		machine.set("body_color", definition["body"])
		machine.position = definition["offset"]
		root.add_child(machine)


func _create_palace_portal(root: Node3D, portal_name: String, label: String, position: Vector3, destination: String) -> void:
	var portal := Node3D.new()
	portal.name = portal_name
	portal.set_script(load("res://scripts/palace_portal_interaction.gd"))
	portal.position = position
	portal.set_meta("palace_portal_target", destination)
	portal.set_meta("palace_portal_label", label)
	if destination != "city_exit":
		var room_centers := {"casino":Vector3(-5,0,-9),"vip":Vector3(5,0,-9)}
		portal.set_meta("palace_room_center", room_centers.get(destination, Vector3.ZERO))
		portal.set_meta("palace_door_side", "south")
		portal.set_meta("palace_portal_side", "hub")
	root.add_child(portal)
	var light_bar := Node3D.new()
	light_bar.set_script(load("res://scripts/palace_proximity_light_bar.gd"))
	light_bar.set("indicator_width", 2.8)
	light_bar.set("interaction_radius", 3.6)
	light_bar.set("local_offset", Vector3(0.0, 0.98, 0.0))
	portal.add_child(light_bar)
	var sign := Label3D.new()
	sign.text = label
	sign.position = Vector3(0,3.0,0)
	sign.font_size = 21
	sign.pixel_size = 0.012
	sign.modulate = Color(1.0,0.9,0.66)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	portal.add_child(sign)


func _create_palace_navigation_ui() -> void:
	palace_navigation_layer = CanvasLayer.new()
	palace_navigation_layer.name = "PalaceQuickNavigation"
	palace_navigation_layer.layer = 32
	palace_navigation_layer.visible = false
	add_child(palace_navigation_layer)
	palace_navigation_button = Button.new()
	palace_navigation_button.name = "PalaceNavigationButton"
	palace_navigation_button.text = "𓉐 الأماكن"
	palace_navigation_button.position = Vector2(18,110)
	palace_navigation_button.size = Vector2(148,42)
	palace_navigation_button.pressed.connect(_toggle_palace_navigation)
	palace_navigation_layer.add_child(palace_navigation_button)
	palace_navigation_popup = PopupMenu.new()
	palace_navigation_popup.name = "PalaceNavigationPopup"
	palace_navigation_popup.add_item("صالة القصر الملكي",0)
	palace_navigation_popup.add_item("الكازينو",1)
	palace_navigation_popup.add_item("كازينو VIP",2)
	palace_navigation_popup.add_item("الاقتراب من بوابة الخروج",3)
	palace_navigation_popup.id_pressed.connect(_on_palace_navigation_selected)
	palace_navigation_layer.add_child(palace_navigation_popup)


func _set_palace_navigation_visible(show: bool) -> void:
	if is_instance_valid(palace_navigation_layer):
		palace_navigation_layer.visible = show
		if not show and is_instance_valid(palace_navigation_popup):
			palace_navigation_popup.hide()


func _toggle_palace_navigation() -> void:
	if not is_instance_valid(palace_navigation_popup) or not is_instance_valid(palace_navigation_button):
		return
	palace_navigation_popup.position = Vector2i(int(palace_navigation_button.global_position.x), int(palace_navigation_button.global_position.y + palace_navigation_button.size.y))
	palace_navigation_popup.popup()


func _on_palace_navigation_selected(id: int) -> void:
	var destinations := ["lobby","casino","vip","exit_gate"]
	if id >= 0 and id < destinations.size():
		_navigate_palace_quick(destinations[id])


func _navigate_palace_quick(destination: String) -> void:
	if interior_transition_busy or not is_instance_valid(interior_root) or not is_instance_valid(interior_player):
		return
	if destination == "lobby":
		if is_instance_valid(interior_palace_room):
			interior_player.set_physics_process(false)
			interior_player.global_transform = palace_hub_return_transform
			interior_palace_room.queue_free()
			interior_palace_room = null
			interior_palace_room_id = ""
		interior_player.global_position = INTERIOR_WORLD_POSITION + Vector3(0,1.05,0)
		interior_player.velocity = Vector3.ZERO
		interior_player.set_physics_process(true)
		_refresh_palace_interactions()
		return
	if destination == "exit_gate":
		if is_instance_valid(interior_palace_room):
			interior_player.set_physics_process(false)
			interior_player.global_transform = palace_hub_return_transform
			interior_palace_room.queue_free()
			interior_palace_room = null
			interior_palace_room_id = ""
			interior_player.set_physics_process(true)
		interior_player.global_position = INTERIOR_WORLD_POSITION + Vector3(0,1.05,11.2)
		interior_player.velocity = Vector3.ZERO
		_refresh_palace_interactions()
		return
	var portal_names := {"casino":"EuropeanCasinoDoor","vip":"VIPLoungeDoor"}
	if not portal_names.has(destination):
		return
	var hub_portal := interior_root.get_node_or_null(str(portal_names[destination])) as Node3D
	if is_instance_valid(hub_portal):
		await use_palace_portal(hub_portal, interior_player)
func use_palace_portal(portal: Node3D, actor: Node3D) -> void:
	if interior_transition_busy or not is_instance_valid(interior_root) or not is_instance_valid(portal) or not is_instance_valid(actor):
		return
	var body := actor as CharacterBody3D
	if not is_instance_valid(body):
		return
	var destination := str(portal.get_meta("palace_portal_target",""))
	if destination == "city_exit":
		return_from_building_interior()
		return
	var room_paths := {"casino":"res://scenes/palace/european_casino.tscn","vip":"res://scenes/palace/vip_lounge.tscn"}
	if not room_paths.has(destination):
		return
	var portal_side := str(portal.get_meta("palace_portal_side","hub"))
	var center: Vector3 = portal.get_meta("palace_room_center", Vector3.ZERO)
	var door_side := str(portal.get_meta("palace_door_side","south"))
	interior_transition_busy = true
	body.set_physics_process(false)
	_show_interior_loading(false, "interior_loading")
	await get_tree().create_timer(0.35).timeout
	if not is_inside_tree() or not is_instance_valid(interior_root) or not is_instance_valid(body) or not is_instance_valid(portal):
		if is_instance_valid(body):
			body.set_physics_process(true)
		interior_transition_busy = false
		_hide_interior_loading()
		return
	if portal_side == "room":
		if destination != interior_palace_room_id or not is_instance_valid(interior_palace_room):
			body.set_physics_process(true)
			interior_transition_busy = false
			_hide_interior_loading()
			return
		# Return to the exact hub-side position and orientation saved at entry.
		body.global_transform = palace_hub_return_transform
		body.velocity = Vector3.ZERO
		interior_palace_room.queue_free()
		interior_palace_room = null
		interior_palace_room_id = ""
	else:
		# Switching rooms first restores the hub, then releases the previous scene.
		if is_instance_valid(interior_palace_room):
			body.global_transform = palace_hub_return_transform
			interior_palace_room.queue_free()
			interior_palace_room = null
			interior_palace_room_id = ""
		palace_hub_return_transform = body.global_transform
		var packed := load(str(room_paths[destination])) as PackedScene
		if packed == null:
			body.set_physics_process(true)
			interior_transition_busy = false
			_hide_interior_loading()
			push_error("تعذر تحميل قاعة القصر: " + str(room_paths[destination]))
			return
		var instance := packed.instantiate() as Node3D
		if instance == null:
			body.set_physics_process(true)
			interior_transition_busy = false
			_hide_interior_loading()
			push_error("جذر مشهد القصر يجب أن يكون Node3D: " + str(room_paths[destination]))
			return
		instance.position = center
		interior_root.add_child(instance)
		interior_palace_room = instance
		interior_palace_room_id = destination
		var inside_offset := -1.8 if door_side == "south" else 1.8
		body.global_position = INTERIOR_WORLD_POSITION + center + Vector3(0,1.05,4.35 if door_side == "south" else -4.35) + Vector3(0,0,inside_offset)
		body.velocity = Vector3.ZERO
	body.set_physics_process(true)
	interior_transition_busy = false
	if is_instance_valid(palace_navigation_popup):
		palace_navigation_popup.hide()
	_hide_interior_loading()
	_refresh_palace_interactions()


func _refresh_palace_interactions() -> void:
	var manager := get_node_or_null("MissionManager")
	if is_instance_valid(manager):
		manager.call_deferred("_update_interaction_target")
		manager.call_deferred("_update_interaction_hud")

func _create_interior_furnishings(root: Node3D, building_title: String) -> void:
	# أثاث هندسي خفيف ومختلف لكل مبنى، دون صور أو خامات أو مكتبات إضافية.
	if building_title == "المتجر":
		for index in range(3):
			var x := -4.2 + float(index) * 4.2
			_create_box(root, "ShopShelf_%d" % index, Vector3(1.0, 2.5, 3.4), Vector3(x, 1.25, -0.4), Color(0.34, 0.23, 0.13), true)
			for level in range(3):
				_create_box(root, "ShopShelfBand_%d_%d" % [index, level], Vector3(1.08, 0.12, 3.5), Vector3(x, 0.55 + float(level) * 0.78, -0.4), Color(0.82, 0.63, 0.30))
		_create_box(root, "ShopCheckout", Vector3(2.8, 1.0, 1.0), Vector3(0, 0.5, 3.7), Color(0.28, 0.19, 0.12), true)
	elif building_title == "المطعم":
		for index in range(4):
			var x := -3.6 if index % 2 == 0 else 3.6
			var z := -3.8 if index < 2 else 1.0
			_create_box(root, "RestaurantTable_%d" % index, Vector3(2.0, 0.18, 1.6), Vector3(x, 1.0, z), Color(0.40, 0.24, 0.13), true)
			_create_box(root, "RestaurantTableLeg_%d" % index, Vector3(0.22, 0.9, 0.22), Vector3(x, 0.48, z), Color(0.25, 0.18, 0.12), true)
			for side_index in range(2):
				var side: float = -1.0 if side_index == 0 else 1.0
				_create_box(root, "RestaurantSeat_%d_%d" % [index, side_index], Vector3(0.8, 0.85, 0.8), Vector3(x + side * 1.35, 0.42, z), Color(0.18, 0.31, 0.29), true)
		_create_box(root, "RestaurantServingCounter", Vector3(4.0, 1.0, 0.9), Vector3(0, 0.5, -5.1), Color(0.32, 0.19, 0.12), true)
	elif building_title == "مركز التوظيف":
		for index in range(3):
			var x := -4.0 + float(index) * 4.0
			_create_box(root, "EmploymentDesk_%d" % index, Vector3(2.6, 0.95, 1.1), Vector3(x, 0.48, -2.5), Color(0.31, 0.22, 0.14), true)
			_create_box(root, "EmploymentScreen_%d" % index, Vector3(1.0, 0.8, 0.12), Vector3(x, 1.35, -2.9), Color(0.12, 0.29, 0.31))
			_create_box(root, "EmploymentChair_%d" % index, Vector3(0.9, 0.85, 0.9), Vector3(x, 0.42, -0.7), Color(0.20, 0.29, 0.38), true)
		_create_box(root, "EmploymentNoticeBoard", Vector3(4.5, 2.0, 0.18), Vector3(0, 2.4, -6.65), Color(0.16, 0.27, 0.27))
	else:
		_create_box(root, "GenericWaitingBench", Vector3(3.2, 0.55, 0.8), Vector3(0, 0.28, 2.5), Color(0.34, 0.25, 0.16), true)


func _create_interior_staff(root: Node3D, building_title: String) -> void:
	# موظف محلي داخل كل مبنى؛ يستخدم نظام التفاعل الحالي دون إنشاء نظام مكافآت جديد.
	var staff := Node3D.new()
	staff.name = "InteriorServiceStaff"
	staff.set_script(load("res://scripts/service_npc.gd"))
	staff.set("character_name", "صاحب المتجر" if building_title == "المتجر" else "موظف المطعم" if building_title == "المطعم" else "موظف مركز التوظيف")
	staff.set("role_title", "صاحب محل" if building_title == "المتجر" else "موظف مطعم" if building_title == "المطعم" else "مسؤول التوظيف")
	staff.set("name_key", "interior_shop_staff" if building_title == "المتجر" else "interior_restaurant_staff" if building_title == "المطعم" else "interior_employment_staff")
	staff.set("role_key", "interior_shop_role" if building_title == "المتجر" else "interior_restaurant_role" if building_title == "المطعم" else "interior_employment_role")
	staff.set("interaction_key", "interior_shop_dialogue" if building_title == "المتجر" else "interior_restaurant_dialogue" if building_title == "المطعم" else "interior_employment_dialogue")
	staff.set("interaction_radius", 4.8)
	staff.position = Vector3(0, 0, -0.7)
	root.add_child(staff)

func return_from_building_interior() -> void:
	if interior_transition_busy or not is_instance_valid(interior_root):
		return
	# احتفظ بحالة السكوتر عند الخروج؛ يمكن استخدامه داخل المباني وخارجها.
	interior_transition_busy = true
	var body := interior_player
	if is_instance_valid(body) and not body.is_queued_for_deletion():
		body.set_physics_process(false)
	_show_interior_loading(false, "interior_return_loading")
	await get_tree().create_timer(0.65).timeout
	if not is_inside_tree():
		return
	# استعد المدينة حتى لو تعذر استعادة اللاعب؛ لا تترك العالم مخفيًا أو الانتقال مقفولًا.
	_set_city_world_hidden(false)
	if is_instance_valid(body) and not body.is_queued_for_deletion():
		body.global_transform = interior_return_transform
		body.velocity = Vector3.ZERO
		body.set_physics_process(true)
	if is_instance_valid(interior_root):
		interior_root.queue_free()
	interior_root = null
	interior_player = null
	interior_palace_room = null
	interior_palace_room_id = ""
	interior_transition_busy = false
	_set_palace_navigation_visible(false)
	_hide_interior_loading()
	if is_instance_valid(body):
		if is_instance_valid(vehicle_summon_button):
			vehicle_summon_button.visible = true
		if is_instance_valid(scooter_toggle_button):
			scooter_toggle_button.visible = true
	var manager := get_node_or_null("MissionManager")
	if is_instance_valid(manager) and manager.has_method("_update_interaction_target"):
		manager._update_interaction_target()
		manager._update_interaction_hud()


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material

func _create_box(parent: Node3D, name: String, size: Vector3, pos: Vector3, color: Color, collision: bool = false) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = name
	mesh_instance.add_to_group("city_world_geometry")
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _material(color)
	parent.add_child(mesh_instance)
	if collision:
		var body := StaticBody3D.new()
		body.name = name + "Collision"
		body.add_to_group("city_world_geometry")
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.position = pos
		body.add_child(shape_node)
		parent.add_child(body)

func _create_rotated_box(parent: Node3D, name: String, size: Vector3, pos: Vector3, rotation_y: float, color: Color) -> void:
	_create_box(parent, name, size, pos, color)
	var road := parent.get_node_or_null(name) as MeshInstance3D
	if is_instance_valid(road):
		road.rotation.y = rotation_y

func _create_ground() -> void:
	# Keep the approved city terrain and add a full-width northern beach shelf.
	# The open sea begins beyond the shore; no ground slab continues behind it.
	var ground_color := Color(0.34, 0.42, 0.31)
	_create_box(self, "Ground_West", Vector3(160, 1, 1000), Vector3(-190, -0.55, 50), ground_color, true)
	_create_box(self, "Ground_East", Vector3(160, 1, 1000), Vector3(190, -0.55, 50), ground_color, true)
	_create_box(self, "Ground_Center_North", Vector3(220, 1, 418), Vector3(0, -0.55, -131), ground_color, true)
	# Southern land closes the loop below the Nile while leaving the water and race course open.
	_create_box(self, "Ground_Center_South", Vector3(440, 1, 240), Vector3(0, -0.55, 440), ground_color, true)
	# Close the uncovered central southern corridor between the north and south terrain slabs.
	_create_box(self, "Ground_Center_Mid", Vector3(220, 1, 242), Vector3(0, -0.55, 199), ground_color, true)
	# Keep this slab aligned with the adjoining center slabs to prevent sky gaps in the aerial layout.
	_create_box(self, "Ground_North_Beach", Vector3(540, 1, 180), Vector3(0, -0.55, -430), ground_color, true)
	_apply_desert_ground_finish()


func _apply_desert_ground_finish() -> void:
	# One shared procedural material adds restrained sandy variation without extra meshes.
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_disabled;
void fragment() {
	vec2 p = UV * vec2(180.0, 180.0);
	float broad = sin(p.x * 0.071 + sin(p.y * 0.043)) * sin(p.y * 0.059);
	float fine = sin(p.x * 0.71 + p.y * 0.37) * sin(p.y * 0.63 - p.x * 0.29);
	float grain = broad * 0.018 + fine * 0.006;
	vec3 base = vec3(0.36, 0.30, 0.205);
	ALBEDO = clamp(base + vec3(grain, grain * 0.82, grain * 0.52), vec3(0.0), vec3(1.0));
	ROUGHNESS = 1.0;
}
"""
	# Keep the palette earthy and subdued; the material is shared by all existing ground slabs.
	var terrain_material := ShaderMaterial.new()
	terrain_material.shader = shader
	for ground_name in ["Ground_West", "Ground_East", "Ground_Center_North", "Ground_Center_South", "Ground_Center_Mid", "Ground_North_Beach"]:
		var ground := get_node_or_null(ground_name) as MeshInstance3D
		if ground != null:
			ground.material_override = terrain_material

func _create_city() -> void:
	# المباني المرئية تُنشأ من قائمة المدينة المعتمدة في ApprovedCityLayout.
	# شبكة الطرق تمر في الممرات الخالية وبين صفوف المباني، لا عبر بصماتها.

	var road_color := Color(0.12, 0.13, 0.15)
	var side_road_color := Color(0.15, 0.16, 0.17)
	# Royal City Loop: one continuous perimeter route with chamfered turns,
	# keeping the road clear of approved building footprints.
	_create_box(self, "MainRoad_North", Vector3(340, 0.08, 14), Vector3(0, 0.0, -315), road_color)
	_create_box(self, "MainRoad_West", Vector3(14, 0.08, 785), Vector3(-205, 0.0, 112.5), road_color)
	_create_box(self, "MainRoad_East", Vector3(14, 0.08, 785), Vector3(205, 0.0, 112.5), road_color)
	_create_box(self, "MainRoad_South", Vector3(340, 0.08, 14), Vector3(0, 0.0, 540), road_color)
	_create_rotated_box(self, "RoyalLoopRoad_NorthWestTurn", Vector3(14, 0.08, 49.5), Vector3(-187.5, 0.0, -297.5), -PI / 4.0, road_color)
	_create_rotated_box(self, "RoyalLoopRoad_NorthEastTurn", Vector3(14, 0.08, 49.5), Vector3(187.5, 0.0, -297.5), PI / 4.0, road_color)
	_create_rotated_box(self, "RoyalLoopRoad_SouthWestTurn", Vector3(14, 0.08, 49.5), Vector3(-187.5, 0.0, 522.5), PI / 4.0, road_color)
	_create_rotated_box(self, "RoyalLoopRoad_SouthEastTurn", Vector3(14, 0.08, 49.5), Vector3(187.5, 0.0, 522.5), -PI / 4.0, road_color)
	# The beach spur meets the eastern loop; the ship and race bridges remain separate.
	_create_box(self, "BeachAccessRoad_East", Vector3(10, 0.08, 90), Vector3(130, 0.0, 120), road_color)
	_create_box(self, "BeachAccessConnector_East", Vector3(72, 0.08, 10), Vector3(160, 0.0, 120), road_color)
	# The four northern royal-road branches now feed the inner ring; preserve the summit connector.
	_create_box(self, "KingsMountainRingConnector", Vector3(75, 0.08, 10), Vector3(167.5, 0.0, 424), road_color, true)
	# Old internal grid streets, sidewalks, lane dashes, and crosswalks are intentionally
	# omitted. The concentric ring roads and royal central boulevard are authored by
	# CircularCityTransportNetwork; new internal connectors will be planned separately.
	# Preserve the outer loop, beach access, and Kings Summit access above.

func _create_city_pedestrian_network() -> void:
	var sidewalk_color := Color(0.58, 0.51, 0.40)
	var curb_color := Color(0.78, 0.69, 0.53)
	for road_z in [-202.5, -157.5, -67.5, -22.5, 22.5, 67.5, 112.5]:
		for side in [-1.0, 1.0]:
			var walk_z: float = road_z + side * 7.0
			_create_box(self, "Sidewalk_H_%d_%d" % [int(road_z), int(side)], Vector3(264.0, 0.14, 1.7), Vector3(0.0, 0.07, walk_z), sidewalk_color)
			_create_box(self, "Curb_H_%d_%d" % [int(road_z), int(side)], Vector3(264.0, 0.22, 0.16), Vector3(0.0, 0.11, road_z + side * 8.0), curb_color)
	for road_x in [-30.0, 30.0]:
		for side in [-1.0, 1.0]:
			var walk_x: float = road_x + side * 7.0
			_create_box(self, "Sidewalk_V_%d_%d" % [int(road_x), int(side)], Vector3(1.65, 0.14, 177.0), Vector3(walk_x, 0.07, 54.0), sidewalk_color)
			_create_box(self, "Curb_V_%d_%d" % [int(road_x), int(side)], Vector3(0.16, 0.22, 177.0), Vector3(road_x + side * 8.0, 0.11, 54.0), curb_color)
	for road_z in [-202.5, -157.5, -67.5, -22.5, 22.5, 67.5, 112.5]:
		for mark_index in range(12):
			var mark_x := -124.0 + float(mark_index) * 22.0
			_create_box(self, "LaneDash_H_%d_%d" % [int(road_z), mark_index], Vector3(2.4, 0.025, 0.12), Vector3(mark_x, 0.065, road_z), Color(0.91, 0.85, 0.68))
	for road_x in [-30.0, 30.0]:
		for mark_index in range(10):
			var mark_z := -27.0 + float(mark_index) * 16.5
			_create_box(self, "LaneDash_V_%d_%d" % [int(road_x), mark_index], Vector3(0.12, 0.025, 2.4), Vector3(road_x, 0.065, mark_z), Color(0.91, 0.85, 0.68))
	for road_x in [-30.0, 30.0]:
		for road_z in [-202.5, -157.5, -67.5, -22.5, 22.5, 67.5, 112.5]:
			for stripe in range(5):
				var stripe_z: float = road_z - 2.1 + float(stripe) * 1.05
				_create_box(self, "Crosswalk_H_%d_%d_%d" % [int(road_x), int(road_z), stripe], Vector3(3.4, 0.035, 0.42), Vector3(road_x, 0.075, stripe_z), Color(0.88, 0.85, 0.76))
				var stripe_x: float = road_x - 1.8 + float(stripe) * 0.9
				_create_box(self, "Crosswalk_V_%d_%d_%d" % [int(road_x), int(road_z), stripe], Vector3(0.42, 0.035, 3.4), Vector3(stripe_x, 0.075, road_z), Color(0.88, 0.85, 0.76))


func _create_mobile_hud() -> void:
	var layer := CanvasLayer.new()
	layer.name = "MobileHUD"
	add_child(layer)

	var hud_script = load("res://scripts/mobile_hud.gd")
	var touch_hud := Control.new()
	touch_hud.name = "TouchControls"
	touch_hud.set_script(hud_script)
	layer.add_child(touch_hud)
	touch_hud.set("player", get_node_or_null("Player"))

	# إنشاء واجهة المدينة مرة واحدة عند بدء اللعب، لا عند ركوب المركبة.
	if get_node_or_null("CityActionHUD") == null:
		var hud_layer := CanvasLayer.new()
		hud_layer.name = "CityActionHUD"
		hud_layer.set_script(load("res://scripts/city_hud.gd"))
		add_child(hud_layer)

func _set_mobile_hud_active(active: bool) -> void:
	var touch_hud := get_node_or_null("MobileHUD/TouchControls") as Control
	if not is_instance_valid(touch_hud):
		return
	if touch_hud.has_method("_clear_touch_state"):
		touch_hud.call("_clear_touch_state")
	touch_hud.set("controlled_vehicle", city_vehicle if vehicle_occupied else null)
	touch_hud.set("vehicle_driver_enabled", vehicle_occupied and _vehicle_current_seat_id == "driver")
	touch_hud.visible = active


func _create_interactive_buildings() -> void:
	_create_adventure_hub_interaction()
	if AuthoritativeGameServer.is_dedicated_server_requested():
		_add_functional_building(null, "المتجر", "مهمة شراء احتياجات", "تعرّف على المتجر واستلم قائمة احتياجات تجريبية من البوابة.", Vector3(0, 0, 6.4), Color(0.20, 0.48, 0.30), 150, 0, 1)
		_add_functional_building(null, "المطعم", "مهمة توصيل وجبة", "استلم طلب توصيل تجريبي من المطعم.", Vector3(120, 0, -35.4), Color(0.65, 0.30, 0.18), 220, 2, 1)
		_add_functional_building(null, "مركز التوظيف", "مهمة التسجيل في وظيفة", "تعرّف على الوظائف المتاحة وشروط الالتحاق بها.", Vector3(55, 0, -27.6), Color(0.22, 0.34, 0.62), 300, 5, 1)
		_create_job_board("مكتب الوظائف", "استخدم البوابة الخلفية لمركز التوظيف لاختيار إحدى الوظائف السبع المعتمدة: الشحنات، البريد، البيتزا، الصيدلية، الزهور والهدايا، طلبات المنازل، والأمتعة.", Vector3(55, 0, -42.4), Vector3.ZERO, 0, 0, 0, "city_jobs_hub")
		return
	var manager := Node.new()
	manager.name = "MissionManager"
	manager.set_script(load("res://scripts/mission_manager.gd"))
	add_child(manager)
	manager.set("player", get_node_or_null("Player"))
	var daily := Node.new()
	daily.name = "DailyActivities"
	daily.set_script(load("res://scripts/daily_activities.gd"))
	daily.set("player", get_node_or_null("Player"))
	daily.set("mission_manager", manager)
	manager.set("daily_activities", daily)
	var achievements := Node.new()
	achievements.name = "AchievementManager"
	achievements.set_script(load("res://scripts/achievement_manager.gd"))
	achievements.set("player", get_node_or_null("Player"))
	achievements.set("mission_manager", manager)
	manager.set("achievement_manager", achievements)
	daily.set("achievement_manager", achievements)
	add_child(achievements)
	add_child(daily)
	var profile_ui := Node.new()
	profile_ui.name = "ProfileSettings"
	profile_ui.set_script(load("res://scripts/profile_settings.gd"))
	profile_ui.set("mission_manager", manager)
	profile_ui.player = get_node_or_null("Player")
	add_child(profile_ui)

	# Connect the existing clothing shop UI to the service owner interaction.
	var shop := Node.new()
	shop.name = "ShopManager"
	shop.set_script(load("res://scripts/shop_manager.gd"))
	shop.set("mission_manager", manager)
	manager.set("shop_manager", shop)
	add_child(shop)

	_add_functional_building(manager, "المتجر", "مهمة شراء احتياجات", "استخدم البوابة الأمامية لاستلام قائمة احتياجات المتجر التجريبية.", Vector3(0, 0, 12.4), Color(0.20, 0.48, 0.30), 150, 0, 1)
	_add_functional_building(manager, "المطعم", "مهمة توصيل وجبة", "استلم طلب توصيل تجريبي من المطعم. ستصبح أهداف التوصيل الفعلية جزءًا من مرحلة لاحقة.", Vector3(120, 0, -35.4), Color(0.65, 0.30, 0.18), 220, 2, 1)
	_add_functional_building(manager, "مركز التوظيف", "مهمة التسجيل في وظيفة", "استخدم البوابة الأمامية للتسجيل والتعرّف على شروط الالتحاق بالوظائف.", Vector3(55, 0, -27.6), Color(0.22, 0.34, 0.62), 300, 5, 1)
	_create_job_board("مكتب الوظائف", "استخدم البوابة الخلفية لمركز التوظيف لاختيار إحدى الوظائف السبع المعتمدة: الشحنات، البريد، البيتزا، الصيدلية، الزهور والهدايا، طلبات المنازل، والأمتعة.", Vector3(55, 0, -42.4), Vector3.ZERO, 0, 0, 0, "city_jobs_hub")
	_create_service_staff("صاحب المتجر", "صاحب محل", "استخدم البوابة الخلفية لفتح متجر الملابس وشراء الإطلالات المتاحة.", Vector3(0.0, 0, -2.4), "rear")
	_create_service_staff("موظف المطعم", "موظف", "مرحبًا! أستقبل طلبات المطعم وأساعدك في أنشطة التوصيل.", Vector3(127.0, 0, -34.5))
	_create_service_staff("موظف مركز التوظيف", "موظف", "أهلًا بك! يمكنك مراجعة الوظائف المتاحة وشروطها هنا.", Vector3(67.0, 0, -34.5))

func _create_adventure_hub_interaction() -> void:
	# Invisible interaction anchor at the entrance of the existing adventure_center building.
	# No mesh, collision shell, building, map, or world area is added.
	var hub := Node3D.new()
	hub.name = "AdventureHubInteraction"
	hub.set_script(load("res://scripts/building_interaction.gd"))
	hub.building_id = "city_adventure_hub"
	hub.server_activity_id = "city_adventure_rescue"
	hub.building_title = "مركز المغامرات"
	hub.mission_title = "مغامرات المدينة"
	hub.mission_description = "اختر مغامرة من مغامرات المدينة. جميع الأهداف داخل المواقع الموجودة بالفعل."
	hub.activity_list = "مهمة الإنقاذ، الكنز المفقود، الرسالة الغامضة، سباق النجاة"
	hub.reward_money = 0
	hub.reward_chips = 0
	hub.reward_xp = 0
	hub.required_level = 1
	hub.requires_interior = false
	hub.interaction_radius = 4.5
	hub.position = Vector3(-150.0, 0.0, 93.9)
	add_child(hub)


func _add_functional_building(manager: Node, title: String, mission: String, description: String, pos: Vector3, color: Color, reward: int, chips_reward: int, level: int) -> void:
	var building := Node3D.new()
	building.name = "Functional_" + title
	building.set_script(load("res://scripts/building_interaction.gd"))
	building.entrance_side = "front"
	building.building_id = "mission_" + str(title.hash())
	building.server_activity_id = "mission_shop" if title == "المتجر" else ("mission_restaurant" if title == "المطعم" else "mission_employment")
	building.position = pos
	building.building_title = title
	building.mission_title = mission
	building.mission_description = description
	building.reward_money = reward
	building.reward_chips = chips_reward
	building.reward_xp = max(20, int(reward / 5))
	building.required_level = level
	building.requires_interior = false
	add_child(building)
	# Invisible mission anchor for the corresponding approved city building.
	# Visible geometry is supplied by ApprovedCityLayout to avoid duplicate structures.
	if is_instance_valid(manager) and manager.has_method("register_building"):
		manager.register_building(building)


func _create_job_board(title: String, description: String, pos: Vector3, target_offset: Vector3, reward: int, chips_reward: int, xp_reward: int, job_id: String, yaw: float = 0.0) -> void:
	var board := Node3D.new()
	board.name = "JobBoard_" + job_id
	board.set_script(load("res://scripts/job_interaction.gd"))
	board.entrance_side = "rear" if job_id == "city_jobs_hub" else "unspecified"
	board.position = pos
	board.rotation.y = yaw
	board.job_id = job_id
	board.job_title = title
	board.job_description = description
	board.reward_money = reward
	board.reward_chips = chips_reward
	board.reward_xp = xp_reward
	board.target_offset = target_offset
	add_child(board)
	_create_box(board, "JobBoardBase", Vector3(2.4, 1.5, 0.45), Vector3(0, 0.75, 0), Color(0.16, 0.22, 0.28), false)
	_create_box(board, "JobBoardSign", Vector3(2.8, 1.1, 0.16), Vector3(0, 2.05, 0), Color(0.10, 0.22, 0.25), false)
	var board_key := "employment"
	_add_sign_label(board, board_key, Vector3(0, 2.05, -0.12))



func _create_city_signage() -> void:
	# Signposts reuse primitive meshes and point to known prototype destinations.
	_create_direction_signpost("Signpost_Central", Vector3(9, 0, 8), "restaurant", "shop", PI / 2.0)
	# Move roadside signs off the road centerline and turn their faces toward the road.
	_create_direction_signpost("Signpost_Employment", Vector3(59, 0, -38), "employment", "city_center", PI / 2.0)

func _create_direction_signpost(sign_name: String, pos: Vector3, left_key: String, right_key: String, yaw: float = 0.0) -> void:
	var sign_root := Node3D.new()
	sign_root.name = sign_name
	sign_root.position = pos
	sign_root.rotation.y = yaw
	add_child(sign_root)
	_create_box(sign_root, "StonePost", Vector3(0.35, 2.7, 0.35), Vector3(0, 1.35, 0), Color(0.66, 0.52, 0.32), false)
	_create_box(sign_root, "DarkBoard", Vector3(6.2, 1.15, 0.22), Vector3(0, 2.65, 0), Color(0.08, 0.22, 0.23), false)
	_create_box(sign_root, "GoldTopTrim", Vector3(6.3, 0.09, 0.27), Vector3(0, 3.25, 0), Color(0.88, 0.68, 0.30), false)
	_add_sign_label(sign_root, left_key, Vector3(-1.45, 2.65, -0.13), 0.0, "← ")
	_add_sign_label(sign_root, right_key, Vector3(1.45, 2.65, -0.13), 0.0, "→ ")

func _add_sign_label(parent: Node3D, key: String, pos: Vector3, y_rotation: float = 0.0, prefix: String = "") -> void:
	var label := Label3D.new()
	label.name = "SignText_" + key
	label.add_to_group("city_world_geometry")
	label.set_script(load("res://scripts/city_sign_label.gd"))
	label.set("translation_key", key)
	label.set("prefix", prefix)
	label.position = pos
	label.rotation.y = y_rotation
	label.font_size = 48
	label.pixel_size = 0.006
	label.outline_size = 10
	label.modulate = Color(1.0, 0.91, 0.68)
	# Keep text aligned with its physical sign face and directional arrows.
	# Billboard mode made labels rotate independently of the board.
	parent.add_child(label)


func _create_navigation_destinations() -> void:
	var layer := CanvasLayer.new()
	layer.name = "NavigationDestinationsHUD"
	add_child(layer)
	var map_control := Control.new()
	map_control.name = "NavigationDestinations"
	map_control.set_script(load("res://scripts/city_map.gd"))
	map_control.player = get_node_or_null("Player")
	map_control.mission_manager = get_node_or_null("MissionManager")
	layer.add_child(map_control)


func _create_service_staff(display_name: String, role: String, dialogue: String, pos: Vector3, entrance_side: String = "unspecified") -> void:
	var staff := Node3D.new()
	staff.name = "Staff_" + str(display_name.hash())
	staff.set_script(load("res://scripts/service_npc.gd"))
	staff.set("character_name", display_name)
	staff.set("role_title", role)
	staff.set("entrance_side", entrance_side)
	staff.interaction_text = dialogue
	staff.position = pos
	add_child(staff)

func _create_desert_camp() -> void:
	# The royal camp sits on the southern desert shelf, inside the royal boundary road.
	var camp := Node3D.new()
	camp.name = "RoyalDesertCamp"
	camp.position = Vector3(80.0, 0.0, 270.0)
	camp.set_script(load("res://scripts/desert_camp.gd"))
	add_child(camp)

func _create_pyramids_area() -> void:
	# The Giza area sits west of the camp; royal-road exits provide short links to the inner ring.
	var pyramids := Node3D.new()
	pyramids.name = "GizaPyramidsArea"
	pyramids.position = Vector3(-105.0, 0.0, 230.0)
	pyramids.set_script(load("res://scripts/pyramids_area.gd"))
	add_child(pyramids)


# اختيار وضع اللعب مع تسجيل دخول Google والتحقق الخادمي من هوية المؤسس.
var mode_selection_layer: CanvasLayer
var mode_selection_panel: PanelContainer
var mode_status_label: Label
var online_address_input: LineEdit
var game_mode_controls: VBoxContainer
var player_account_status_label: Label
var player_account_button: Button
var player_account_profile_label: Label


func _create_mode_selection_ui() -> void:
	var player := get_node_or_null("Player")
	if is_instance_valid(player):
		player.set_physics_process(false)
		player.set_process(false)

	mode_selection_layer = CanvasLayer.new()
	mode_selection_layer.name = "GameModeSelection"
	mode_selection_layer.layer = 100
	add_child(mode_selection_layer)
	# Connect auth lifecycle even when the founder identity is already cached locally.
	FounderAuthClient.founder_entitlement_received.connect(_on_founder_entitlement_received)
	FounderAuthClient.founder_entitlement_failed.connect(_on_founder_entitlement_failed)
	PlayerAccountAuthClient.request_finished.connect(_on_player_account_request_finished)
	PlayerAccountAuthClient.account_authenticated.connect(_on_player_account_authenticated)
	PlayerAccountAuthClient.session_access_token_changed.connect(_on_player_account_access_token_changed)
	PlayerAccountAuthClient.session_expired.connect(_on_player_account_session_expired)
	PlayerAccountAuthClient.player_profile_ready.connect(_on_player_profile_ready)
	PlayerAccountAuthClient.player_profile_failed.connect(_on_player_profile_failed)
	if PlayerAccountAuthClient.has_active_session():
		_on_player_account_access_token_changed(PlayerAccountAuthClient.get_access_token())
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.025, 0.035, 0.05, 0.94)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mode_selection_layer.add_child(backdrop)

	mode_selection_panel = PanelContainer.new()
	mode_selection_panel.custom_minimum_size = Vector2(360, 590)
	mode_selection_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	mode_selection_panel.position = Vector2(-180, -295)
	mode_selection_panel.add_theme_stylebox_override("panel", _make_mode_panel_style())
	backdrop.add_child(mode_selection_panel)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	mode_selection_panel.add_child(content)

	var heading := Label.new()
	heading.text = "KING OF EGYPT CITY"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 22)
	heading.add_theme_color_override("font_color", Color(0.94, 0.79, 0.43))
	content.add_child(heading)

	player_account_button = Button.new()
	player_account_button.text = "المتابعة باستخدام Google"
	player_account_button.custom_minimum_size.y = 40
	player_account_button.pressed.connect(_on_google_sign_in_pressed)
	content.add_child(player_account_button)
	if PlayerAccountAuthClient.has_active_session():
		player_account_button.text = "Google - الحساب متصل"

	var is_verified_founder := FounderIdentityManager.is_founder
	mode_status_label = Label.new()
	mode_status_label.text = "جارٍ التحقق من هوية المؤسس بالحساب الحالي..." if is_verified_founder else "اختر طريقة اللعب."
	mode_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	mode_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	content.add_child(mode_status_label)


	game_mode_controls = VBoxContainer.new()
	game_mode_controls.add_theme_constant_override("separation", 8)
	content.add_child(game_mode_controls)
	var offline_button := Button.new()
	offline_button.text = "اللعب دون إنترنت"
	offline_button.custom_minimum_size.y = 44
	offline_button.pressed.connect(_select_offline_mode)
	game_mode_controls.add_child(offline_button)
	online_address_input = LineEdit.new()
	online_address_input.placeholder_text = "اسم نطاق خادم WSS الآمن"
	online_address_input.text = str(ProjectSettings.get_setting("network/online/server_address", ""))
	game_mode_controls.add_child(online_address_input)
	var online_button := Button.new()
	online_button.text = "اللعب عبر الإنترنت"
	online_button.custom_minimum_size.y = 44
	online_button.pressed.connect(_select_online_mode)
	game_mode_controls.add_child(online_button)
	game_mode_controls.visible = not is_verified_founder

 
func _on_google_sign_in_pressed() -> void:
	if not PlayerAccountAuthClient.request_google_sign_in():
		if is_instance_valid(mode_status_label):
			mode_status_label.text = "تعذر بدء تسجيل الدخول باستخدام Google."
		return
	if is_instance_valid(mode_status_label):
		mode_status_label.text = "أكمل اختيار حساب Google المرتبط بشخصيتك الأصلية، ثم ستعود إلى اللعبة تلقائيًا."

func _on_player_account_request_finished(success: bool, message: String) -> void:
	if is_instance_valid(mode_status_label):
		mode_status_label.text = message

func _on_player_account_authenticated(user_id: String, email: String) -> void:
	if is_instance_valid(player_account_button):
		player_account_button.text = "Google - الحساب متصل"
	if is_instance_valid(mode_status_label):
		mode_status_label.text = "تم تسجيل الدخول بالحساب %s." % email
	if is_instance_valid(player_account_profile_label):
		player_account_profile_label.text = "معرّف الحساب: " + user_id

func _on_player_account_access_token_changed(access_token: String) -> void:
	var account_id := PlayerAccountAuthClient.get_user_id()
	var account_changed := ProfileConfigStore.get_active_account_id() != account_id
	if account_changed:
		if not ProfileConfigStore.begin_account_switch(account_id):
			push_error("Could not activate the isolated local profile for the authenticated account.")
			return
	else:
		if not ProfileConfigStore.set_active_account(account_id):
			push_error("Could not activate the isolated local profile for the authenticated account.")
			return
	WalletManager.initialize_wallet()
	PlayerSyncClient.set_session_access_token(access_token, account_id)
	if account_changed:
		call_deferred("_reload_scene_for_account_profile")
	else:
		ProfileConfigStore.complete_account_switch()
		if FounderIdentityManager.is_founder and FounderIdentityManager.founder_subject_id != account_id:
			FounderIdentityManager.clear_entitlement()
		# Founder status is checked automatically with the same Google-authenticated player session.
		FounderAuthClient.request_founder_entitlement_with_access_token(access_token)

func _reload_scene_for_account_profile() -> void:
	# Recreate scene managers so mission, achievement, daily, vehicle, and settings state
	# is loaded from the newly selected account file instead of stale in-memory data.
	get_tree().reload_current_scene()

func _on_player_account_session_expired() -> void:
	# A session may expire while the scene is being reloaded for an account switch.
	# Always release the save guard so the selected account profile remains usable offline.
	ProfileConfigStore.complete_account_switch()
	PlayerSyncClient.clear_session_access_token()
	if is_instance_valid(player_account_button):
		player_account_button.text = "المتابعة باستخدام Google"
	if is_instance_valid(mode_status_label):
		mode_status_label.text = "انتهت جلسة الحساب. سجّل الدخول مجددًا باستخدام Google."
	if GameModeManager.is_online_ready():
		_on_mode_status_changed("انتهت جلسة حساب اللاعب؛ تم إنهاء اتصال Online لحماية الحساب.")
		GameModeManager.disconnect_online()

func _on_player_profile_ready(_user_id: String, player_code: String, display_name: String) -> void:
	if is_instance_valid(player_account_profile_label):
		player_account_profile_label.text = "اسم اللاعب: %s\nرمز اللاعب: %s" % [display_name, player_code]

func _on_player_profile_failed(message: String) -> void:
	if is_instance_valid(player_account_profile_label):
		player_account_profile_label.text = message

func _on_founder_entitlement_received(payload: String, signature_base64: String) -> void:
	var parsed_claims: Variant = JSON.parse_string(payload)
	if not (parsed_claims is Dictionary) or str(parsed_claims.get("subject_id", "")) != PlayerAccountAuthClient.get_user_id():
		_on_founder_entitlement_failed("التذكرة لا تخص حساب اللاعب الحالي.")
		return
	if not FounderIdentityManager.accept_signed_entitlement(payload, signature_base64):
		_on_founder_entitlement_failed("رفض الجهاز التذكرة الموقعة أو تعذر حفظها بأمان.")
		return
	if is_instance_valid(game_mode_controls):
		game_mode_controls.visible = true
	if is_instance_valid(mode_status_label):
		mode_status_label.text = "تم التعرف على حساب المؤسس تلقائيًا من Google. يمكنك المتابعة."

func _on_founder_entitlement_failed(message: String) -> void:
	if is_instance_valid(game_mode_controls):
		game_mode_controls.visible = true
	if is_instance_valid(mode_status_label):
		mode_status_label.text = message + " سيتم الدخول كلاعب عادي دون صلاحيات مؤسس."

func _make_mode_panel_style() -> StyleBox:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.085, 0.11, 0.98)
	style.border_color = Color(0.72, 0.55, 0.25, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.set_content_margin_all(18)
	return style

func _select_offline_mode() -> void:
	_release_pending_city_reservation()
	GameModeManager.select_offline()
	_enter_selected_game_mode()

func _select_online_mode() -> void:
	if bool(ProjectSettings.get_setting("network/online/session_directory_enabled", false)):
		_request_city_session_matchmaking()
		return
	var address := online_address_input.text.strip_edges()
	if address.is_empty():
		mode_status_label.text = "أدخل اسم نطاق خادم WSS الآمن بعد تجهيز شهادة TLS."
		return
	mode_status_label.text = "جارٍ إنشاء اتصال آمن والتحقق من حساب اللاعب..."
	GameModeManager.connect_online(address, 2456)


func _request_city_session_matchmaking() -> void:
	if is_instance_valid(_city_matchmaking_request):
		mode_status_label.text = "جارٍ البحث عن جلسة مدينة مناسبة بالفعل."
		return
	var access_token := PlayerAccountAuthClient.get_access_token()
	var base_url := str(ProjectSettings.get_setting("founder/auth/api_base_url", "")).strip_edges().trim_suffix("/")
	var publishable_key := str(ProjectSettings.get_setting("founder/auth/publishable_key", "")).strip_edges()
	if access_token.is_empty() or not base_url.begins_with("https://") or publishable_key.is_empty():
		mode_status_label.text = "سجّل الدخول أولًا، ثم أعد محاولة العثور على جلسة المدينة."
		return
	var preferred_region := str(ProjectSettings.get_setting("network/online/preferred_region", "egypt")).strip_edges().to_lower()
	var payload := {"action": "matchmake", "preferred_region": preferred_region}
	var request := HTTPRequest.new()
	request.timeout = 10.0
	add_child(request)
	_city_matchmaking_request = request
	request.request_completed.connect(_on_city_matchmaking_completed.bind(request))
	var headers := PackedStringArray([
		"Content-Type: application/json",
		"apikey: " + publishable_key,
		"Authorization: Bearer " + access_token
	])
	var error := request.request(base_url + "/functions/v1/city-session-directory", headers, HTTPClient.METHOD_POST, JSON.stringify(payload))
	if error != OK:
		_city_matchmaking_request = null
		request.queue_free()
		mode_status_label.text = "تعذر بدء البحث عن جلسة المدينة. حاول مرة أخرى."


func _on_city_matchmaking_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest) -> void:
	if _city_matchmaking_request == request:
		_city_matchmaking_request = null
	if is_instance_valid(request):
		request.queue_free()
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		mode_status_label.text = "تعذر العثور على جلسة مدينة متاحة أو أن خدمة الجلسات غير مفعلة."
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary) or str(parsed.get("status", "")) != "assigned":
		mode_status_label.text = "لا توجد جلسة مدينة متاحة حاليًا. حاول بعد قليل."
		return
	var endpoint := str(parsed.get("endpoint", "")).strip_edges()
	var reservation_id := str(parsed.get("reservation_id", "")).strip_edges()
	var reservation_regex := RegEx.new()
	reservation_regex.compile("^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[1-5][0-9a-fA-F]{3}-[89abAB][0-9a-fA-F]{3}-[0-9a-fA-F]{12}$")
	if reservation_regex.search(reservation_id) == null:
		mode_status_label.text = "استجابة دليل الجلسات غير صالحة؛ تم إيقاف الاتصال للحماية."
		return
	_pending_city_reservation_id = reservation_id
	if not endpoint.begins_with("wss://"):
		mode_status_label.text = "عنوان جلسة المدينة غير آمن؛ تم إيقاف الاتصال."
		_release_pending_city_reservation()
		return
	mode_status_label.text = "تم العثور على جلسة مناسبة. جارٍ الاتصال الآمن بالمدينة..."
	GameModeManager.connect_online(endpoint, 2456)


func _release_pending_city_reservation() -> void:
	if _pending_city_reservation_id.is_empty():
		return
	var reservation_id := _pending_city_reservation_id
	_pending_city_reservation_id = ""
	var access_token := PlayerAccountAuthClient.get_access_token()
	var base_url := str(ProjectSettings.get_setting("founder/auth/api_base_url", "")).strip_edges().trim_suffix("/")
	var publishable_key := str(ProjectSettings.get_setting("founder/auth/publishable_key", "")).strip_edges()
	if access_token.is_empty() or not base_url.begins_with("https://") or publishable_key.is_empty():
		push_warning("تعذر تحرير حجز جلسة المدينة من العميل؛ سينتهي تلقائيًا عند انتهاء مهلته.")
		return
	var request := HTTPRequest.new()
	request.timeout = 8.0
	add_child(request)
	request.request_completed.connect(_on_city_reservation_release_completed.bind(request))
	var headers := PackedStringArray([
		"Content-Type: application/json",
		"apikey: " + publishable_key,
		"Authorization: Bearer " + access_token
	])
	var payload := {"action": "release", "reservation_id": reservation_id}
	var error := request.request(base_url + "/functions/v1/city-session-directory", headers, HTTPClient.METHOD_POST, JSON.stringify(payload))
	if error != OK:
		request.queue_free()
		push_warning("تعذر إرسال طلب تحرير حجز جلسة المدينة؛ سينتهي تلقائيًا عند انتهاء مهلته.")


func _on_city_reservation_release_completed(result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray, request: HTTPRequest) -> void:
	if is_instance_valid(request):
		request.queue_free()
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200 or not (parsed is Dictionary) or str(parsed.get("status", "")) not in ["released", "not_found"]:
		push_warning("لم يؤكد دليل الجلسات تحرير الحجز؛ ستنهيه مهلة الحجز تلقائيًا.")

func _enter_selected_game_mode() -> void:
	if is_instance_valid(mode_selection_layer):
		mode_selection_layer.visible = false
	var player := get_node_or_null("Player")
	if is_instance_valid(player):
		player.set_process(true)
		player.set_physics_process(true)

func _on_mode_status_changed(message: String) -> void:
	if is_instance_valid(mode_status_label):
		mode_status_label.text = message

func _on_mode_connected() -> void:
	var access_token := PlayerAccountAuthClient.get_access_token()
	if access_token.is_empty():
		_on_mode_status_changed("سجّل الدخول إلى حساب اللاعب قبل دخول Online.")
		GameModeManager.disconnect_online()
		return
	AuthoritativeGameServer.authenticate_player.rpc_id(1, access_token, _pending_city_reservation_id)


func _on_player_access_token_changed(access_token: String) -> void:
	if GameModeManager.is_online_ready() and not access_token.is_empty():
		AuthoritativeGameServer.authenticate_player.rpc_id(1, access_token, _pending_city_reservation_id)


func _on_remote_players_received(players: Array) -> void:
	if not GameModeManager.is_online_ready():
		return
	var active_peer_ids: Dictionary = {}
	for player_variant in players:
		if not (player_variant is Dictionary):
			continue
		var player_data: Dictionary = player_variant
		var peer_id := int(player_data.get("peer_id", 0))
		var player_position: Variant = player_data.get("position", null)
		var player_rotation: Variant = player_data.get("rotation_y", 0.0)
		var player_velocity: Variant = player_data.get("velocity", null)
		var active_emote := str(player_data.get("active_emote", ""))
		var emote_remaining := float(player_data.get("emote_remaining", 0.0))
		var is_sitting := bool(player_data.get("is_sitting", false))
		if peer_id <= 0 or peer_id == multiplayer.get_unique_id():
			continue
		if not (player_position is Vector3) or not (player_velocity is Vector3):
			continue
		if not (player_rotation is float or player_rotation is int):
			continue
		active_peer_ids[peer_id] = true
		var remote_view: Node3D = _remote_player_views.get(peer_id) as Node3D
		if not is_instance_valid(remote_view):
			remote_view = RemotePlayerVisual.new() as Node3D
			remote_view.name = "RemotePlayer_%d" % peer_id
			add_child(remote_view)
			_remote_player_views[peer_id] = remote_view
		var is_jet_ski_riding := bool(player_data.get("is_jet_ski_riding", false))
		var jet_ski_position: Variant = player_data.get("jet_ski_position", Vector3.ZERO)
		var jet_ski_rotation: Variant = player_data.get("jet_ski_rotation_y", 0.0)
		if not (jet_ski_position is Vector3) or not (jet_ski_rotation is float or jet_ski_rotation is int):
			is_jet_ski_riding = false
		remote_view.call("apply_snapshot", player_position, float(player_rotation), player_velocity, active_emote, emote_remaining, is_sitting, is_jet_ski_riding, jet_ski_position if jet_ski_position is Vector3 else Vector3.ZERO, float(jet_ski_rotation) if jet_ski_rotation is float or jet_ski_rotation is int else 0.0)
	for peer_id_variant in _remote_player_views.keys():
		var peer_id := int(peer_id_variant)
		if not active_peer_ids.has(peer_id):
			var stale_view := _remote_player_views[peer_id] as Node3D
			if is_instance_valid(stale_view):
				stale_view.queue_free()
			_remote_player_views.erase(peer_id)



func _on_shared_vehicles_received(vehicles: Array) -> void:
	var active_vehicle_keys: Dictionary = {}
	var local_peer_id := multiplayer.get_unique_id()
	for record_variant in vehicles:
		if not (record_variant is Dictionary):
			continue
		var record: Dictionary = record_variant
		var vehicle_key := str(record.get("vehicle_key", ""))
		var position: Variant = record.get("position", null)
		var rotation_variant: Variant = record.get("rotation_y", null)
		if vehicle_key.is_empty() or not (position is Vector3) or not (rotation_variant is float or rotation_variant is int):
			continue
		var vehicle_view := _shared_vehicle_views.get(vehicle_key) as CharacterBody3D
		if not is_instance_valid(vehicle_view):
			vehicle_view = load("res://scenes/vehicle.tscn").instantiate() as CharacterBody3D
			if not is_instance_valid(vehicle_view):
				continue
			vehicle_view.name = "RemoteSharedVehicle_%s" % vehicle_key.sha256_text().substr(0, 10)
			add_child(vehicle_view)
			vehicle_view.set_physics_process(false)
			vehicle_view.collision_layer = 0
			vehicle_view.collision_mask = 0
			var hud := vehicle_view.get_node_or_null("VehicleHUDLayer")
			if is_instance_valid(hud):
				hud.visible = false
				hud.process_mode = Node.PROCESS_MODE_DISABLED
			var camera_pivot := vehicle_view.get_node_or_null("VehicleCameraPivot")
			if is_instance_valid(camera_pivot):
				camera_pivot.process_mode = Node.PROCESS_MODE_DISABLED
			_shared_vehicle_views[vehicle_key] = vehicle_view
		var replicated_vehicle_id := str(record.get("vehicle_id", ""))
		if not replicated_vehicle_id.is_empty():
			vehicle_view.call("set_vehicle_model", replicated_vehicle_id)
		vehicle_view.global_position = position
		vehicle_view.rotation.y = float(rotation_variant)
		vehicle_view.set_meta("shared_vehicle_key", vehicle_key)
		var seats_variant: Variant = record.get("seats", {})
		var seats: Dictionary = seats_variant if seats_variant is Dictionary else {}
		vehicle_view.set_meta("shared_vehicle_seats", seats.duplicate(true))
		vehicle_view.set_meta("owner_peer_id", int(record.get("owner_peer_id", 0)))
		var local_seat := ""
		for seat_variant in seats.keys():
			if int(seats[seat_variant]) == local_peer_id:
				local_seat = str(seat_variant)
				break
		if not local_seat.is_empty():
			_apply_online_vehicle_seat(vehicle_view, vehicle_key, local_seat)
		elif _online_shared_vehicle_key == vehicle_key and vehicle_occupied:
			_finish_online_vehicle_exit(vehicle_view)
		active_vehicle_keys[vehicle_key] = true
	for key_variant in _shared_vehicle_views.keys():
		var key := str(key_variant)
		if not active_vehicle_keys.has(key):
			var stale_view := _shared_vehicle_views[key] as Node3D
			if is_instance_valid(stale_view):
				stale_view.queue_free()
			_shared_vehicle_views.erase(key)

func _clear_remote_player_views() -> void:
	for remote_view_variant in _remote_player_views.values():
		var remote_view := remote_view_variant as Node3D
		if is_instance_valid(remote_view):
			remote_view.queue_free()
	_remote_player_views.clear()


func _on_player_server_authenticated(success: bool, message: String) -> void:
	_on_mode_status_changed(message)
	if success and GameModeManager.confirm_online_authentication():
		_enter_selected_game_mode()
	else:
		GameModeManager.disconnect_online()

func _on_shared_vehicle_request_result_received(success: bool, action: String, vehicle_key: String, message: String) -> void:
	_on_mode_status_changed(message)
	if action == "spawn" or action == "seat":
		_online_vehicle_request_pending = false
		_online_driver_promotion_pending = false
	if not success:
		return
	if action == "leave":
		var view := _shared_vehicle_views.get(vehicle_key) as CharacterBody3D
		if is_instance_valid(view):
			_finish_online_vehicle_exit(view)


func _apply_online_vehicle_seat(view: CharacterBody3D, vehicle_key: String, seat_id: String) -> void:
	var player := get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player) or not is_instance_valid(view):
		return
	if not vehicle_occupied:
		_player_saved_collision_layer = player.collision_layer
		_player_saved_collision_mask = player.collision_mask
	city_vehicle = view
	_online_shared_vehicle_key = vehicle_key
	_online_shared_vehicle_seat = seat_id
	vehicle_occupied = true
	_vehicle_current_seat_id = seat_id
	player.set_mobile_move(Vector2.ZERO)
	player.set_mobile_sprint(false)
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)
	player.collision_layer = 0
	player.collision_mask = 0
	player.global_position = view.global_position
	var marker := view.get_node_or_null("SeatMarkers/" + seat_id) as Marker3D
	if is_instance_valid(marker):
		player.global_transform = marker.global_transform
	var avatar_visual := player.get_node_or_null("AvatarVisual")
	if is_instance_valid(avatar_visual) and avatar_visual.has_method("set_motion_state"):
		avatar_visual.call("set_motion_state", "sit", 0.0)
	var hud_layer := view.get_node_or_null("VehicleHUDLayer") as CanvasLayer
	var hud := view.get_node_or_null("VehicleHUDLayer/VehicleHUD") as Control
	var is_driver := seat_id == "driver" and int(view.get_meta("owner_peer_id", multiplayer.get_unique_id())) == multiplayer.get_unique_id()
	view.set_meta("shared_vehicle_local_driver", is_driver)
	if is_instance_valid(hud_layer):
		hud_layer.visible = is_driver
		hud_layer.process_mode = Node.PROCESS_MODE_INHERIT if is_driver else Node.PROCESS_MODE_DISABLED
	if is_instance_valid(hud):
		hud.visible = is_driver
		if not is_driver and hud.has_method("_clear_controls"):
			hud.call("_clear_controls")
	view.set_physics_process(false)
	view.collision_layer = 0
	view.collision_mask = 0
	var vehicle_camera := view.get_node_or_null("VehicleCameraPivot/SpringArm3D/VehicleCamera") as Camera3D
	var player_camera := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
	if is_instance_valid(vehicle_camera):
		vehicle_camera.current = is_driver
	if is_instance_valid(player_camera):
		player_camera.current = not is_driver
	_set_mobile_hud_active(false)
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.visible = true
		vehicle_interaction_button.text = "🚪↗"
	if is_instance_valid(vehicle_summon_button):
		vehicle_summon_button.visible = false


func _finish_online_vehicle_exit(view: CharacterBody3D) -> void:
	var player := get_node_or_null("Player") as CharacterBody3D
	if is_instance_valid(player):
		var side := view.global_transform.basis.x.normalized()
		player.global_position = view.global_position + side * 2.2 + Vector3.UP * 0.15
		player.velocity = Vector3.ZERO
		var avatar_visual := player.get_node_or_null("AvatarVisual")
		if is_instance_valid(avatar_visual) and avatar_visual.has_method("set_motion_state"):
			avatar_visual.call("set_motion_state", "idle", 0.0)
		player.collision_layer = _player_saved_collision_layer
		player.collision_mask = _player_saved_collision_mask
		player.set_physics_process(true)
		var player_camera := player.get_node_or_null("CameraPivot/SpringArm3D/Camera3D") as Camera3D
		if is_instance_valid(player_camera):
			player_camera.current = true
	var vehicle_camera := view.get_node_or_null("VehicleCameraPivot/SpringArm3D/VehicleCamera") as Camera3D
	if is_instance_valid(vehicle_camera):
		vehicle_camera.current = false
	var hud := view.get_node_or_null("VehicleHUDLayer/VehicleHUD") as Control
	if is_instance_valid(hud) and hud.has_method("_clear_controls"):
		hud.call("_clear_controls")
	var hud_layer := view.get_node_or_null("VehicleHUDLayer") as CanvasLayer
	if is_instance_valid(hud_layer):
		hud_layer.visible = false
	vehicle_occupied = false
	city_vehicle = null
	_online_shared_vehicle_key = ""
	_online_shared_vehicle_seat = ""
	_online_driver_promotion_pending = false
	_online_vehicle_request_pending = false
	_vehicle_current_seat_id = ""
	_set_mobile_hud_active(true)
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.visible = false
	if is_instance_valid(vehicle_summon_button):
		vehicle_summon_button.visible = true


func _try_promote_online_vehicle_passenger_to_driver() -> void:
	if not vehicle_occupied or _online_shared_vehicle_seat == "driver" or _online_driver_promotion_pending or not is_instance_valid(city_vehicle):
		return
	if int(city_vehicle.get_meta("owner_peer_id", 0)) != multiplayer.get_unique_id():
		return
	var touch_hud := get_node_or_null("MobileHUD")
	if not is_instance_valid(touch_hud):
		return
	var joystick: Variant = touch_hud.get("joystick_vector")
	if joystick is Vector2 and joystick.length() > 0.16:
		_online_driver_promotion_pending = true
		_online_vehicle_request_pending = true
		AuthoritativeGameServer.request_shared_vehicle_seat(_online_shared_vehicle_key, "driver")


func _request_enter_nearest_online_vehicle() -> bool:
	if _online_vehicle_request_pending or vehicle_occupied:
		return false
	var player := get_node_or_null("Player") as CharacterBody3D
	if not is_instance_valid(player):
		return false
	var nearest_key := ""
	var nearest_view: CharacterBody3D
	var nearest_distance := 5.0
	var nearest_seat := ""
	for key_variant in _shared_vehicle_views.keys():
		var key := str(key_variant)
		var view := _shared_vehicle_views[key] as CharacterBody3D
		if not is_instance_valid(view):
			continue
		var vehicle_distance := player.global_position.distance_to(view.global_position)
		if vehicle_distance > 5.0:
			continue
		var seats_variant: Variant = view.get_meta("shared_vehicle_seats", {})
		var seats: Dictionary = seats_variant if seats_variant is Dictionary else {}
		for candidate in ["front_passenger", "rear_left", "rear_right"]:
			if seats.has(candidate):
				continue
			var marker := view.get_node_or_null("SeatMarkers/" + candidate) as Marker3D
			if not is_instance_valid(marker):
				continue
			var seat_distance := player.global_position.distance_to(marker.global_position)
			if seat_distance >= nearest_distance:
				continue
			nearest_key = key
			nearest_view = view
			nearest_distance = seat_distance
			nearest_seat = candidate
	if nearest_key.is_empty() or not is_instance_valid(nearest_view):
		return false
	_online_vehicle_request_pending = true
	AuthoritativeGameServer.request_shared_vehicle_seat(nearest_key, nearest_seat)
	return true


func _update_online_vehicle_controls() -> void:
	_try_promote_online_vehicle_passenger_to_driver()
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.visible = true
		vehicle_interaction_button.text = "🚪↗"
		vehicle_interaction_button.tooltip_text = "النزول من السيارة" if CityLanguage.get_language() == "ar" else "Exit vehicle"


func _update_online_vehicle_proximity_controls() -> void:
	var player := get_node_or_null("Player") as CharacterBody3D
	var near_vehicle := false
	if is_instance_valid(player):
		for view_variant in _shared_vehicle_views.values():
			var view := view_variant as CharacterBody3D
			if is_instance_valid(view) and player.global_position.distance_to(view.global_position) <= 5.0:
				near_vehicle = true
				break
	if is_instance_valid(vehicle_interaction_button):
		vehicle_interaction_button.visible = near_vehicle
		vehicle_interaction_button.text = "🚗
↗" if near_vehicle else "🚪↗"
		vehicle_interaction_button.tooltip_text = "ركوب سيارة صديق" if CityLanguage.get_language() == "ar" else "Enter nearby car"


func _clear_shared_vehicle_views() -> void:
	for view_variant in _shared_vehicle_views.values():
		var view := view_variant as Node3D
		if is_instance_valid(view):
			view.queue_free()
	_shared_vehicle_views.clear()


func _on_mode_disconnected() -> void:
	_clear_remote_player_views()
	_clear_shared_vehicle_views()
	if jet_ski_occupied:
		_exit_player_jet_ski()
	_release_pending_city_reservation()
	# أعد نافذة اختيار الوضع بعد فقد الخادم، ولا تحوّل الجلسة تلقائيًا إلى Offline.
	var player := get_node_or_null("Player")
	if is_instance_valid(player):
		player.set_process(false)
		player.set_physics_process(false)
	if is_instance_valid(mode_selection_layer):
		mode_selection_layer.visible = true


func _create_founder_update_panel() -> void:
	# لوحة المؤسس مستقلة عن واجهة اللاعب العادية، ولا تظهر إلا بعد التحقق من تذكرة المؤسس.
	var panel_script := load("res://scripts/founder_update_panel.gd") as Script
	if panel_script == null:
		push_warning("تعذر تحميل لوحة إدارة تحديثات المؤسس.")
		return
	var panel := CanvasLayer.new()
	panel.name = "FounderUpdateManagement"
	panel.set_script(panel_script)
	add_child(panel)


func _create_european_vip_slot_machines(root: Node3D, room_center: Vector3) -> void:
	# استبدال مجسمات الـplaceholder الثلاثة بماكينات سلوت ذات مقاعد وتفاعل جلوس.
	var slot_script := load("res://scripts/arcade_slot_machine.gd") as Script
	if slot_script == null:
		push_warning("تعذر تحميل مشهد ماكينة السلوت الملكية.")
		return
	var machines := [
		{"id":"vip_royal_classic", "title":"Royal Classic", "subtitle":"ROYAL SLOT", "accent":Color(0.82,0.62,0.25), "body":Color(0.055,0.075,0.09), "offset":Vector3(-3.2,0,-1.35)},
		{"id":"vip_diamond_royale", "title":"Diamond Royale", "subtitle":"DIAMOND VIP", "accent":Color(0.55,0.82,0.92), "body":Color(0.035,0.07,0.12), "offset":Vector3(0,0,-1.35)},
		{"id":"vip_golden_crown", "title":"Golden Crown", "subtitle":"ROYAL JACKPOT", "accent":Color(0.92,0.72,0.28), "body":Color(0.12,0.055,0.035), "offset":Vector3(3.2,0,-1.35)}
	]
	for definition in machines:
		var machine := Node3D.new()
		machine.name = str(definition["id"])
		machine.set_script(slot_script)
		machine.set("machine_id", str(definition["id"]))
		machine.set("zone_id", "european_vip_casino")
		machine.set("machine_title", str(definition["title"]))
		machine.set("machine_subtitle", str(definition["subtitle"]))
		machine.set("accent_color", definition["accent"])
		machine.set("body_color", definition["body"])
		machine.position = room_center + definition["offset"]
		root.add_child(machine)
