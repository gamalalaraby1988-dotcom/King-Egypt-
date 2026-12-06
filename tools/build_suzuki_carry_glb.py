import bpy, json
from pathlib import Path

root = Path("/tmp/suzuki")
source = root / "nested" / "Files" / "Suzuki Carry.FBX"
out = Path("assets/models/suzuki-carry.glb")
if not source.is_file():
    raise SystemExit(f"Missing source FBX: {source}")

bpy.ops.wm.read_factory_settings(use_empty=True)

# Blender 5 ships these import/export operators as extensions; register them explicitly.
for module in ("io_scene_fbx", "io_scene_gltf2"):
    try:
        bpy.ops.preferences.addon_enable(module=module)
    except Exception as exc:
        print(f"Addon enable notice for {module}: {exc}")

if not hasattr(bpy.ops.import_scene, "fbx"):
    raise SystemExit("Blender FBX importer is unavailable")
if not hasattr(bpy.ops.export_scene, "gltf"):
    raise SystemExit("Blender glTF exporter is unavailable")

bpy.ops.import_scene.fbx(filepath=str(source))
meshes = [o for o in bpy.context.scene.objects if o.type == "MESH"]
if not meshes:
    raise SystemExit("Suzuki FBX imported without mesh objects")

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
    if "IOR" in bs.inputs:
        bs.inputs["IOR"].default_value = 1.48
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
for obj in meshes:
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

for item in ("realistic white", "realistic amber", "realistic red"):
    if not any(item in change for change in changes):
        raise SystemExit("Expected lamp region was not found: " + item)

if not any(slot.material and slot.material.name == "S Boya" for obj in meshes for slot in obj.material_slots):
    raise SystemExit("Original S Boya body-paint material was not found")

bpy.ops.object.select_all(action="DESELECT")
for obj in meshes:
    obj.select_set(True)
bpy.context.view_layer.objects.active = meshes[0]
out.parent.mkdir(parents=True, exist_ok=True)
bpy.ops.export_scene.gltf(
    filepath=str(out), export_format="GLB", use_selection=True,
    export_apply=True, export_yup=True, export_materials="EXPORT",
    export_texcoords=True, export_normals=True, export_tangents=True,
    export_animations=False, export_skins=True, export_cameras=False,
    export_lights=False
)
if not out.is_file() or out.stat().st_size < 100_000:
    raise SystemExit("GLB export missing or unexpectedly small")
Path("/tmp/suzuki/integration_manifest.json").write_text(json.dumps({
    "asset": str(out), "size_bytes": out.stat().st_size,
    "mesh_objects": len(meshes), "lamp_material_changes": changes,
    "geometry_source": "Original Suzuki Carry.FBX",\n    "body_paint": "Original S Boya preserved as white default; burgundy remains an in-game color option on the same model.",
    "source_modified": False
}, indent=2))
print("Exported", out, out.stat().st_size, changes)
