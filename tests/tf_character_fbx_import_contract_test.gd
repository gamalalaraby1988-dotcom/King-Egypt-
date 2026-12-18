extends SceneTree

const SOURCE := "res://assets/TF_char_main.fbx"
const REQUIRED_MATERIALS := ["pant", "fishnet", "boot", "skirt"]

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := ResourceLoader.load(SOURCE) as PackedScene
	if packed == null:
		push_error("TF character FBX did not import as a PackedScene: " + SOURCE)
		quit(1)
		return
	var instance := packed.instantiate()
	root.add_child(instance)
	await process_frame
	var found: Dictionary = {}
	var counts := {"meshes": 0, "skeletons": 0, "animation_players": 0}
	var mesh_report: Array[String] = []
	_inspect(instance, found, counts, mesh_report)
	for required in REQUIRED_MATERIALS:
		if not found.has(required):
			push_error("Required character material not found in imported FBX: " + required + "; found=" + str(found.keys()))
			instance.queue_free()
			quit(1)
			return
	print("TF_CHARACTER_IMPORT_RESULT status=passed mesh_nodes=%d skeletons=%d animation_players=%d materials=%s" % [
		counts.meshes, counts.skeletons, counts.animation_players, ", ".join(found.keys())
	])
	for mesh_line in mesh_report:
		print("TF_CHARACTER_MESH " + mesh_line)
	instance.queue_free()
	quit(0)

func _inspect(node: Node, found: Dictionary, counts: Dictionary, mesh_report: Array[String]) -> void:
	if node is Skeleton3D:
		counts.skeletons += 1
	if node is AnimationPlayer:
		counts.animation_players += 1
	if node is MeshInstance3D:
		counts.meshes += 1
		var mesh_instance := node as MeshInstance3D
		var surface_names: Array[String] = []
		if mesh_instance.mesh != null:
			for surface in range(mesh_instance.mesh.get_surface_count()):
				var material := mesh_instance.get_active_material(surface)
				if material == null:
					material = mesh_instance.mesh.surface_get_material(surface)
				if material != null:
					var material_name := material.resource_name.strip_edges().to_lower()
					if material_name.is_empty():
						material_name = material.resource_path.get_file().get_basename().to_lower()
					found[material_name] = true
					surface_names.append(material_name)
		mesh_report.append("%s mesh=%s materials=%s" % [
			str(node.get_path()), mesh_instance.mesh.resource_name if mesh_instance.mesh != null else "null",
			",".join(surface_names)
		])
	for child in node.get_children():
		_inspect(child, found, counts, mesh_report)
