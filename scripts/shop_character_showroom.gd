extends Node3D
## Reusable preview of approved, rigged character GLBs. Preview-only; no ownership changes.

const ShopAssetDiscovery = preload("res://scripts/shop_asset_discovery.gd")
const DISPLAY_HEIGHT := 1.7
const TF_COLOR_OUTFITS := [
	{"file": "tf_character_black.glb", "label": "أسود", "button_name": "OutfitButtonBlack"},
	{"file": "tf_character_burgundy.glb", "label": "عنابي", "button_name": "OutfitButtonBurgundy"},
	{"file": "tf_character_camel.glb", "label": "جملي", "button_name": "OutfitButtonCamel"}
]

var character_root: Node3D
var camera: Camera3D
var _touch_index := -1
var _last_pointer := Vector2.ZERO
var _character_paths: Array[String] = []
var selected_outfit_label: Label

func _ready() -> void:
	_character_paths = _discover_tf_color_outfits()
	_build_stage()
	_build_camera()
	_build_ui()
	if _character_paths.is_empty():
		push_warning("SHOP_SHOWROOM: no character assets were discovered.")
		return
	await select_character_for_preview(_character_paths[0])

func _build_stage() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("#090a0d")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("#d8c69a")
	environment.ambient_light_energy = 0.65
	world.environment = environment
	add_child(world)
	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-38.0, -28.0, 0.0)
	key_light.light_color = Color("#ffe2ae")
	key_light.light_energy = 1.25
	key_light.shadow_enabled = true
	add_child(key_light)
	var fill_light := OmniLight3D.new()
	fill_light.position = Vector3(-2.2, 2.0, 1.8)
	fill_light.light_color = Color("#8da7d5")
	fill_light.light_energy = 0.65
	fill_light.omni_range = 7.0
	add_child(fill_light)
	var platform := MeshInstance3D.new()
	platform.name = "RoyalDisplayPlatform"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.92
	cylinder.bottom_radius = 0.92
	cylinder.height = 0.12
	platform.mesh = cylinder
	platform.position.y = 0.04
	var gold := StandardMaterial3D.new()
	gold.albedo_color = Color("#17130c")
	gold.metallic = 0.82
	gold.roughness = 0.24
	gold.clearcoat_enabled = true
	platform.material_override = gold
	add_child(platform)
	var ring := MeshInstance3D.new()
	ring.name = "GoldPlatformRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 0.88
	torus.outer_radius = 0.94
	torus.rings = 48
	torus.ring_segments = 12
	ring.mesh = torus
	ring.position.y = 0.105
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color("#d5aa55")
	ring_material.metallic = 0.9
	ring_material.roughness = 0.2
	ring.material_override = ring_material
	add_child(ring)

func _build_camera() -> void:
	camera = Camera3D.new()
	camera.name = "ShowroomCamera"
	camera.position = Vector3(0.0, 1.15, 3.65)
	camera.current = true
	camera.fov = 38.0
	add_child(camera)
	camera.look_at(Vector3(0.0, 0.92, 0.0), Vector3.UP)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	layer.name = "ShowroomUI"
	add_child(layer)
	var heading := Label.new()
	heading.name = "ShowroomHeading"
	heading.text = "متجر الملابس  |  CLOTHING"
	heading.position = Vector2(22.0, 18.0)
	heading.add_theme_font_size_override("font_size", 23)
	heading.add_theme_color_override("font_color", Color("#e4bd70"))
	layer.add_child(heading)
	var hint := Label.new()
	hint.name = "RotationHint"
	hint.text = "اسحب بإصبعك لتدوير الشخصية"
	hint.position = Vector2(22.0, 54.0)
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color("#eee6d5"))
	layer.add_child(hint)
	selected_outfit_label = Label.new()
	selected_outfit_label.name = "SelectedOutfitLabel"
	selected_outfit_label.text = "الإطلالة المحددة: أسود"
	selected_outfit_label.position = Vector2(22.0, 78.0)
	selected_outfit_label.add_theme_font_size_override("font_size", 17)
	selected_outfit_label.add_theme_color_override("font_color", Color("#e4bd70"))
	layer.add_child(selected_outfit_label)
	var selector := HBoxContainer.new()
	selector.name = "CharacterSelector"
	selector.position = Vector2(22.0, 92.0)
	selector.add_theme_constant_override("separation", 6)
	layer.add_child(selector)
	for character_path in _character_paths:
		var button := Button.new()
		var outfit := _get_tf_outfit_data(character_path)
		button.name = str(outfit.get("button_name", "OutfitButton"))
		button.text = str(outfit.get("label", "إطلالة"))
		button.custom_minimum_size = Vector2(104.0, 44.0)
		button.add_theme_color_override("font_color", Color("#f1d28d"))
		button.pressed.connect(func() -> void: select_character_for_preview(character_path))
		selector.add_child(button)

