extends Node3D
## Independent 3D preview for catalog vehicles that have real GLB assets.
## Preview-only: never purchases, changes ownership, or changes selected vehicle.

const ShopAssetDiscovery = preload("res://scripts/shop_asset_discovery.gd")
const VehicleStoreManagerScript = preload("res://scripts/vehicle_store_manager.gd")
const DISPLAY_HEIGHT := 2.15

var vehicle_root: Node3D
var camera: Camera3D
var info_label: Label
var _touch_index := -1
var _last_pointer := Vector2.ZERO
var _loading := false
var _vehicle_entries: Array[Dictionary] = []
var _vehicle_catalog: Dictionary = {}
var _vehicle_store: Node

func _exit_tree() -> void:
	if is_instance_valid(_vehicle_store):
		_vehicle_store.free()
		_vehicle_store = null

func _ready() -> void:
	_vehicle_store = VehicleStoreManagerScript.new()
	_vehicle_catalog = _vehicle_store.get_catalog()
	_vehicle_entries = ShopAssetDiscovery.discover_vehicle_assets(_vehicle_catalog)
	_build_stage()
	_build_camera()
	_build_ui()
	if _vehicle_entries.is_empty():
		info_label.text = "لا توجد سيارات اجتازت اكتشاف الأصول بعد."
		return
	await select_vehicle_for_preview(str(_vehicle_entries[0].get("id", "")))

func _build_stage() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#090a0d")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d8c69a")
	environment.ambient_light_energy = 0.7
	world.environment = environment
	add_child(world)
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-35.0, -28.0, 0.0)
	key_light.light_color = Color("#ffe2ae")
	key_light.light_energy = 1.35
	key_light.shadow_enabled = true
	add_child(key_light)
	var fill_light := OmniLight3D.new()
	fill_light.position = Vector3(-3.0, 2.8, 3.0)
	fill_light.light_color = Color("#8da7d5")
	fill_light.light_energy = 0.8
	fill_light.omni_range = 10.0
	add_child(fill_light)
	var platform := MeshInstance3D.new()
	platform.name = "RoyalVehiclePlatform"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 2.0
	cylinder.bottom_radius = 2.0
	cylinder.height = 0.16
	platform.mesh = cylinder
	platform.position.y = 0.04
	var dark_gold := StandardMaterial3D.new()
	dark_gold.albedo_color = Color("#17130c")
	dark_gold.metallic = 0.82
	dark_gold.roughness = 0.24
	platform.material_override = dark_gold
	add_child(platform)
	var ring := MeshInstance3D.new()
	ring.name = "VehiclePlatformGoldRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 1.94
	torus.outer_radius = 2.02
	torus.rings = 64
	torus.ring_segments = 12
	ring.mesh = torus
	ring.position.y = 0.13
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#d5aa55")
	gold.metallic = 0.9
	gold.roughness = 0.2
	ring.material_override = gold
	add_child(ring)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "VehicleShowroomCamera"
	camera.position = Vector3(4.8, 3.0, 6.2)
	camera.fov = 42.0
	camera.current = true
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.8, 0.0), Vector3.UP)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "VehicleShowroomUI"
	add_child(layer)
	var heading := Label.new()
	heading.name = "VehicleShowroomHeading"
	heading.text = "معرض السيارات  |  VEHICLE SHOWROOM"
	heading.position = Vector2(22.0, 16.0)
	heading.add_theme_font_size_override("font_size", 23)
	heading.add_theme_color_override("font_color", Color("#e4bd70"))
	layer.add_child(heading)
	info_label = Label.new()
	info_label.name = "VehicleInfo"
	info_label.position = Vector2(22.0, 52.0)
	info_label.add_theme_font_size_override("font_size", 17)
	info_label.add_theme_color_override("font_color", Color("#eee6d5"))
	info_label.text = "جارٍ اكتشاف السيارات..."
	layer.add_child(info_label)
	var hint := Label.new()
	hint.name = "VehicleRotationHint"
	hint.text = "اسحب بإصبعك لتدوير السيارة"
	hint.position = Vector2(22.0, 82.0)
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color("#c9c1b2"))
	layer.add_child(hint)
	var selector := HBoxContainer.new()
	selector.name = "VehicleSelector"
	selector.position = Vector2(18.0, 122.0)
	selector.add_theme_constant_override("separation", 6)
	layer.add_child(selector)
	for entry in _vehicle_entries:
		var vehicle_id := str(entry.get("id", ""))
		var offer: Dictionary = _vehicle_catalog.get(vehicle_id, {})
		var button := Button.new()
		button.text = str(offer.get("name", vehicle_id))
		button.custom_minimum_size = Vector2(112.0, 42.0)
		button.add_theme_color_override("font_color", Color("#f1d28d"))
		button.pressed.connect(func() -> void: select_vehicle_for_preview(vehicle_id))
		selector.add_child(button)

