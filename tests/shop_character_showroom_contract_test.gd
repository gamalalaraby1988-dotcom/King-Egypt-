extends SceneTree

func _initialize() -> void:
	call_deferred("_run_contract")

func _run_contract() -> void:
	var packed := load("res://scenes/shop_character_showroom.tscn") as PackedScene
	if packed == null:
		_fail("showroom scene did not load")
		return
	var showroom := packed.instantiate()
	root.add_child(showroom)
	await process_frame
	await process_frame
	var avatar := showroom.get_node_or_null("ShopCharacterPreview")
	if not is_instance_valid(avatar):
		_fail("existing character asset was not instantiated")
		return
	var camera := showroom.get_node_or_null("ShowroomCamera") as Camera3D
	if not is_instance_valid(camera) or not camera.current:
		_fail("showroom camera is missing or not current")
		return
	var platform := showroom.get_node_or_null("RoyalDisplayPlatform") as MeshInstance3D
	if not is_instance_valid(platform):
		_fail("royal display platform is missing")
		return
	var mesh_count := _count_meshes(avatar)
	if mesh_count < 1:
		_fail("character preview contains no mesh instances")
		return
	print("SHOP_CHARACTER_SHOWROOM_RESULT status=passed meshes=", mesh_count)
	quit(0)

func _count_meshes(node: Node) -> int:
	var count := 1 if node is MeshInstance3D and (node as MeshInstance3D).mesh != null else 0
	for child in node.get_children():
		count += _count_meshes(child)
	return count

func _fail(reason: String) -> void:
	push_error("SHOP_CHARACTER_SHOWROOM_RESULT status=failed reason=" + reason)
	quit(1)
