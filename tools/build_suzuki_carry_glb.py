import bpy, json
from pathlib import Path

root = Path("/tmp/suzuki")
usd_source = root / "nested" / "Suzuki+Carry2_usd" / "Suzuki Carry2.usd"
fbx_source = root / "nested" / "Files" / "Suzuki Carry.FBX"
out = Path("assets/models/suzuki-carry.glb")

if not usd_source.is_file():
    raise SystemExit(f"Missing approved Carry2 USD geometry source: {usd_source}")
if not fbx_source.is_file():
    raise SystemExit(f"Missing original FBX material reference: {fbx_source}")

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

# Approved design: Carry2 USD supplies the geometry. The original FBX is used
# only as a material library so approved paint, glass, rubber and trim remain.
result = bpy.ops.wm.usd_import(filepath=str(usd_source))
if "FINISHED" not in result:
    raise SystemExit(f"Carry2 USD import failed: {result}")
carry2_meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
if len(carry2_meshes) < 20:
    raise SystemExit(f"Approved Carry2 geometry incomplete: only {len(carry2_meshes)} meshes")

bpy.ops.import_scene.fbx(filepath=str(fbx_source))
fbx_meshes = [o for o in bpy.context.scene.objects if o.type == "MESH" and o not in carry2_meshes]
material_library = {}
for obj in fbx_meshes:
    for slot in obj.material_slots:
        if slot.material:
            material_library.setdefault(slot.material.name, slot.material)

aliases = {"S_Boya": "S Boya", "Rims_Gray": "Rims Gray"}
for obj in fbx_meshes:
    bpy.data.objects.remove(obj, do_unlink=True)

restored_materials = []
for obj in carry2_meshes:
    for slot in obj.material_slots:
        raw_name = slot.material.name if slot.material else None
        base_name = raw_name.rsplit(".", 1)[0] if raw_name and raw_name.rsplit(".", 1)[-1].isdigit() else raw_name
        source_name = aliases.get(base_name, base_name) if base_name else None
        source_material = material_library.get(source_name) if source_name else None
        if source_material:
            restored = source_material.copy()
            restored.name = slot.material.name
            slot.material = restored
            restored_materials.append(restored.name)

def make_lamp(name, color, emission, strength, metallic=0.05, roughness=0.15):
    material = bpy.data.materials.new(name)
    material.diffuse_color = (*color, 1.0)
    material.use_nodes = True
    bs = material.node_tree.nodes.get("Principled BSDF")
    bs.inputs["Base Color"].default_value = (*color, 1.0)
    bs.inputs["Metallic"].default_value = metallic
    bs.inputs["Roughness"].default_value = roughness
    if "Coat Weight" in bs.inputs:
        bs.inputs["Coat Weight"].default_value = 0.72
    if "Coat Roughness" in bs.inputs:
        bs.inputs["Coat Roughness"].default_value = 0.08
    if "IOR" in bs.inputs:
        bs.inputs["IOR"].default_value = 1.48
    emission_key = "Emission Color" if "Emission Color" in bs.inputs else "Emission"
    if emission_key in bs.inputs:
        bs.inputs[emission_key].default_value = (*emission, 1.0)
    if "Emission Strength" in bs.inputs:
        bs.inputs["Emission Strength"].default_value = strength
    return material

white = make_lamp("SuzukiCarry_Realistic_White_Headlamp", (0.88, 0.93, 1.0), (0.72, 0.82, 1.0), 0.18, 0.08, 0.12)
amber = make_lamp("SuzukiCarry_Realistic_Amber_Signal", (1.0, 0.34, 0.035), (1.0, 0.19, 0.012), 0.12, 0.04, 0.16)
red = make_lamp("SuzukiCarry_Realistic_Red_TailLamp", (0.72, 0.012, 0.025), (0.42, 0.003, 0.008), 0.16, 0.06, 0.14)

changes = []
for obj in carry2_meshes:
    for index, slot in enumerate(obj.material_slots):
        material = slot.material
        if not material:
            continue
        if obj.name == "Headlights" and material.name == "Lights":
            obj.material_slots[index].material = white
            changes.append("Headlights/Lights -> realistic white")
        elif obj.name == "Signal" and material.name == "Signal":
            obj.material_slots[index].material = amber
            changes.append("Signal/Signal -> realistic amber")
        elif obj.name == "Stops" and material.name == "Stop":
            obj.material_slots[index].material = red
            changes.append("Stops/Stop -> realistic red")

for expected in ("realistic white", "realistic amber", "realistic red"):
    if not any(expected in change for change in changes):
        raise SystemExit("Expected approved Carry2 lamp region was not found: " + expected)

if not any(slot.material and slot.material.name.split(".")[0] in ("S_Boya", "S Boya")
           for obj in carry2_meshes for slot in obj.material_slots):
    raise SystemExit("Original Carry2 body-paint material was not found")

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
    raise SystemExit("Approved Carry2 GLB export missing or unexpectedly small")

Path("/tmp/suzuki/integration_manifest.json").write_text(json.dumps({
    "asset": str(out),
    "size_bytes": out.stat().st_size,
    "geometry_source": "Suzuki Carry2.usd (approved original geometry)",
    "material_reference": "Suzuki Carry.FBX (original approved material library)",
    "mesh_objects": len(carry2_meshes),
    "restored_original_materials": sorted(set(restored_materials)),
    "lamp_material_changes": changes,
    "body_paint": "Original FBX paint materials restored onto approved Carry2 USD geometry.",
    "source_modified": False
}, indent=2))
print("Exported approved Carry2 geometry", out, out.stat().st_size, "meshes", len(carry2_meshes), changes)
