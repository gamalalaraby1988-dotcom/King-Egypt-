extends SceneTree

const MODEL_PATH := "res://assets/review/blender_candidate.fbx"

func _initialize() -> void:
    call_deferred("_run")

func _run() -> void:
    var report: Array[String] = []
    var resource := ResourceLoader.load(MODEL_PATH)
    if resource == null:
        push_error("Could not load imported FBX resource: " + MODEL_PATH)
        quit(1)
        return
    if not (resource is PackedScene):
        push_error("Imported FBX did not resolve to a PackedScene. Type: " + resource.get_class())
        quit(1)
        return

    var instance := (resource as PackedScene).instantiate()
    if instance == null:
        push_error("Could not instantiate imported FBX scene.")
        quit(1)
        return
    root.add_child(instance)
    await process_frame

    var counts := {"meshes": 0, "skeletons": 0, "bones": 0, "animation_players": 0, "animations": 0, "materials": 0}
    _scan(instance, counts, report)

    report.push_front("BLENDER_FBX_GODOT_IMPORT status=passed")
    report.append("Scene path: " + MODEL_PATH)
    report.append("Meshes: " + str(counts.meshes))
    report.append("Skeletons: " + str(counts.skeletons))
    report.append("Bones: " + str(counts.bones))
    report.append("AnimationPlayers: " + str(counts.animation_players))
    report.append("Animations: " + str(counts.animations))
    report.append("Assigned surface materials: " + str(counts.materials))
    for line in report:
        print(line)
    quit(0)

func _scan(node: Node, counts: Dictionary, report: Array[String]) -> void:
    if node is MeshInstance3D:
        counts.meshes += 1
        var mesh_instance := node as MeshInstance3D
        if mesh_instance.mesh != null:
            for surface in range(mesh_instance.mesh.get_surface_count()):
                if mesh_instance.get_active_material(surface) != null:
                    counts.materials += 1
    if node is Skeleton3D:
        counts.skeletons += 1
        counts.bones += (node as Skeleton3D).get_bone_count()
    if node is AnimationPlayer:
        counts.animation_players += 1
        var player := node as AnimationPlayer
        var names := player.get_animation_list()
        counts.animations += names.size()
        report.append("AnimationPlayer '" + node.name + "': " + ", ".join(names))
    for child in node.get_children():
        _scan(child, counts, report)
