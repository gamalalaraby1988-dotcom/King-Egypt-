extends SceneTree

func _initialize() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var packed := load("res://scenes/player.tscn") as PackedScene
	assert(packed != null, "Player scene failed to load.")
	var player := packed.instantiate()
	root.add_child(player)
	await process_frame
	var avatar := player.get_node_or_null("AvatarVisual")
	assert(avatar != null, "Player AvatarVisual node is missing.")
	assert(avatar.has_method("set_motion_state"), "TF avatar motion interface is missing.")
	var anim_players := avatar.find_children("*", "AnimationPlayer", true, false)
	assert(not anim_players.is_empty(), "TF Char AnimationPlayer was not imported.")
	avatar.call("set_motion_state", "walk", 4.0)
	await process_frame
	var animation_player := anim_players[0] as AnimationPlayer
	assert(animation_player.is_playing(), "TF_WALK did not start.")
	assert(animation_player.current_animation == "TF_WALK", "Player did not select TF_WALK.")
	avatar.call("set_motion_state", "run", 6.0)
	await process_frame
	assert(animation_player.is_playing(), "TF_RUN did not start.")
	assert(animation_player.current_animation == "TF_RUN", "Player did not select TF_RUN.")
	avatar.call("set_motion_state", "idle", 0.0)
	print("TF_PRIMARY_PLAYER_RESULT status=passed walk=TF_WALK run=TF_RUN")
	quit(0)
