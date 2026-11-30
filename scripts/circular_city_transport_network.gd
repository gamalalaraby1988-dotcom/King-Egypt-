extends Node3D
## Lightweight circular road network and elevated southern royal boundary arc.
## The royal route joins both ends to the outermost circular road.

const ROAD := Color(0.105, 0.12, 0.14)
const ROAD_EDGE := Color(0.82, 0.62, 0.28)
const GOLD := Color(0.88, 0.66, 0.27)
const CITY_CENTER := Vector3(0.0, 0.0, -55.0)
const RING_RADII := [175.0, 215.0, 255.0]
const RING_SEGMENTS := 32
const RING_WIDTH := 10.0
const ROYAL_ROUTE_WIDTH := 34.0
const ROYAL_ROUTE_HEIGHT := 8.0
const ROYAL_ROUTE_SEGMENTS := 36
# Keep the circular viewing plaza on the city-facing (north/inward) side
# of the southern royal road. The road geometry itself remains unchanged.
const PANORAMA_PLAZA_INWARD_OFFSET := 65.0

func _ready() -> void:
	name = "CircularCityTransportNetwork"
	_build_circular_rings()
	_build_radial_shortcuts()
	_build_road_safety_markings()
	_build_royal_panorama_link()

func _material(color: Color, metallic: float = 0.0, roughness: float = 0.78) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.metallic = metallic
	material.roughness = roughness
	return material

func _add_road_box(label: String, size: Vector3, at: Vector3, rotation: Vector3 = Vector3.ZERO) -> void:
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = label
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_node.mesh = mesh
	mesh_node.position = at
	mesh_node.rotation = rotation
	mesh_node.material_override = _material(ROAD)
	mesh_node.add_to_group("city_world_geometry")
	add_child(mesh_node)

	var body := StaticBody3D.new()
	body.name = label + "Collision"
	body.position = at
	body.rotation = rotation
	body.add_to_group("city_world_geometry")
	var shape_node := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	shape_node.shape = shape
	body.add_child(shape_node)
	add_child(body)

func _build_circular_rings() -> void:
	for ring_index in range(RING_RADII.size()):
		var radius: float = RING_RADII[ring_index]
		var arc_length := TAU * radius / float(RING_SEGMENTS)
		for segment_index in range(RING_SEGMENTS):
			var angle := TAU * float(segment_index) / float(RING_SEGMENTS)
			var next_angle := TAU * float(segment_index + 1) / float(RING_SEGMENTS)
			var midpoint := (angle + next_angle) * 0.5
			var at := CITY_CENTER + Vector3(cos(midpoint) * radius, 0.055, sin(midpoint) * radius)
			_add_road_box(
				"RoyalCircularRoad_R%d_S%d" % [ring_index + 1, segment_index + 1],
				Vector3(RING_WIDTH, 0.12, arc_length * 1.08),
				at,
				Vector3(0.0, -midpoint, 0.0)
			)

func _build_radial_shortcuts() -> void:
	for spoke_index in range(6):
		var angle := TAU * float(spoke_index) / 6.0
		var inner_radius := RING_RADII[0] - 3.0
		var outer_radius := RING_RADII[2] + 3.0
		var midpoint_radius := (inner_radius + outer_radius) * 0.5
		var length := outer_radius - inner_radius
		var at := CITY_CENTER + Vector3(cos(angle) * midpoint_radius, 0.065, sin(angle) * midpoint_radius)
		_add_road_box(
			"RoyalRadialShortcut_%d" % (spoke_index + 1),
			Vector3(9.0, 0.12, length),
			at,
			Vector3(0.0, PI * 0.5 - angle, 0.0)
		)


