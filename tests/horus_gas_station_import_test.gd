extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var document := GLTFDocument.new()
    var state := GLTFState.new()
    var error := document.append_from_file("res://assets/models/horus_gas_station/GLBGasStation.glb", state)
    if error != OK:
        push_error("HORUS_ORIGINAL_GAS_STATION_TEST failed: GLTFDocument parse error %s" % error)
        quit(1)
        return
    var instance := document.generate_scene(state)
    if instance == null:
        push_error("HORUS_ORIGINAL_GAS_STATION_TEST failed: GLTFDocument could not generate scene")
        quit(1)
        return
    var meshes: int = _count_meshes(instance)
    if meshes < 1:
        push_error("HORUS_ORIGINAL_GAS_STATION_TEST failed: no MeshInstance3D nodes found")
        instance.free()
        quit(1)
        return
    instance.free()

    var main_scene := load("res://scenes/main.tscn") as PackedScene
    if main_scene == null:
        push_error("HORUS_ORIGINAL_GAS_STATION_TEST failed: main scene did not load")
        quit(1)
        return
    var city := main_scene.instantiate()
    if city == null:
        push_error("HORUS_ORIGINAL_GAS_STATION_TEST failed: main scene did not instantiate")
        quit(1)
        return
    root.add_child(city)
    await process_frame
    var station_node := _find_named(city, "HorusGasStationGLB")
    if station_node == null:
        push_error("HORUS_ORIGINAL_GAS_STATION_TEST failed: HorusGasStationGLB is absent from the live city scene")
        city.queue_free()
        quit(1)
        return
    print("HORUS_ORIGINAL_GAS_STATION_TEST status=passed mesh_nodes=", meshes, " city_station=present main_scene=instantiated")
    city.queue_free()
    quit(0)

func _find_named(node: Node, target: String) -> Node:
    if node.name == target:
        return node
    for child in node.get_children():
        var found := _find_named(child, target)
        if found != null:
            return found
    return null

func _count_meshes(node: Node):
    var total := 1 if node is MeshInstance3D else 0
    for child in node.get_children():
        total += _count_meshes(child)
    return total
