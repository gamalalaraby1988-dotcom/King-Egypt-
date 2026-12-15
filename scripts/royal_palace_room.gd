extends Node3D
## Self-contained royal palace destination. Geometry, collision and portal
## identifiers intentionally mirror the former generated interior.

@export var room_id: String = "throne"
@export var room_label: String = "قاعة العرش الملكية"
@export var palace_center: Vector3 = Vector3(-10, 0, -9)
@export_enum("south", "north") var door_side: String = "south"
@export var room_color: Color = Color(0.52, 0.34, 0.22)

const PORTAL_SCRIPT := preload("res://scripts/palace_portal_interaction.gd")
const SLOT_SCRIPT_PATH := "res://scripts/arcade_slot_machine.gd"


func _ready() -> void:
	_build_room()


func _room_prefix() -> String:
	match room_id:
		"throne":
			return "ThroneHall"
		"celebration":
			return "CelebrationHall"
		"casino":
			return "EuropeanCasino"
		"vip":
			return "VIPLounge"
		"garden":
			return "IndoorGarden"
	return room_id.capitalize()


func _build_room() -> void:
	_create_room_shell()
	_create_room_portal()
	_create_room_plaque()
	match room_id:
		"throne":
			_create_throne_furniture()
		"celebration":
			_create_celebration_furniture()
		"casino":
			_create_casino_machines()
		"vip":
			_create_vip_furniture()
		"garden":
			_create_garden_furniture()
	if room_id != "casino":
		_create_box(self, _room_prefix() + "Feature", Vector3(2.2,0.9,0.9), Vector3(0,0.75,0.7), room_color, true)


func _create_room_shell() -> void:
	var prefix := _room_prefix()
	var width := 9.5
	var depth := 8.0
	var height := 5.2
	var wall_color := Color(0.76,0.68,0.54)
	_create_box(self, prefix + "Floor", Vector3(width,0.3,depth), Vector3(0,0.025,0), room_color.lightened(0.32), true)
	_create_box(self, prefix + "LeftWall", Vector3(0.3,height,depth), Vector3(-width*0.5,height*0.5,0), wall_color, true)
	_create_box(self, prefix + "RightWall", Vector3(0.3,height,depth), Vector3(width*0.5,height*0.5,0), wall_color, true)
	var door_width := 2.8
	if door_side == "south":
		_create_box(self, prefix + "BackWall", Vector3(width,height,0.3), Vector3(0,height*0.5,-depth*0.5), wall_color, true)
		_create_box(self, prefix + "FrontWallLeft", Vector3((width-door_width)*0.5,height,0.3), Vector3(-(width+door_width)*0.25,height*0.5,depth*0.5), wall_color, true)
		_create_box(self, prefix + "FrontWallRight", Vector3((width-door_width)*0.5,height,0.3), Vector3((width+door_width)*0.25,height*0.5,depth*0.5), wall_color, true)
	else:
		_create_box(self, prefix + "FrontWall", Vector3(width,height,0.3), Vector3(0,height*0.5,depth*0.5), wall_color, true)
		_create_box(self, prefix + "BackWallLeft", Vector3((width-door_width)*0.5,height,0.3), Vector3(-(width+door_width)*0.25,height*0.5,-depth*0.5), wall_color, true)
		_create_box(self, prefix + "BackWallRight", Vector3((width-door_width)*0.5,height,0.3), Vector3((width+door_width)*0.25,height*0.5,-depth*0.5), wall_color, true)
	_create_box(self, prefix + "DoorLintel", Vector3(door_width,0.7,0.34), Vector3(0,height-0.35,4.0 if door_side == "south" else -4.0), Color(0.86,0.67,0.30), true)


func _create_room_portal() -> void:
	var prefix := _room_prefix()
	var portal := Node3D.new()
	portal.name = prefix + "Door"
	portal.set_script(PORTAL_SCRIPT)
	portal.position = Vector3(0,0,4.35 if door_side == "south" else -4.35)
	portal.set_meta("palace_portal_target", room_id)
	portal.set_meta("palace_portal_side", "room")
	portal.set_meta("palace_portal_label", "دخول " + room_label)
	portal.set_meta("palace_room_center", palace_center)
	portal.set_meta("palace_door_side", door_side)
	add_child(portal)
	_create_box(portal, "PortalMarker", Vector3(1.7,2.5,0.14), Vector3(0,1.25,0), Color(0.86,0.67,0.30))
	var light_bar := Node3D.new()
	light_bar.set_script(load("res://scripts/palace_proximity_light_bar.gd"))
	light_bar.set("indicator_width", 2.8)
	light_bar.set("interaction_radius", 3.6)
	light_bar.set("local_offset", Vector3(0.0, 0.98, 0.0))
	portal.add_child(light_bar)
	var sign := Label3D.new()
	sign.text = "دخول " + room_label
	sign.position = Vector3(0,3.0,0)
	sign.font_size = 21
	sign.pixel_size = 0.012
	sign.modulate = Color(1.0,0.9,0.66)
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	portal.add_child(sign)