func _build_road_safety_markings() -> void:
	# Zebra crossings are placed only where the six radial connectors meet the
	# three circular roads. They are visual markings, not extra collision bodies.
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(0.58, 0.035, RING_WIDTH - 0.8)
	var stripe_material := _material(Color(0.91, 0.89, 0.82), 0.0, 0.88)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = stripe_mesh
	var transforms: Array[Transform3D] = []
	for ring_index in range(RING_RADII.size()):
		var radius: float = RING_RADII[ring_index]
		for spoke_index in range(6):
			var angle := TAU * float(spoke_index) / 6.0
			var radial := Vector3(cos(angle), 0.0, sin(angle))
			var crossing_center := CITY_CENTER + radial * radius
			# Each stripe runs across the radial road; the five stripes are
			# spaced along the road direction to form a proper zebra crossing.
			var yaw := -angle
			for stripe_index in range(5):
				var offset := (float(stripe_index) - 2.0) * 1.18
				var at := crossing_center + radial * offset + Vector3(0.0, 0.145, 0.0)
				transforms.append(Transform3D(Basis(Vector3.UP, yaw), at))
	multi.instance_count = transforms.size()
	for index in range(transforms.size()):
		multi.set_instance_transform(index, transforms[index])
	var crossings := MultiMeshInstance3D.new()
	crossings.name = "RoyalRingRadialZebraCrossings"
	crossings.multimesh = multi
	crossings.material_override = stripe_material
	crossings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	crossings.add_to_group("city_world_geometry")
	add_child(crossings)

func _add_route_segment(label: String, start: Vector3, finish: Vector3, width: float) -> void:
	var delta := finish - start
	var length := delta.length()
	if length <= 0.1:
		return
	var midpoint := (start + finish) * 0.5
	var mesh_node := MeshInstance3D.new()
	mesh_node.name = label
	var mesh := BoxMesh.new()
	mesh.size = Vector3(width, 0.62, length + 0.8)
	mesh_node.mesh = mesh
	mesh_node.position = midpoint
	mesh_node.material_override = _material(ROAD)
	mesh_node.add_to_group("city_world_geometry")
	add_child(mesh_node)
	mesh_node.look_at(finish, Vector3.UP)

	var body := StaticBody3D.new()
	body.name = label + "Collision"
	body.position = midpoint
	body.add_to_group("city_world_geometry")
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	body.look_at(finish, Vector3.UP)

	# Steel highway guardrail on both edges, with closely spaced support posts.
	var horizontal := Vector3(delta.x, 0.0, delta.z).normalized()
	var side := horizontal.cross(Vector3.UP).normalized()
	for edge in [-1.0, 1.0]:
		var rail_start: Vector3 = start + side * edge * (width * 0.5 - 0.7) + Vector3(0.0, 1.05, 0.0)
		var rail_finish: Vector3 = finish + side * edge * (width * 0.5 - 0.7) + Vector3(0.0, 1.05, 0.0)
		var rail_mid: Vector3 = (rail_start + rail_finish) * 0.5
		var rail := MeshInstance3D.new()
		rail.name = label + ("_SteelGuardrail_Outer" if edge > 0.0 else "_SteelGuardrail_Inner")
		var rail_mesh := BoxMesh.new()
		rail_mesh.size = Vector3(0.22, 0.42, length + 0.7)
		rail.mesh = rail_mesh
		rail.position = rail_mid
		rail.material_override = _material(Color(0.48, 0.51, 0.53), 0.78, 0.34)
		rail.add_to_group("city_world_geometry")
		add_child(rail)
		rail.look_at(rail_finish, Vector3.UP)
		var post_count := maxi(2, int(ceil(length / 7.0)))
		for post_index in range(post_count + 1):
			var t := float(post_index) / float(post_count)
			var post := MeshInstance3D.new()
			post.name = label + "_GuardrailPost"
			var post_mesh := BoxMesh.new()
			post_mesh.size = Vector3(0.18, 1.05, 0.18)
			post.mesh = post_mesh
			post.position = rail_start.lerp(rail_finish, t) - Vector3(0.0, 0.55, 0.0)
			post.material_override = _material(Color(0.34, 0.37, 0.39), 0.72, 0.4)
			post.add_to_group("city_world_geometry")
			add_child(post)

