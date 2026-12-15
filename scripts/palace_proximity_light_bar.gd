extends Node3D
## Horizontal royal light strip shown only while the player is close enough to use the portal.

@export var indicator_width: float = 2.8
@export var interaction_radius: float = 3.6
@export var local_offset: Vector3 = Vector3(0.0, 0.98, 0.0)
@export var light_color: Color = Color(1.0, 0.78, 0.34)

var _strip: MeshInstance3D
var _material: StandardMaterial3D
var _pulse_time := 0.0


func _ready() -> void:
	name = "PalaceProximityLightBar"
	var mesh := BoxMesh.new()
	mesh.size = Vector3(maxf(indicator_width, 0.5), 0.055, 0.075)
	_strip = MeshInstance3D.new()
	_strip.name = "HorizontalLightStrip"
	_strip.mesh = mesh
	_strip.position = local_offset
	_strip.add_to_group("city_world_geometry")
	_material = StandardMaterial3D.new()
	_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_material.albedo_color = light_color
	_material.emission_enabled = true
	_material.emission = light_color
	_material.emission_energy_multiplier = 1.8
	_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_strip.material_override = _material
	add_child(_strip)
	_strip.visible = false
	set_process(true)


func _process(delta: float) -> void:
	var scene := get_tree().current_scene
	var player := scene.get_node_or_null("Player") as Node3D if is_instance_valid(scene) else null
	var should_show := false
	if is_instance_valid(player) and not player.is_queued_for_deletion():
		should_show = player.global_position.distance_to(global_position) <= interaction_radius + 0.65
	_strip.visible = should_show
	if should_show:
		_pulse_time += delta
		var pulse := 1.55 + 0.45 * (0.5 + 0.5 * sin(_pulse_time * 3.0))
		_material.emission_energy_multiplier = pulse
