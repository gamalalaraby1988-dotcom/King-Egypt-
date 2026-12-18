extends SceneTree

const ShopAssetDiscovery = preload("res://scripts/shop_asset_discovery.gd")
const VehicleStoreManagerScript = preload("res://scripts/vehicle_store_manager.gd")

func _initialize() -> void:
	call_deferred("_run_contract")

func _run_contract() -> void:
	var packed := load("res://scenes/shop_vehicle_showroom.tscn") as PackedScene
	if packed == null:
		_fail("showroom scene did not load")
		return
	var vehicle_store := VehicleStoreManagerScript.new()
	var catalog: Dictionary = vehicle_store.get_catalog()
	var discovered: Array[Dictionary] = ShopAssetDiscovery.discover_vehicle_assets(catalog)
	var catalogued_count := 0
	for entry in discovered:
		if bool(entry.get("catalogued", false)):
			catalogued_count += 1
	if catalogued_count != 6:
		_fail("expected six catalog-backed vehicle assets, discovered " + str(catalogued_count))
		return
	if discovered.size() < catalogued_count:
		_fail("unregistered vehicle assets were not included as preview candidates")
		return
	var showroom := packed.instantiate()
	root.add_child(showroom)
	await process_frame
	while showroom._loading:
		await process_frame
	var camera := showroom.get_node_or_null("VehicleShowroomCamera") as Camera3D
	if not is_instance_valid(camera) or not camera.current:
		_fail("vehicle showroom camera is missing or not current")
		return
	if showroom.get_node_or_null("RoyalVehiclePlatform") == null:
		_fail("royal vehicle platform is missing")
		return
	for entry in discovered:
		var vehicle_id := str(entry.get("id", ""))
		var loaded: bool = await showroom.select_vehicle_for_preview(vehicle_id)
		if not loaded:
			_fail("vehicle model failed to load: " + vehicle_id)
			return
		var vehicle_root: Node3D = showroom.vehicle_root
		if not is_instance_valid(vehicle_root):
			_fail("vehicle preview root is missing after selection: " + vehicle_id)
			return
		var mesh_count := ShopAssetDiscovery.count_renderable_meshes(vehicle_root)
		print("VEHICLE_DIAGNOSTIC id=", vehicle_id, " meshes=", mesh_count)
		if mesh_count < 1:
			_fail("vehicle preview has no renderable mesh instances: " + vehicle_id)
			return
	print("SHOP_VEHICLE_SHOWROOM_RESULT status=passed catalogued=", catalogued_count, " discovered=", discovered.size())
	root.remove_child(showroom)
	showroom.free()
	vehicle_store.free()
	await process_frame
	quit(0)

func _fail(reason: String) -> void:
	push_error("SHOP_VEHICLE_SHOWROOM_RESULT status=failed reason=" + reason)
	quit(1)