func _build_royal_panorama_link() -> void:
	# The royal road is the southern outer boundary, opposite the waterfront.
	var west_join := CITY_CENTER + Vector3(-RING_RADII[2], 0.0, 0.0)
	var east_join := CITY_CENTER + Vector3(RING_RADII[2], 0.0, 0.0)
	# Cubic controls preserve the circular road's tangent at both joins.
	# The arc rises only after leaving the ring and returns to the exact ring level.
	var control_a := west_join + Vector3(0.0, 0.0, 520.0)
	var control_b := east_join + Vector3(0.0, 0.0, 520.0)
	var route_points: Array[Vector3] = []
	var route_widths: Array[float] = []
	for i in range(ROYAL_ROUTE_SEGMENTS + 1):
		var t := float(i) / float(ROYAL_ROUTE_SEGMENTS)
		var one_minus_t := 1.0 - t
		var horizontal_point := west_join * (one_minus_t * one_minus_t * one_minus_t)
		horizontal_point += control_a * (3.0 * one_minus_t * one_minus_t * t)
		horizontal_point += control_b * (3.0 * one_minus_t * t * t)
		horizontal_point += east_join * (t * t * t)
		var ramp_factor := sin(t * PI)
		route_points.append(horizontal_point + Vector3(0.0, 0.055 + ramp_factor * ROYAL_ROUTE_HEIGHT, 0.0))
		route_widths.append(lerpf(RING_WIDTH, ROYAL_ROUTE_WIDTH, ramp_factor))

	for i in range(route_points.size() - 1):
		var segment_width := (route_widths[i] + route_widths[i + 1]) * 0.5
		_add_route_segment("RoyalSemicircleRoad_%02d" % (i + 1), route_points[i], route_points[i + 1], segment_width)

	# Both ends of the southern royal arc meet the outermost circular road; inner branches are intentionally omitted to preserve desert space.
	var panorama_center := route_points[ROYAL_ROUTE_SEGMENTS / 2]
	# The road stays on its approved alignment; only the viewing plaza is
	# positioned inward, leaving a clear gap between the plaza and roadway.
	var plaza_center := panorama_center + Vector3(0.0, 0.0, -PANORAMA_PLAZA_INWARD_OFFSET)
	_build_royal_panorama_plaza(plaza_center)


