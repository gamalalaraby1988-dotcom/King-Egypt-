extends Node3D

const ASPHALT_COLOR_PATH := "res://assets/textures/road_asphalt032/Asphalt032_Color.jpg"
const ASPHALT_NORMAL_PATH := "res://assets/textures/road_asphalt032/Asphalt032_NormalGL.jpg"
const ASPHALT_ROUGHNESS_PATH := "res://assets/textures/road_asphalt032/Asphalt032_Roughness.jpg"

func _ready() -> void:
	_build_road()

func _build_road() -> void:
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color("#A0A4A6")
	asphalt.albedo_texture = _load_jpg_texture(ASPHALT_COLOR_PATH)
	asphalt.normal_enabled = true
	asphalt.normal_texture = _load_jpg_texture(ASPHALT_NORMAL_PATH)
	asphalt.normal_scale = 0.16
	asphalt.roughness = 0.96
	asphalt.roughness_texture = _load_jpg_texture(ASPHALT_ROUGHNESS_PATH)
	asphalt.uv1_scale = Vector3(7.0, 32.0, 1.0)

	var sidewalk := _material(Color("#C8B99F"), 0.92)
	var curb := _material(Color("#E1D5C1"), 0.88)
	var white := _material(Color("#F4F1E9"), 0.86)
	var yellow := _material(Color("#FFD400"), 0.72)

	_add_box("RoadSurface", Vector3(18.0, 0.18, 76.0), Vector3(0.0, 0.0, 0.0), asphalt)
	_add_box("LeftSidewalk", Vector3(3.0, 0.28, 76.0), Vector3(-10.5, 0.02, 0.0), sidewalk)
	_add_box("RightSidewalk", Vector3(3.0, 0.28, 76.0), Vector3(10.5, 0.02, 0.0), sidewalk)
	_add_box("LeftCurb", Vector3(0.22, 0.32, 76.0), Vector3(-9.0, 0.08, 0.0), curb)
	_add_box("RightCurb", Vector3(0.22, 0.32, 76.0), Vector3(9.0, 0.08, 0.0), curb)

	# Two painted yellow center lines; no raised median or physical divider.
	_add_box("DoubleYellowCenterLineLeft", Vector3(0.20, 0.035, 76.0), Vector3(-0.17, 0.115, 0.0), yellow)
	_add_box("DoubleYellowCenterLineRight", Vector3(0.20, 0.035, 76.0), Vector3(0.17, 0.115, 0.0), yellow)

	for lane_x in [-4.8, 4.8]:
		for dash_index in range(15):
			var z := -34.0 + float(dash_index) * 4.8
			_add_box("DashedLaneMarking", Vector3(0.12, 0.025, 2.5), Vector3(lane_x, 0.105, z), white)
	for edge_x in [-8.65, 8.65]:
		_add_box("SolidRoadEdgeLine", Vector3(0.14, 0.025, 76.0), Vector3(edge_x, 0.105, 0.0), white)

	for crossing_z in [-20.0, 20.0]:
		for stripe_index in range(12):
			var x := -7.7 + float(stripe_index) * 1.4
			_add_box("PedestrianCrossingStripe", Vector3(0.72, 0.028, 3.0), Vector3(x, 0.11, crossing_z), white)

func _load_jpg_texture(path: String) -> Texture2D:
	var image := Image.load_from_file(path)
	if image == null or image.is_empty():
		push_error("Road texture could not be loaded: %s" % path)
		return null
	return ImageTexture.create_from_image(image)

func _material(color: Color, roughness_value: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness_value
	return material

func _add_box(label: String, dimensions: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = label
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	instance.mesh = mesh
	instance.position = at
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)
	return instance
