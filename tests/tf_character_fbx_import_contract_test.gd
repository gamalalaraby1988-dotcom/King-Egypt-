extends SceneTree

const SOURCE := "res://assets/TF_char_main.fbx"
const REQUIRED_MATERIALS := ["pant", "Fishnet", "boot", "Skirt"]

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
	var mesh_count := 0
	_inspect(instance, found, mesh_count)
	for required in REQUIRED_MATERIALS:
		if not found.has(required.to_lower()):
			push_error("Required character material not found in imported FBX: " + required)
			instance.queue_free()
			quit(1)
			return
	print("TF_CHARACTER_IMPORT_RESULT status=passed mesh_nodes=%d materials=%s" % [mesh_count, ", ".join(found.keys())])
	instance.queue_free()
	quit(0)

func _inspect(node: Node, found: Dictionary, mesh_count: int) -> void:
	if node is MeshInstance3D:
		mesh_count += 1
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface in range(mesh_instance.mesh.get_surface_count()):
				var material := mesh_instance.get_active_material(surface)
				if material == null:
					material = mesh_instance.mesh.surface_get_material(surface)
				if material != null:
					found[material.resource_name.to_lower()] = true
	for child in node.get_children():
		_inspect(child, found, mesh_count)
