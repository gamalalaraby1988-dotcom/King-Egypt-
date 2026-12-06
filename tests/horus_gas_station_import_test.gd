extends SceneTree

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var model_path := "res://assets/models/horus-gas-station.glb"
    var packed := load(model_path) as PackedScene
    if packed == null:
        push_error("HORUS_GAS_STATION_TEST failed: GLB did not import as PackedScene")
        quit(1)
        return
    var instance := packed.instantiate()
    if instance == null:
        push_error("HORUS_GAS_STATION_TEST failed: could not instantiate GLB")
        quit(1)
        return
    var meshes := _count_meshes(instance)
    if meshes < 1:
        push_error("HORUS_GAS_STATION_TEST failed: no MeshInstance3D nodes found")
        instance.free()
        quit(1)
        return
    instance.free()

    var main_scene := load("res://scenes/main.tscn") as PackedScene
    if main_scene == null:
        push_error("HORUS_GAS_STATION_TEST failed: main scene did not load")
        quit(1)
        return
    var city := main_scene.instantiate()
    if city == null:
        push_error("HORUS_GAS_STATION_TEST failed: main scene did not instantiate")
        quit(1)
        return
    root.add_child(city)
    await process_frame
    print("HORUS_GAS_STATION_TEST status=passed mesh_nodes=", meshes, " main_scene=instantiated")
    city.queue_free()
    quit(0)

func _count_meshes(node: Node) -> int:
    var total := 1 if node is MeshInstance3D else 0
    for child in node.get_children():
        total += _count_meshes(child)
    return total