func _create_room_plaque() -> void:
	var prefix := _room_prefix()
	var plaque := Label3D.new()
	plaque.name = prefix + "Plaque"
	plaque.text = room_label
	plaque.position = Vector3(0,3.2,-3.55)
	plaque.font_size = 25
	plaque.pixel_size = 0.012
	plaque.modulate = Color(1.0,0.88,0.58)
	plaque.outline_size = 7
	add_child(plaque)


func _create_throne_furniture() -> void:
	_create_box(self, "ThroneDais", Vector3(3.8,0.45,2.6), Vector3(0,0.48,-1.5), Color(0.58,0.43,0.24), true)
	_create_box(self, "ThroneSeat", Vector3(1.8,1.8,1.0), Vector3(0,1.6,-1.5), Color(0.42,0.12,0.12), true)


func _create_celebration_furniture() -> void:
	for i in range(3):
		var x := -2.0 + float(i) * 2.0
		_create_box(self, "CelebrationTable_%d" % i, Vector3(1.3,0.18,1.3), Vector3(x,0.85,-0.2), Color(0.48,0.27,0.14), true)


func _create_casino_machines() -> void:
	var slot_script := load(SLOT_SCRIPT_PATH) as Script
	if slot_script == null:
		push_warning("تعذر تحميل ماكينة السلوت الملكية.")
		return
	var machines := [
		{"id":"vip_royal_classic", "title":"Royal Classic", "subtitle":"ROYAL SLOT", "accent":Color(0.82,0.62,0.25), "body":Color(0.055,0.075,0.09), "offset":Vector3(-3.2,0,-1.35)},
		{"id":"vip_diamond_royale", "title":"Diamond Royale", "subtitle":"DIAMOND VIP", "accent":Color(0.55,0.82,0.92), "body":Color(0.035,0.07,0.12), "offset":Vector3(0,0,-1.35)},
		{"id":"vip_golden_crown", "title":"Golden Crown", "subtitle":"ROYAL JACKPOT", "accent":Color(0.92,0.72,0.28), "body":Color(0.12,0.055,0.035), "offset":Vector3(3.2,0,-1.35)}
	]
	for definition in machines:
		var machine := Node3D.new()
		machine.name = str(definition["id"])
		machine.set_script(slot_script)
		machine.set("machine_id", str(definition["id"]))
		machine.set("zone_id", "european_vip_casino")
		machine.set("machine_title", str(definition["title"]))
		machine.set("machine_subtitle", str(definition["subtitle"]))
		machine.set("accent_color", definition["accent"])
		machine.set("body_color", definition["body"])
		machine.position = definition["offset"]
		add_child(machine)


func _create_vip_furniture() -> void:
	for i in range(2):
		_create_box(self, "VIPSofa_%d" % i, Vector3(2.5,0.7,0.9), Vector3(-1.5 + float(i)*3.0,0.42,1.0), Color(0.12,0.20,0.28), true)


func _create_garden_furniture() -> void:
	for i in range(3):
		var x := -2.0 + float(i)*1.8
		_create_box(self, "GardenPlanter_%d" % i, Vector3(1.3,0.6,1.3), Vector3(x,0.42,1.0), Color(0.20,0.36,0.22), true)
		_create_box(self, "GardenPlant_%d" % i, Vector3(0.55,1.6,0.55), Vector3(x,1.45,1.0), Color(0.15,0.42,0.20))


func _material(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.9
	return material


func _create_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, color: Color, collision: bool = false) -> void:
	var mesh_instance := MeshInstance3D.new()
	mesh_instance.name = node_name
	mesh_instance.add_to_group("city_world_geometry")
	var mesh := BoxMesh.new()
	mesh.size = size
	mesh_instance.mesh = mesh
	mesh_instance.position = pos
	mesh_instance.material_override = _material(color)
	parent.add_child(mesh_instance)
	if collision:
		var body := StaticBody3D.new()
		body.name = node_name + "Collision"
		body.add_to_group("city_world_geometry")
		var shape_node := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		shape_node.shape = shape
		body.position = pos
		body.add_child(shape_node)
		parent.add_child(body)
