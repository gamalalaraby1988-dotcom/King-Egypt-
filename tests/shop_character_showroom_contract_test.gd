extends SceneTree
# The showroom workflow downloads only its three required GLBs from Git LFS.
# Diagnostic rerun: inspect generated GLB node hierarchy when rig validation fails.

const ShopAssetDiscovery = preload("res://scripts/shop_asset_discovery.gd")

func _initialize() -> void:
	call_deferred("_run_contract")

func _run_contract() -> void:
	var fixture_root := "user://shop_asset_discovery_contract"
	var fixture_character_dir := fixture_root.path_join("characters")
	var fixture_nested_dir := fixture_character_dir.path_join("nested")
	var fixture_vehicle_dir := fixture_root.path_join("vehicles")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(fixture_nested_dir))
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(fixture_vehicle_dir))
	var character_path := fixture_nested_dir.path_join("new_rigged_character.gltf")
	var vehicle_path := fixture_vehicle_dir.path_join("new_showroom_vehicle.gltf")
	var character_file := FileAccess.open(character_path, FileAccess.WRITE)
	var vehicle_file := FileAccess.open(vehicle_path, FileAccess.WRITE)
	if character_file == null or vehicle_file == null:
		_fail("could not create discovery fixtures")
		return
	character_file.store_string("{}")
	vehicle_file.store_string("{}")
	character_file.close()
	vehicle_file.close()

	var fixture_characters := ShopAssetDiscovery.discover_character_assets("", fixture_character_dir)
	if not fixture_characters.has(character_path):
		_fail("new nested GLTF character was not discovered automatically")
		return
	var fixture_vehicles := ShopAssetDiscovery.discover_vehicle_assets({}, fixture_root.path_join("missing_models"), fixture_vehicle_dir)
	if fixture_vehicles.size() != 1:
		_fail("new unregistered GLTF vehicle was not discovered as a preview candidate")
		return
	if str(fixture_vehicles[0].get("id", "")) != "new_showroom_vehicle" or not bool(fixture_vehicles[0].get("preview_only", false)):
		_fail("unregistered vehicle candidate metadata is incorrect")

	var packed := load("res://scenes/shop_character_showroom.tscn") as PackedScene
	if packed == null:
		_fail("showroom scene did not load")
		return
	var candidates := ShopAssetDiscovery.discover_character_assets()
	if candidates.is_empty():
		_fail("no approved character assets were discovered")
		return
	for outfit_file in ["tf_character_black.glb", "tf_character_burgundy.glb", "tf_character_camel.glb"]:
		var expected_path: String = "res://assets/models/characters/" + str(outfit_file)
		if not candidates.has(expected_path):
			_fail("approved TF outfit missing from automatic showroom discovery: " + str(outfit_file))
			return
	var showroom := packed.instantiate()
	root.add_child(showroom)
	await process_frame
	await process_frame
	var selector := showroom.get_node_or_null("ShowroomUI/CharacterSelector") as HBoxContainer
	if not is_instance_valid(selector) or selector.get_child_count() != 3:
		_fail("the complete-color outfit selector must contain exactly three options")
		return
	for button_name in ["OutfitButtonBlack", "OutfitButtonBurgundy", "OutfitButtonCamel"]:
		if selector.get_node_or_null(button_name) == null:
			_fail("a complete-color outfit option is missing: " + button_name)
			return
	var selected_label := showroom.get_node_or_null("ShowroomUI/SelectedOutfitLabel") as Label
	if not is_instance_valid(selected_label) or not selected_label.text.contains("أسود"):
		_fail("the default complete-color outfit selection is not displayed")
		return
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
	print("SHOP_CHARACTER_SHOWROOM_RESULT status=passed candidates=", candidates.size(), " color_outfits=3 nested_glTF=passed")
	quit(0)

func _fail(reason: String) -> void:
	push_error("SHOP_CHARACTER_SHOWROOM_RESULT status=failed reason=" + reason)
	quit(1)
