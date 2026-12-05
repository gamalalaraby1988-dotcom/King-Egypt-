extends Node3D
## معاينة مستقلة للشخصيات الأربع؛ لا تغيّر مشهد اللاعب أو نظام الحسابات.

const MODELS := [
	{"path": "res://assets/models/characters/king_egypt_character_original.glb", "label": "ORIGINAL"},
	{"path": "res://assets/models/characters/king_egypt_character_royal_navy.glb", "label": "ROYAL NAVY"},
	{"path": "res://assets/models/characters/king_egypt_character_deep_burgundy.glb", "label": "DEEP BURGUNDY"},
	{"path": "res://assets/models/characters/king_egypt_character_dark_teal.glb", "label": "DARK TEAL"}
]

func _ready() -> void:
	var roots: Array[Node3D] = []
	var max_width := 1.0
	for item in MODELS:
		var packed := load(item.path) as PackedScene
		if packed == null:
			push_error("Character preview could not load: " + item.path)
			continue
		var character := packed.instantiate() as Node3D
		if character == null:
			push_error("Character GLB root is not Node3D: " + item.path)
			continue
		add_child(character)
		roots.append(character)
		var bounds := _bounds_for(character)
		max_width = maxf(max_width, bounds.size.x)

	var spacing := max_width * 1.8
	var all_bounds := AABB()
	var has_bounds := false
	for index in range(roots.size()):
		var character := roots[index]
		character.position.x = (float(index) - float(roots.size() - 1) / 2.0) * spacing
		var bounds := _bounds_for(character)
		if bounds.size.length() > 0.001:
			all_bounds = bounds if not has_bounds else all_bounds.merge(bounds)
			has_bounds = true
		var label := Label3D.new()
		label.text = str(MODELS[index].label)
		label.font_size = 32
		label.pixel_size = 0.004
		label.modulate = Color("#f4dfaa")
		label.position = Vector3(0, bounds.position.y + bounds.size.y + 0.22, 0)
		character.add_child(label)

	if not has_bounds:
		push_error("No mesh bounds found in the four character models.")
		return

	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(maxf(all_bounds.size.x * 2.0, 12.0), maxf(all_bounds.size.z * 5.0, 12.0))
	floor_mesh.mesh = plane
	floor_mesh.position = Vector3(all_bounds.get_center().x, all_bounds.position.y - 0.04, all_bounds.get_center().z)
	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_color = Color("#252a32")
	floor_material.roughness = 0.82
	floor_mesh.material_override = floor_material
	add_child(floor_mesh)

	var light := DirectionalLight3D.new()
	light.rotation_degrees = Vector3(-38, -28, 0)
	light.light_energy = 1.25
	light.shadow_enabled = true
	add_child(light)

	var fill := OmniLight3D.new()
	fill.position = all_bounds.get_center() + Vector3(-3, 3, 4)
	fill.light_energy = 1.6
	fill.omni_range = maxf(all_bounds.size.length() * 2.0, 10.0)
	add_child(fill)

	var camera := Camera3D.new()
	camera.current = true
	var center := all_bounds.get_center()
	var span := maxf(all_bounds.size.x, all_bounds.size.y)
	var distance := maxf(span * 2.25, 5.0)
	camera.position = center + Vector3(0, all_bounds.size.y * 0.12, distance)
	camera.look_at(center + Vector3(0, all_bounds.size.y * 0.08, 0), Vector3.UP)
	camera.fov = 42.0
	add_child(camera)

func _bounds_for(root: Node3D) -> AABB:
	var result := AABB()
	var found := false
	var stack: Array[Node] = [root]
	while not stack.is_empty():
		var node: Node = stack.pop_back()
		if node is MeshInstance3D and node.mesh != null:
			var mesh_instance := node as MeshInstance3D
			var mesh_bounds := mesh_instance.global_transform * mesh_instance.get_aabb()
			result = mesh_bounds if not found else result.merge(mesh_bounds)
			found = true
		for child in node.get_children():
			stack.append(child)
	return result if found else AABB()