func select_vehicle_for_preview(vehicle_id: String) -> bool:
	if _loading:
		return false
	var asset_path := ""
	for entry in _vehicle_entries:
		if str(entry.get("id", "")) == vehicle_id:
			asset_path = str(entry.get("path", ""))
			break
	if asset_path.is_empty() or not FileAccess.file_exists(asset_path):
		return false
	_loading = true
	if is_instance_valid(vehicle_root):
		vehicle_root.queue_free()
		vehicle_root = null
	var gltf := GLTFDocument.new()
	var gltf_state := GLTFState.new()
	var import_error: Error = gltf.append_from_file(asset_path, gltf_state)
	if import_error != OK:
		info_label.text = "تعذر تحميل المجسم: " + vehicle_id
		_loading = false
		push_error("VEHICLE_SHOWROOM: failed to parse " + asset_path + " error=" + str(import_error))
		return false
	var generated_scene := gltf.generate_scene(gltf_state)
	if generated_scene == null:
		info_label.text = "تعذر إنشاء مشهد السيارة."
		_loading = false
		return false
	vehicle_root = generated_scene as Node3D
	if vehicle_root == null:
		_loading = false
		return false
	vehicle_root.name = "VehiclePreview_" + vehicle_id
	add_child(vehicle_root)
	await get_tree().process_frame
	_fit_vehicle_to_platform()
	var offer: Dictionary = _vehicle_catalog.get(vehicle_id, {})
	var price := int(offer.get("price", -1))
	var price_text := "السعر غير معتمد — الشراء مغلق" if price < 0 else "السعر المعتمد: %d" % price
	info_label.text = "%s  |  %s  |  معاينة فقط" % [str(offer.get("name", vehicle_id)), price_text]
	_loading = false
	return ShopAssetDiscovery.count_renderable_meshes(vehicle_root) > 0

func _fit_vehicle_to_platform() -> void:
	if not is_instance_valid(vehicle_root):
		return
	var has_bounds := false
	var bounds := AABB()
	var pending: Array[Node] = [vehicle_root]
	while not pending.is_empty():
		var node: Node = pending.pop_back()
		if node is MeshInstance3D:
			var mesh_instance := node as MeshInstance3D
			if mesh_instance.mesh != null:
				var mesh_bounds: AABB = mesh_instance.get_aabb() * mesh_instance.global_transform
				if not has_bounds:
					bounds = mesh_bounds
					has_bounds = true
				else:
					bounds = bounds.merge(mesh_bounds)
		for child in node.get_children():
			pending.append(child)
	if not has_bounds:
		push_warning("VEHICLE_SHOWROOM: no mesh bounds were found.")
		return
	var largest := maxf(bounds.size.x, maxf(bounds.size.y, bounds.size.z))
	if largest <= 0.01:
		return
	var uniform_scale := DISPLAY_HEIGHT / largest
	vehicle_root.scale = Vector3.ONE * uniform_scale
	vehicle_root.position = Vector3(-bounds.get_center().x * uniform_scale, -bounds.position.y * uniform_scale, -bounds.get_center().z * uniform_scale)

func _unhandled_input(event: InputEvent) -> void:
	if not is_instance_valid(vehicle_root):
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_index = event.index
			_last_pointer = event.position
		elif event.index == _touch_index:
			_touch_index = -1
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var delta_x: float = float(event.position.x - _last_pointer.x)
		vehicle_root.rotate_y(delta_x * 0.008)
		_last_pointer = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_touch_index = 0
			_last_pointer = event.position
		else:
			_touch_index = -1
	elif event is InputEventMouseMotion and _touch_index == 0:
		var delta_x: float = float(event.position.x - _last_pointer.x)
		vehicle_root.rotate_y(delta_x * 0.008)
		_last_pointer = event.position
