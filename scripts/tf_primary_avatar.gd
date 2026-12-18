extends Node3D
## TF Char player visual. Keeps the existing Player.gd avatar interface.

const WALK_CLIP := "TF_WALK"
const RUN_CLIP := "TF_RUN"
const CHARACTER_SCENE: PackedScene = preload("res://tf-retarget-output/tf_character_retargeted_walk_run.glb")

var character: Node3D
var animation_player: AnimationPlayer
var _active_clip := ""

func _ready() -> void:
	character = CHARACTER_SCENE.instantiate() as Node3D
	if character == null:
		push_error("TF Char GLB did not instantiate as Node3D.")
		return
	character.name = "TFCharacterModel"
	add_child(character)
	var players := character.find_children("*", "AnimationPlayer", true, false)
	for candidate in players:
		if candidate is AnimationPlayer:
			var player := candidate as AnimationPlayer
			if player.has_animation(WALK_CLIP) and player.has_animation(RUN_CLIP):
				animation_player = player
				break
	if animation_player == null:
		push_error("TF Char animation player is missing TF_WALK or TF_RUN.")
		return
	set_motion_state("idle", 0.0)

func set_motion_state(state: String, _speed: float = 0.0) -> void:
	if not is_instance_valid(animation_player):
		return
	var wanted := ""
	if state == "walk":
		wanted = WALK_CLIP
	elif state == "run":
		wanted = RUN_CLIP
	if wanted.is_empty():
		if animation_player.is_playing():
			animation_player.stop()
		_active_clip = ""
		return
	if wanted == _active_clip and animation_player.is_playing():
		return
	animation_player.play(wanted, 0.12)
	_active_clip = wanted

func set_phone_using(_enabled: bool) -> void:
	# TF Char model has no phone prop attached yet; preserve Player.gd API safely.
	pass

func apply_founder_style() -> void:
	# Preserve the authored TF Char appearance without procedural placeholder overlays.
	pass
