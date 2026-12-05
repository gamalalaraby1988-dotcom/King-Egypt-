extends RefCounted
class_name CharacterColorController
## Changes only the imported pants and fishnet material slots. Source textures and shoes stay untouched.

const SAVE_PATH := "user://king_egypt_character_colors.cfg"
const PANTS_OPTIONS := ["original", "black", "camel", "grey"]
const FISHNET_OPTIONS := ["original", "white", "red", "yellow"]

const PANTS_COLORS := {
	"black": Color("#252525"),
	"camel": Color("#a8794d"),
	"grey": Color("#777777")
}
const FISHNET_COLORS := {
	"white": Color("#ffffff"),
	"red": Color("#c62828"),
	"yellow": Color("#f2c230")
}

static func apply_to_character(character: Node, pants_id: String, fishnet_id: String) -> Dictionary:
	var result := {"pants": 0, "fishnet": 0}
	if not is_instance_valid(character):
		return result
	if not PANTS_OPTIONS.has(pants_id):
		pants_id = "original"
	if not FISHNET_OPTIONS.has(fishnet_id):
		fishnet_id = "original"
	_apply_recursive(character, pants_id, fishnet_id, result)
	return result

static func _apply_recursive(node: Node, pants_id: String, fishnet_id: String, result: Dictionary) -> void:
	if node is MeshInstance3D:
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh != null:
			for surface in range(mesh_instance.mesh.get_surface_count()):
				var source_material := mesh_instance.mesh.surface_get_material(surface)
				if source_material == null:
					continue
				var material_name := source_material.resource_name.strip_edges().to_lower()
				if material_name.is_empty():
					material_name = source_material.resource_path.get_file().get_basename().to_lower()
				if material_name == "pant" or material_name.begins_with("pant_"):
					if _set_surface_tint(mesh_instance, surface, source_material, pants_id, PANTS_COLORS):
						result["pants"] += 1
				elif material_name == "fishnet" or material_name.begins_with("fishnet_"):
					if _set_surface_tint(mesh_instance, surface, source_material, fishnet_id, FISHNET_COLORS):
						result["fishnet"] += 1
	for child in node.get_children():
		_apply_recursive(child, pants_id, fishnet_id, result)

static func _set_surface_tint(mesh_instance: MeshInstance3D, surface: int, source_material: Material, option_id: String, colors: Dictionary) -> bool:
	if option_id == "original":
		mesh_instance.set_surface_override_material(surface, null)
		return true
	if not source_material is BaseMaterial3D or not colors.has(option_id):
		return false
	var material_copy := source_material.duplicate(true) as BaseMaterial3D
	if material_copy == null:
		return false
	material_copy.albedo_color = colors[option_id]
	mesh_instance.set_surface_override_material(surface, material_copy)
	return true

static func save_selection(pants_id: String, fishnet_id: String) -> Error:
	if not PANTS_OPTIONS.has(pants_id):
		pants_id = "original"
	if not FISHNET_OPTIONS.has(fishnet_id):
		fishnet_id = "original"
	var config := ConfigFile.new()
	config.set_value("character", "pants", pants_id)
	config.set_value("character", "fishnet", fishnet_id)
	return config.save(SAVE_PATH)

static func load_selection() -> Dictionary:
	var config := ConfigFile.new()
	var err := config.load(SAVE_PATH)
	if err != OK:
		return {"pants": "original", "fishnet": "original"}
	var pants_id := str(config.get_value("character", "pants", "original"))
	var fishnet_id := str(config.get_value("character", "fishnet", "original"))
	if not PANTS_OPTIONS.has(pants_id):
		pants_id = "original"
	if not FISHNET_OPTIONS.has(fishnet_id):
		fishnet_id = "original"
	return {"pants": pants_id, "fishnet": fishnet_id}