func _build_royal_panorama_plaza(center: Vector3) -> void:
	var deck := MeshInstance3D.new()
	deck.name = "RoyalPanoramaPlazaDeck"
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 31.0
	cylinder.bottom_radius = 31.0
	cylinder.height = 0.9
	cylinder.radial_segments = 48
	deck.mesh = cylinder
	deck.position = center + Vector3(0.0, -0.18, 0.0)
	deck.material_override = _material(Color(0.22, 0.20, 0.18), 0.28, 0.48)
	deck.add_to_group("city_world_geometry")
	add_child(deck)

	# Thin procedural interlock surface: one draw call, no individual tile nodes.
	# It sits on the existing deck and reuses its collision, keeping Android cost low.
	var paver_overlay := MeshInstance3D.new()
	paver_overlay.name = "RoyalPanoramaInterlockPaving"
	var paver_mesh := CylinderMesh.new()
	paver_mesh.top_radius = 30.55
	paver_mesh.bottom_radius = 30.55
	paver_mesh.height = 0.025
	paver_mesh.radial_segments = 64
	paver_overlay.mesh = paver_mesh
	paver_overlay.position = center + Vector3(0.0, 0.285, 0.0)
	paver_overlay.material_override = _royal_interlock_material()
	paver_overlay.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paver_overlay.add_to_group("city_world_geometry")
	add_child(paver_overlay)

	var body := StaticBody3D.new()
	body.name = "RoyalPanoramaPlazaCollision"
	body.position = deck.position
	body.add_to_group("city_world_geometry")
	var collision := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 31.0
	shape.height = 1.0
	collision.shape = shape
	body.add_child(collision)
	add_child(body)

	# Two concentric gold inlays frame the royal observation terrace.
	for ring_index in range(2):
		var torus_node := MeshInstance3D.new()
		torus_node.name = "RoyalPlazaGoldInlay_%d" % ring_index
		var torus := TorusMesh.new()
		torus.inner_radius = 29.0 - float(ring_index) * 2.0
		torus.outer_radius = torus.inner_radius + 0.28
		torus_node.mesh = torus
		torus_node.position = center + Vector3(0.0, 0.36, 0.0)
		torus_node.material_override = _material(GOLD, 0.82, 0.28)
		torus_node.add_to_group("city_world_geometry")
		add_child(torus_node)

	# Central royal fountain and illuminated founder/city emblem.
	var fountain_base := MeshInstance3D.new()
	fountain_base.name = "RoyalPanoramaFountainBase"
	var fountain_mesh := CylinderMesh.new()
	fountain_mesh.top_radius = 5.0
	fountain_mesh.bottom_radius = 6.0
	fountain_mesh.height = 0.75
	fountain_base.mesh = fountain_mesh
	fountain_base.position = center + Vector3(0.0, 0.72, 0.0)
	fountain_base.material_override = _material(GOLD, 0.7, 0.26)
	fountain_base.add_to_group("city_world_geometry")
	add_child(fountain_base)

	var water := MeshInstance3D.new()
	water.name = "RoyalPanoramaFountainWater"
	var water_mesh := CylinderMesh.new()
	water_mesh.top_radius = 4.45
	water_mesh.bottom_radius = 4.45
	water_mesh.height = 0.16
	water.mesh = water_mesh
	water.position = center + Vector3(0.0, 1.16, 0.0)
	water.material_override = _material(Color(0.08, 0.42, 0.55), 0.5, 0.18)
	water.add_to_group("city_world_geometry")
	add_child(water)

	var emblem := Label3D.new()
	emblem.name = "RoyalPanoramaCityEmblem"
	emblem.text = "KING OF EGYPT CITY"
	emblem.position = center + Vector3(0.0, 2.4, -12.0)
	emblem.font_size = 52
	emblem.pixel_size = 0.014
	emblem.modulate = Color(1.0, 0.82, 0.43)
	emblem.outline_size = 8
	emblem.add_to_group("city_world_geometry")
	add_child(emblem)

	var sign := Label3D.new()
	sign.name = "RoyalPanoramaPlazaSign"
	sign.text = "ROYAL PANORAMIC PLAZA"
	sign.position = center + Vector3(0.0, 4.0, 14.0)
	sign.font_size = 38
	sign.pixel_size = 0.012
	sign.modulate = Color(1.0, 0.86, 0.58)
	sign.outline_size = 7
	sign.add_to_group("city_world_geometry")
	add_child(sign)

	# Low-cost royal light pillars define the plaza perimeter without heavy dynamic effects.
	for i in range(16):
		var angle := TAU * float(i) / 16.0
		var pillar := MeshInstance3D.new()
		pillar.name = "RoyalPlazaLightPillar_%02d" % i
		var pillar_mesh := BoxMesh.new()
		pillar_mesh.size = Vector3(0.65, 3.2, 0.65)
		pillar.mesh = pillar_mesh
		pillar.position = center + Vector3(cos(angle) * 26.5, 1.55, sin(angle) * 26.5)
		pillar.material_override = _material(GOLD, 0.76, 0.3)
		pillar.add_to_group("city_world_geometry")
		add_child(pillar)

func _royal_interlock_material() -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
uniform vec3 paver_a : source_color = vec3(0.48, 0.40, 0.30);
uniform vec3 paver_b : source_color = vec3(0.56, 0.47, 0.35);
uniform vec3 joint_color : source_color = vec3(0.20, 0.17, 0.13);
void fragment() {
	vec2 tiled_uv = UV * vec2(38.0, 38.0);
	float row = floor(tiled_uv.y);
	float stagger = mod(row, 2.0) * 0.5;
	vec2 cell_uv = fract(vec2(tiled_uv.x + stagger, tiled_uv.y));
	float edge = min(min(cell_uv.x, 1.0 - cell_uv.x), min(cell_uv.y, 1.0 - cell_uv.y));
	float joint = 1.0 - smoothstep(0.025, 0.055, edge);
	float variation = mod(floor(tiled_uv.x + stagger) + row, 2.0);
	vec3 stone = mix(paver_a, paver_b, variation * 0.28);
	ALBEDO = mix(stone, joint_color, joint * 0.82);
	ROUGHNESS = 0.88;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	return material

