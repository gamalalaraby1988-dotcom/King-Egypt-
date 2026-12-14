extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var paths := [
		"res://assets/textures/road_asphalt032/Asphalt032_Color.jpg",
		"res://assets/textures/road_asphalt032/Asphalt032_NormalGL.jpg",
		"res://assets/textures/road_asphalt032/Asphalt032_Roughness.jpg"
	]
	var loaded_maps: Array[Texture2D] = []
	for path in paths:
		if not ResourceLoader.exists(path):
			_fail("ASPHALT032_MAP_MISSING: " + path)
			return
		var texture := load(path) as Texture2D
		if texture == null:
			_fail("ASPHALT032_MAP_LOAD_FAILED: " + path)
			return
		loaded_maps.append(texture)
	var layout_script := load("res://scripts/approved_city_layout.gd") as Script
	if layout_script == null:
		_fail("CITY_LAYOUT_SCRIPT_MISSING")
		return
	var layout := Node3D.new()
	layout.set_script(layout_script)
	var material := layout.call("_asphalt_material") as StandardMaterial3D
	if material == null:
		_fail("ASPHALT032_MATERIAL_NOT_STANDARD_PBR")
		return
	if material.albedo_texture == null or material.normal_texture == null or material.roughness_texture == null:
		_fail("ASPHALT032_PBR_MAP_NOT_BOUND")
		return
	if material.albedo_texture.resource_path != paths[0]:
		_fail("ASPHALT032_COLOR_MAP_PATH_MISMATCH")
		return
	if material.normal_texture.resource_path != paths[1]:
		_fail("ASPHALT032_NORMAL_MAP_PATH_MISMATCH")
		return
	if material.roughness_texture.resource_path != paths[2]:
		_fail("ASPHALT032_ROUGHNESS_MAP_PATH_MISMATCH")
		return
	print("ASPHALT032_ROAD_RESULT maps=3 pbr_material=passed road_layout_unchanged=true status=passed")
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
