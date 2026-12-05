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
	var counts := {"meshes": 0}
	_inspect(instance, found, counts)
	for required in REQUIRED_MATERIALS:
		if not found.has(required):
			push_error("Required character material not found in imported FBX: " + required + "; found=" + str(found.keys()))
			instance.queue_free()
			quit(1)
			return
	print("TF_CHARACTER_IMPORT_RESULT status=passed mesh_nodes=%d materials=%s" % [counts.meshes, ", ".join(found.keys())])
	instance.queue_free()
	quit(0)

func _inspect(node: Node, found: Dictionary, counts: Dictionary) -> void:
	if node is MeshInstance3D:
		counts.meshes += 1
		var mesh_instance := node as MeshInstance3D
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
	for child in node.get_children():
		_inspect(child, found, counts)