func _discover_tf_color_outfits() -> Array[String]:
	var discovered := ShopAssetDiscovery.discover_character_assets()
	var selected: Array[String] = []
	for outfit in TF_COLOR_OUTFITS:
		var expected_path := "res://assets/models/characters/" + str(outfit.get("file", ""))
		if discovered.has(expected_path):
			selected.append(expected_path)
	return selected

func _get_tf_outfit_data(character_path: String) -> Dictionary:
	for outfit in TF_COLOR_OUTFITS:
		if character_path.get_file() == str(outfit.get("file", "")):
			return outfit
	return {}

func select_character_for_preview(character_path: String) -> bool:
	if not _character_paths.has(character_path) or not FileAccess.file_exists(character_path):
		return false
	if is_instance_valid(character_root):
		character_root.queue_free()
		character_root = null
	var gltf := GLTFDocument.new()
	var gltf_state := GLTFState.new()
	var import_error: Error = gltf.append_from_file(character_path, gltf_state)
	if import_error != OK:
		push_error("SHOP_SHOWROOM: unable to parse character GLB: " + character_path + " error=" + str(import_error))
		return false
	var generated_scene := gltf.generate_scene(gltf_state)
	if generated_scene == null:
		push_error("SHOP_SHOWROOM: GLB scene generation failed: " + character_path)
		return false
	character_root = generated_scene as Node3D
	if character_root == null:
		return false
	if ShopAssetDiscovery.count_renderable_meshes(character_root) < 1 or not ShopAssetDiscovery.has_skeleton(character_root):
		_debug_print_character_tree(character_root)
		character_root.free()
		character_root = null
		push_warning("SHOP_SHOWROOM: rejected character candidate; a mesh and Skeleton3D are required: " + character_path)
		return false
	character_root.name = "ShopCharacterPreview"
	add_child(character_root)
	await get_tree().process_frame
	_fit_character_to_platform()
	if is_instance_valid(selected_outfit_label):
		selected_outfit_label.text = "الإطلالة المحددة: " + str(_get_tf_outfit_data(character_path).get("label", "إطلالة"))
	return true

func _fit_character_to_platform() -> void:
	if not is_instance_valid(character_root):
		return
	var has_bounds := false
	var bounds := AABB()
	var pending: Array[Node] = [character_root]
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
	if not has_bounds or bounds.size.y <= 0.01:
		push_warning("SHOP_SHOWROOM: character mesh bounds were not available.")
		return
	var uniform_scale := DISPLAY_HEIGHT / bounds.size.y
	character_root.scale = Vector3.ONE * uniform_scale
	character_root.position = Vector3(0.0, -bounds.position.y * uniform_scale, 0.0)

func _unhandled_input(event: InputEvent) -> void:
	if character_root == null:
		return
	if event is InputEventScreenTouch:
		if event.pressed:
			_touch_index = event.index
			_last_pointer = event.position
		elif event.index == _touch_index:
			_touch_index = -1
	elif event is InputEventScreenDrag and event.index == _touch_index:
		var delta_x: float = float(event.position.x - _last_pointer.x)
		character_root.rotate_y(delta_x * 0.008)
		_last_pointer = event.position
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_touch_index = 0
			_last_pointer = event.position
		else:
			_touch_index = -1
	elif event is InputEventMouseMotion and _touch_index == 0:
		var delta_x: float = float(event.position.x - _last_pointer.x)
		character_root.rotate_y(delta_x * 0.008)
		_last_pointer = event.position

func _debug_print_character_tree(node: Node, depth: int = 0) -> void:
	print("SHOP_SHOWROOM_NODE depth=", depth, " type=", node.get_class(), " name=", node.name)
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		print("SHOP_SHOWROOM_MESH name=", node.name, " mesh=", mesh_instance.mesh != null, " skeleton_path=", mesh_instance.skeleton)
	for child in node.get_children():
		_debug_print_character_tree(child, depth + 1)
