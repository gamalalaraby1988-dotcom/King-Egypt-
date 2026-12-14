extends RefCounted
## Discovers showroom candidates only. It never edits purchase, ownership, or player catalogs.
const VEHICLE_MODEL_DIRECTORY := "res://assets/models"
const VEHICLE_CANDIDATE_DIRECTORY := "res://assets/vehicles"
const APPROVED_CHARACTER_PATH := "res://assets/TF_char_main_original_textured-rigged.glb"
const CHARACTER_MODEL_DIRECTORY := "res://assets/characters"
const SUPPORTED_MODEL_EXTENSIONS := ["glb", "gltf"]
const VEHICLE_FILE_ID_OVERRIDES := {
	"volkswagen-beetle-1963-classic-ivory.glb": "volkswagen_beetle_1963_ivory",
	"volkswagen-beetle-1963-pastel-blue.glb": "volkswagen_beetle_1963_blue",
	"volkswagen-beetle-1963-cherry-red.glb": "volkswagen_beetle_1963_red",
	"volkswagen-beetle-1963-mint-green.glb": "volkswagen_beetle_1963_mint"
}

static func discover_vehicle_assets(
	catalog: Dictionary,
	model_directory: String = VEHICLE_MODEL_DIRECTORY,
	candidate_directory: String = VEHICLE_CANDIDATE_DIRECTORY
) -> Array[Dictionary]:
	var discovered: Array[Dictionary] = []
	var seen_ids: Dictionary = {}
	_collect_vehicle_directory(model_directory, catalog, discovered, seen_ids, true)
	_collect_vehicle_directory(candidate_directory, catalog, discovered, seen_ids, false)
	discovered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("id", "")) < str(b.get("id", ""))
	)
	return discovered

static func _collect_vehicle_directory(
	directory_path: String,
	catalog: Dictionary,
	discovered: Array[Dictionary],
	seen_ids: Dictionary,
	is_primary_directory: bool
) -> void:
	var files: Array[String] = []
	_collect_supported_files(directory_path, files)
	files.sort()
	for asset_path in files:
		var file_name := asset_path.get_file()
		var override_id: String = str(VEHICLE_FILE_ID_OVERRIDES.get(file_name.to_lower(), ""))
		var vehicle_id := override_id
		if vehicle_id.is_empty():
			vehicle_id = file_name.get_basename().to_lower().replace("-", "_").replace(" ", "_")
		if vehicle_id.is_empty() or seen_ids.has(vehicle_id):
			continue
		seen_ids[vehicle_id] = true
		discovered.append({
			"id": vehicle_id,
			"path": asset_path,
			"catalogued": catalog.has(vehicle_id),
			"preview_only": not catalog.has(vehicle_id),
			"source": "models" if is_primary_directory else "vehicles"
		})

static func discover_character_assets(
	approved_character_path: String = APPROVED_CHARACTER_PATH,
	character_directory: String = CHARACTER_MODEL_DIRECTORY
) -> Array[String]:
	var discovered: Array[String] = []
	if not approved_character_path.is_empty() and FileAccess.file_exists(approved_character_path):
		discovered.append(approved_character_path)
	_collect_supported_files(character_directory, discovered)
	discovered.sort()
	var unique_paths: Array[String] = []
	for path in discovered:
		if not unique_paths.has(path):
			unique_paths.append(path)
	return unique_paths

static func _collect_supported_files(directory_path: String, output: Array[String]) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		return
	var file_names := directory.get_files()
	file_names.sort()
	for file_name in file_names:
		if file_name.get_extension().to_lower() in SUPPORTED_MODEL_EXTENSIONS:
			output.append(directory_path.path_join(file_name))
	var subdirectories := directory.get_directories()
	subdirectories.sort()
	for subdirectory in subdirectories:
		if not subdirectory.begins_with("."):
			_collect_supported_files(directory_path.path_join(subdirectory), output)

static func count_renderable_meshes(node: Node) -> int:
	var count := 1 if node is MeshInstance3D and (node as MeshInstance3D).mesh != null else 0
	for child in node.get_children():
		count += count_renderable_meshes(child)
	return count

static func has_skeleton(node: Node) -> bool:
	if node is Skeleton3D:
		return true
	for child in node.get_children():
		if has_skeleton(child):
			return true
	return false
