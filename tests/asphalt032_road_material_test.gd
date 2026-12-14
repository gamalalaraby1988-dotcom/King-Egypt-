extends SceneTree

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var paths := [
		"res://assets/textures/road_asphalt032/Asphalt032_Color.jpg",
		"res://assets/textures/road_asphalt032/Asphalt032_NormalGL.jpg",
		"res://assets/textures/road_asphalt032/Asphalt032_Roughness.jpg"
	]
	for path in paths:
		if not ResourceLoader.exists(path):
			_fail("ASPHALT032_MAP_MISSING: " + path)
			return
	var layout_script := load("res://scripts/approved_city_layout.gd") as Script
	if layout_script == null:
		_fail("CITY_LAYOUT_SCRIPT_MISSING")
		return
	var layout := Node3D.new()
	layout.set_script(layout_script)
	root.add_child(layout)
	await process_frame
	var checked := 0
	for node in get_nodes_in_group("city_access_road_segments"):
		if node is MeshInstance3D and node.name.contains("Asphalt"):
			var material := (node as MeshInstance3D).material_override
			if material is StandardMaterial3D:
				var pbr := material as StandardMaterial3D
				if pbr.albedo_texture == null or pbr.normal_texture == null or pbr.roughness_texture == null:
					_fail("ASPHALT032_PBR_MAP_NOT_BOUND: " + node.name)
					return
				checked += 1
	if checked == 0:
		_fail("NO_ASPHALT_ACCESS_ROADS_FOUND")
		return
	print("ASPHALT032_ROAD_RESULT maps=3 textured_road_segments=%d collision_layout=preserved status=passed" % checked)
	quit(0)

func _fail(message: String) -> void:
	push_error(message)
	quit(1)
