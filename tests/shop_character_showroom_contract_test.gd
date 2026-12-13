extends SceneTree

const ShopAssetDiscovery = preload("res://scripts/shop_asset_discovery.gd")

func _initialize() -> void:
	call_deferred("_run_contract")

func _run_contract() -> void:
	var packed := load("res://scenes/shop_character_showroom.tscn") as PackedScene
	if packed == null:
		_fail("showroom scene did not load")
		return
	var candidates := ShopAssetDiscovery.discover_character_assets()
	if candidates.is_empty():
		_fail("no approved character assets were discovered")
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
	if ShopAssetDiscovery.count_renderable_meshes(avatar) < 1 or not ShopAssetDiscovery.has_skeleton(avatar):
		_fail("character preview must contain a mesh and Skeleton3D")
		return
	print("SHOP_CHARACTER_SHOWROOM_RESULT status=passed candidates=", candidates.size())
	quit(0)

func _fail(reason: String) -> void:
	push_error("SHOP_CHARACTER_SHOWROOM_RESULT status=failed reason=" + reason)
	quit(1)
