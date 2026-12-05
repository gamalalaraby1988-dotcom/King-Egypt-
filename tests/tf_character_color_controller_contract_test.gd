extends SceneTree

const SOURCE := "res://assets/TF_char_main.fbx"
const Controller = preload("res://scripts/character_color_controller.gd")

func _initialize() -> void:
	call_deferred("_run")

func _run() -> void:
	var packed := ResourceLoader.load(SOURCE) as PackedScene
	if packed == null:
		push_error("Character color test could not load original FBX.")
		quit(1)
		return
	var character := packed.instantiate()
	root.add_child(character)
	await process_frame

	var counts: Dictionary = Controller.apply_to_character(character, "black", "red")
	if int(counts.get("pants", 0)) < 1 or int(counts.get("fishnet", 0)) < 1:
		push_error("Character color controller did not find both target materials: " + str(counts))
		character.queue_free()
		quit(1)
		return

	var pant_override := _find_override(character, "pant")
	var fishnet_override := _find_override(character, "fishnet")
	if pant_override == null or fishnet_override == null:
		push_error("Pants/fishnet did not receive independent surface material overrides.")
		character.queue_free()
		quit(1)
		return
	if pant_override.albedo_color != Color("#252525") or fishnet_override.albedo_color != Color("#c62828"):
		push_error("Pants/fishnet colors do not match the selected options.")
		character.queue_free()
		quit(1)
		return

	if not _has_no_override(character, "boot") or not _has_no_override(character, "skirt"):
		push_error("Color application modified the shoes or other clothing.")
		character.queue_free()
		quit(1)
		return

	var save_error: Error = Controller.save_selection("grey", "yellow")
	if save_error != OK:
		push_error("Character color selection could not be saved: " + str(save_error))
		character.queue_free()
		quit(1)
		return
	var saved: Dictionary = Controller.load_selection()
	if saved.get("pants") != "grey" or saved.get("fishnet") != "yellow":
		push_error("Character color selection did not persist: " + str(saved))
		character.queue_free()
		quit(1)
		return

	Controller.apply_to_character(character, "original", "original")
	if not _has_no_override(character, "pant") or not _has_no_override(character, "fishnet"):
		push_error("Original character colors could not be restored.")
		character.queue_free()
		quit(1)
		return

	print("TF_CHARACTER_COLOR_RESULT status=passed pants_and_fishnet_only=true shoes_and_other_clothes_unchanged=true save_restore=true")
	character.queue_free()
	quit(0)

func _find_override(node: Node, target: String) -> BaseMaterial3D:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface in range(mesh_instance.mesh.get_surface_count()):
				var material := mesh_instance.get_surface_override_material(surface) as BaseMaterial3D
				if material != null and _source_name(mesh_instance, surface) == target:
					return material
	for child in node.get_children():
		var found := _find_override(child, target)
		if found != null:
			return found
	return null

func _has_no_override(node: Node, target: String) -> bool:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface in range(mesh_instance.mesh.get_surface_count()):
				if _source_name(mesh_instance, surface) == target and mesh_instance.get_surface_override_material(surface) != null:
					return false
	for child in node.get_children():
		if not _has_no_override(child, target):
			return false
	return true

func _source_name(mesh_instance: MeshInstance3D, surface: int) -> String:
	var material := mesh_instance.mesh.surface_get_material(surface)
	if material == null:
		return ""
	var material_name := material.resource_name.strip_edges().to_lower()
	if material_name.is_empty():
		material_name = material.resource_path.get_file().get_basename().to_lower()
	return material_name
