import bpy, os, json, sys

# Retarget the supplied Mixamo walk/run clips onto the approved TF Char armature.
# The original character asset is imported unchanged; only a generated CI artifact is exported.
ROOT = os.path.abspath("assets")
TARGET = os.path.join(ROOT, "TF_char_main_original_textured-rigged.glb")
SOURCES = [
    ("walk", os.path.join(ROOT, "Start Walking.fbx"), "fbx"),
    ("run", os.path.join(ROOT, "Meshy_AI_TF_Char_Mixamo_Upload_20261210_animate.glb"), "glb"),
]
OUT = os.path.abspath("tf-retarget-output")
os.makedirs(OUT, exist_ok=True)

MAP = {
    "pelvis":"mixamorig:Hips",
    "spine_01":"mixamorig:Spine", "spine_02":"mixamorig:Spine1",
    "spine_03":"mixamorig:Spine2", "neck_01":"mixamorig:Neck",
    "head":"mixamorig:Head",
    "clavicle_l":"mixamorig:LeftShoulder", "upperarm_l":"mixamorig:LeftArm",
    "lowerarm_l":"mixamorig:LeftForeArm", "hand_l":"mixamorig:LeftHand",
    "clavicle_r":"mixamorig:RightShoulder", "upperarm_r":"mixamorig:RightArm",
    "lowerarm_r":"mixamorig:RightForeArm", "hand_r":"mixamorig:RightHand",
    "thigh_l":"mixamorig:LeftUpLeg", "calf_l":"mixamorig:LeftLeg",
    "foot_l":"mixamorig:LeftFoot", "ball_l":"mixamorig:LeftToeBase",
    "thigh_r":"mixamorig:RightUpLeg", "calf_r":"mixamorig:RightLeg",
    "foot_r":"mixamorig:RightFoot", "ball_r":"mixamorig:RightToeBase",
}
for side in ("l", "r"):
    src_side = "Left" if side == "l" else "Right"
    for finger, mix in (("thumb", "Thumb"), ("index", "Index"), ("middle", "Middle"), ("ring", "Ring"), ("pinky", "Pinky")):
        for i in range(1,4):
            MAP[f"{finger}_0{i}_{side}"] = f"mixamorig:{src_side}Hand{mix}{i}"

def import_asset(path, kind):
    before = set(bpy.context.scene.objects)
    if kind == "glb":
        bpy.ops.import_scene.gltf(filepath=path)
    else:
        bpy.ops.import_scene.fbx(filepath=path, automatic_bone_orientation=False)
    return [o for o in bpy.context.scene.objects if o not in before]

bpy.ops.wm.read_factory_settings(use_empty=True)
target_objects = import_asset(TARGET, "glb")
target_arms = [o for o in target_objects if o.type == "ARMATURE"]
if not target_arms:
    raise RuntimeError("TF_CHAR_ARMATURE_MISSING")
target = max(target_arms, key=lambda a: len(a.data.bones))
if len(target.data.bones) != 66:
    raise RuntimeError(f"UNEXPECTED_TF_BONE_COUNT:{len(target.data.bones)}")
target_meshes = [o for o in target_objects if o.type == "MESH"]
if not target_meshes:
    raise RuntimeError("TF_CHAR_MESHES_MISSING")

results = []
for label, path, kind in SOURCES:
    if not os.path.isfile(path):
        raise RuntimeError("ANIMATION_SOURCE_MISSING:" + path)
    source_objects = import_asset(path, kind)
    source_arms = [o for o in source_objects if o.type == "ARMATURE"]
    if not source_arms:
        raise RuntimeError("SOURCE_ARMATURE_MISSING:" + label)
    source = max(source_arms, key=lambda a: len(a.data.bones))
    action = source.animation_data.action if source.animation_data else None
    if action is None:
        raise RuntimeError("SOURCE_ACTION_MISSING:" + label)
    mapped = []
    for target_name, source_name in MAP.items():
        if target.data.bones.get(target_name) and source.data.bones.get(source_name):
            pb = target.pose.bones.get(target_name)
            con = pb.constraints.new("COPY_ROTATION")
            con.name = "TF_Retarget_" + label
            con.target = source
            con.subtarget = source_name
            con.owner_space = "LOCAL"
            con.target_space = "LOCAL"
            con.mix_mode = "REPLACE"
            mapped.append(target_name)
    if len(mapped) < 18:
        raise RuntimeError(f"INSUFFICIENT_BONE_MAPPING:{label}:{len(mapped)}")
    # Root/pelvis translation follows the source hips in armature-local space.
    pelvis = target.pose.bones.get("pelvis")
    if pelvis and source.pose.bones.get("mixamorig:Hips"):
        loc = pelvis.constraints.new("COPY_LOCATION")
        loc.name = "TF_Retarget_Root_" + label
        loc.target = source
        loc.subtarget = "mixamorig:Hips"
        loc.owner_space = "LOCAL"
        loc.target_space = "LOCAL"
        loc.use_offset = True

    target.animation_data_create()
    target.animation_data.action = None
    start, end = [int(v) for v in action.frame_range]
    scene = bpy.context.scene
    scene.frame_start, scene.frame_end = start, end
    scene.frame_set(start)
    bpy.ops.object.select_all(action="DESELECT")
    target.select_set(True)
    bpy.context.view_layer.objects.active = target
    bpy.ops.nla.bake(frame_start=start, frame_end=end, step=1,
        only_selected=False, visual_keying=True, clear_constraints=True,
        use_current_action=True, bake_types={"POSE"})
    baked = target.animation_data.action if target.animation_data else None
    if baked is None or not baked.fcurves:
        raise RuntimeError("RETARGET_BAKE_EMPTY:" + label)
    baked.name = "TF_" + label.upper()
    tracks = sorted({fc.data_path.split('"')[1] for fc in baked.fcurves if 'pose.bones["' in fc.data_path})
    if len(tracks) < 18:
        raise RuntimeError(f"RETARGET_TRACKS_TOO_FEW:{label}:{len(tracks)}")
    results.append({"clip":label,"frames":[start,end],"mapped_bones":len(mapped),"baked_bone_tracks":len(tracks)})
    # Remove the source rig and source meshes; keep only the approved TF model.
    for obj in source_objects:
        bpy.data.objects.remove(obj, do_unlink=True)

# Export only original TF meshes + armature with generated actions.
bpy.ops.object.select_all(action="DESELECT")
for obj in target_objects:
    if obj.name in bpy.data.objects:
        obj.select_set(True)
bpy.context.view_layer.objects.active = target
out_file = os.path.join(OUT, "tf_character_retargeted_walk_run.glb")
bpy.ops.export_scene.gltf(filepath=out_file, export_format="GLB", use_selection=True,
    export_animations=True, export_skins=True, export_morph=True)
report = {"status":"RETARGET_ARTIFACT_EXPORTED","source_character":"TF_char_main_original_textured-rigged.glb",
          "character_bones":len(target.data.bones),"clips":results,"output":out_file,
          "note":"Generated artifact only; original project assets and player scene are unchanged."}
with open(os.path.join(OUT,"retarget-report.json"),"w") as f:
    json.dump(report,f,indent=2)
print("TF_RETARGET_RESULT=" + json.dumps(report))
