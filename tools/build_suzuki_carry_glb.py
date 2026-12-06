import bpy, json
from pathlib import Path

root = Path("/tmp/suzuki")
usd_source = root / "nested" / "Suzuki+Carry2_usd" / "Suzuki Carry2.usd"
fbx_source = root / "nested" / "Files" / "Suzuki Carry.FBX"
out = Path("assets/models/suzuki-carry.glb")
if not usd_source.is_file():
    raise SystemExit(f"Missing approved Carry2 USD source: {usd_source}")
if not fbx_source.is_file():
    raise SystemExit(f"Missing original material reference FBX: {fbx_source}")

bpy.ops.wm.read_factory_settings(use_empty=True)
for module in ("io_scene_fbx", "io_scene_gltf2"):
    try:
        bpy.ops.preferences.addon_enable(module=module)
    except Exception as exc:
        print(f"Addon enable notice for {module}: {exc}")
if not hasattr(bpy.ops.wm, "usd_import"):
    raise SystemExit("Blender USD importer is unavailable")
if not hasattr(bpy.ops.import_scene, "fbx") or not hasattr(bpy.ops.export_scene, "gltf"):
    raise SystemExit("Blender FBX/glTF operators are unavailable")

# APPROVED DESIGN: Suzuki Carry2.usd is the game geometry source. The FBX is imported only as
# a material library so the original paint, glass, rubber and trim appearance
# is retained instead of accepting USD's gray headless preview materials.
result = bpy.ops.wm.usd_import(filepath=str(usd_source))
if "FINISHED" not in result:
    raise SystemExit(f"Carry2 USD import failed: {result}")
carry2_meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
if len(carry2_meshes) < 20:
    raise SystemExit(f"Carry2 USD geometry incomplete: only {len(carry2_meshes)} meshes")

bpy.ops.import_scene.fbx(filepath=str(fbx_source))
fbx_meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and o not in carry2_meshes]
material_library = {}
for obj in fbx_meshes:
    for slot in obj.material_slots:
        if slot.material:
            material_library.setdefault(slot.material.name, slot.material)
# Preserve the original FBX materials; USD uses underscore variants for some names.
aliases = {"S_Boya": "S Boya", "Rims_Gray": "Rims Gray"}
for obj in fbx_meshes:
    bpy.data.objects.remove(obj, do_unlink=True)

for obj in carry2_meshes:
    for slot in obj.material_slots:
        raw_name = slot.material.name if slot.material else None
        base_name = raw_name.rsplit(".", 1)[0] if raw_name and raw_name.rsplit(".", 1)[-1].isdigit() else raw_name
        src_name = aliases.get(base_name, base_name) if base_name else None
        src = material_library.get(src_name) if src_name else None
        if src:
            restored = src.copy()
            restored.name = slot.material.name
            slot.material = restored

def make_lamp(name, color, emission, strength, metallic=0.05, roughness=0.15):
    m = bpy.data.materials.new(name)
    m.diffuse_color = (*color, 1.0)
    m.use_nodes = True
    bs = m.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*color, 1.0)
    bs.inputs["Metallic"].default_value = metallic
    bs.inputs["Roughness"].default_value = roughness
    if "Coat Weight" in bs.inputs:
        bs.inputs["Coat Weight"].default_value = 0.72
    if "Coat Roughness" in bs.inputs:
        bs.inputs["Coat Roughness"].default_value = 0.08
    emission_key = "Emission Color" if "Emission Color" in bs.inputs else "Emission"
    if emission_key in bs.inputs:
        bs.inputs[emission_key].default_value = (*emission, 1.0)
    if "Emission Strength" in bs.inputs:
        bs.inputs["Emission Strength"].default_value = strength
    return m

white = make_lamp("SuzukiCarry_Realistic_White_Headlamp", (0.88, 0.93, 1.0), (0.72, 0.82, 1.0), 0.18, 0.08, 0.12)
amber = make_lamp("SuzukiCarry_Realistic_Amber_Signal", (1.0, 0.34, 0.035), (1.0, 0.19, 0.012), 0.12, 0.04, 0.16)
red = make_lamp("SuzukiCarry_Realistic_Red_TailLamp", (0.72, 0.012, 0.025), (0.42, 0.003, 0.008), 0.16, 0.06, 0.14)

changes = []
for obj in carry2_meshes:
    for i, slot in enumerate(obj.material_slots):
        mat = slot.material
        if not mat:
            continue
        if obj.name == "Headlights" and mat.name == "Lights":
            obj.material_slots[i].material = white
            changes.append("Headlights/Lights -> realistic white")
        elif obj.name == "Signal" and mat.name == "Signal":
            obj.material_slots[i].material = amber
            changes.append("Signal/Signal -> realistic amber")
        elif obj.name == "Stops" and mat.name == "Stop":
            obj.material_slots[i].material = red
            changes.append("Stops/Stop -> realistic red")

for expected in ("realistic white", "realistic amber", "realistic red"):
    if not any(expected in change for change in changes):
        raise SystemExit("Expected Carry2 lamp region was not found: " + expected)
if not any(slot.material and slot.material.name.split(".")[0] in ("S_Boya", "S Boya") for obj in carry2_meshes for slot in obj.material_slots):
    raise SystemExit("Carry2 original body-paint material S_Boya was not found")

# Keep the USD model's authored object transforms and geometry; do not rescale it.
bpy.ops.object.select_all(action="DESELECT")
for obj in carry2_meshes:
    obj.select_set(True)
bpy.context.view_layer.objects.active = carry2_meshes[0]
out.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(
    filepath=str(out), export_format="GLB", use_selection=True,
    export_apply=True, export_yup=True, export_materials="EXPORT",
    export_texcoords=True, export_normals=True, export_tangents=True,
    export_animations=False, export_skins=True, export_cameras=False,
    export_lights=False
)
if not out.is_file() or out.stat().st_size < 100_000:
    raise SystemExit("Carry2 GLB export missing or unexpectedly small")
Path("/tmp/suzuki/integration_manifest.json").write_text(json.dumps({
    "asset": str(out), "size_bytes": out.stat().st_size,
    "source_geometry": "Suzuki Carry2.usd", "mesh_objects": len(carry2_meshes),
    "lamp_material_changes": changes,
    "body_paint": "Original S Boya material restored from FBX reference; white default retained.",
    "source_modified": False
}, indent=2))
print("Exported Carry2", out, out.stat().st_size, "meshes", len(carry2_meshes), changes)
