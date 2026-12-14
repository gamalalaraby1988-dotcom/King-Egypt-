extends RefCounted
## Discovers preview candidates only. It never edits purchase, ownership, or player catalogs.
const VEHICLE_MODEL_DIRECTORY := "res://assets/models"
const VEHICLE_CANDIDATE_DIRECTORY := "res://assets/vehicles"
const APPROVED_CHARACTER_PATH := "res://assets/TF_char_main_original_textured-rigged.glb"
const CHARACTER_MODEL_DIRECTORY := "res://assets/characters"
const VEHICLE_FILE_ID_OVERRIDES := {
	"volkswagen-beetle-1963-classic-ivory.glb": "volkswagen_beetle_1963_ivory",
	"volkswagen-beetle-1963-pastel-blue.glb": "volkswagen_beetle_1963_blue",
	"volkswagen-beetle-1963-cherry-red.glb": "volkswagen_beetle_1963_red",
	"volkswagen-beetle-1963-mint-green.glb": "volkswagen_beetle_1963_mint"
}

static func discover_vehicle_assets(catalog: Dictionary) -> Array[Dictionary]:
	var discovered: Array[Dictionary] = []
	var directory := DirAccess.open(VEHICLE_MODEL_DIRECTORY)
	if directory == null:
		return discovered
	for file_name in directory.get_files():
		if not file_name.to_lower().ends_with(".glb"):
			continue
		var vehicle_id := str(VEHICLE_FILE_ID_OVERRIDES.get(file_name.to_lower(), file_name.get_basename().replace("-", "_")))
		if catalog.has(vehicle_id):
			discovered.append({"id": vehicle_id, "path": VEHICLE_MODEL_DIRECTORY.path_join(file_name)})
	var candidates := DirAccess.open(VEHICLE_CANDIDATE_DIRECTORY)
	if candidates != null:
		for file_name in candidates.get_files():
			if not file_name.to_lower().ends_with(".glb"):
				continue
			var candidate_id := file_name.get_basename().to_lower().replace("-", "_").replace(" ", "_")
			var already_listed := false
			for entry in discovered:
				if str(entry.get("id", "")) == candidate_id:
					already_listed = true
					break
			if not already_listed:
				discovered.append({
					"id": candidate_id,
					"path": VEHICLE_CANDIDATE_DIRECTORY.path_join(file_name),
					"catalogued": false
				})
	discovered.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return str(a.get("id", "")) < str(b.get("id", ""))
	)
	return discovered

static func discover_character_assets() -> Array[String]:
	var discovered: Array[String] = []
	if FileAccess.file_exists(APPROVED_CHARACTER_PATH):
		discovered.append(APPROVED_CHARACTER_PATH)
	_collect_character_files(CHARACTER_MODEL_DIRECTORY, discovered)
	discovered.sort()
	return discovered

static func _collect_character_files(directory_path: String, discovered: Array[String]) -> void:
	var directory := DirAccess.open(directory_path)
	if directory == null:
		return
	for file_name in directory.get_files():
		if file_name.to_lower().ends_with(".glb"):
			var path := directory_path.path_join(file_name)
			if not discovered.has(path):
				discovered.append(path)
	for subdirectory in directory.get_directories():
		if not subdirectory.begins_with("."):
			_collect_character_files(directory_path.path_join(subdirectory), discovered)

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
