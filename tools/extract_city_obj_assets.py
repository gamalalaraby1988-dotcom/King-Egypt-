#!/usr/bin/env python3
"""Extract city OBJ parts and convert the Jeep Compass OBJ archive into GLB."""
from pathlib import Path
import re
import subprocess
import zipfile
import trimesh

SOURCE = Path("assets/models/CITY+BUILDINGS.obj")
JEEP_ARCHIVE = Path("assets/JEEP+COMPASS+2021+(obj).rar")
OUT = Path("obj-extraction")
for folder in ("buildings", "trees", "other", "vehicles"):
    (OUT / folder).mkdir(parents=True, exist_ok=True)

def clean(value):
    value = re.sub(r"[^A-Za-z0-9._-]+", "_", str(value)).strip("._-")
    return value[:80] or "part"

def category(name):
    s = name.lower()
    if re.search(r"tree|palm|plant|bush|vegetation|oak|pine", s):
        return "trees"
    if re.search(r"build|house|bank|police|station|tower|palace|hotel|shop|mall|museum|school|hospital|mosque|church|villa|skyscraper|building", s):
        return "buildings"
    return "other"

def export_city_obj():
    if not SOURCE.is_file():
        raise SystemExit(f"Missing source OBJ: {SOURCE}")
    scene = trimesh.load(str(SOURCE), force="scene", process=False)
    if not isinstance(scene, trimesh.Scene):
        scene = trimesh.Scene(scene)
    manifest = []
    written = 0
    for index, (name, geom) in enumerate(scene.geometry.items(), start=1):
        if not isinstance(geom, trimesh.Trimesh) or len(geom.faces) == 0:
            continue
        try:
            pieces = geom.split(only_watertight=False)
        except Exception:
            pieces = [geom]
        if not pieces:
            pieces = [geom]
        for part_index, part in enumerate(pieces, start=1):
            if len(part.faces) == 0:
                continue
            label = clean(name) + (f"_{part_index:03d}" if len(pieces) > 1 else "")
            folder = category(name)
            path = OUT / folder / f"{index:03d}_{label}.glb"
            part.export(path, file_type="glb")
            manifest.append(f"{folder}/{path.name}\tname={name}\tvertices={len(part.vertices)}\tfaces={len(part.faces)}")
            written += 1
    if written == 0:
        raise SystemExit("No mesh geometry was exported from the city OBJ.")
    return written, manifest

def export_jeep():
    if not JEEP_ARCHIVE.is_file():
        raise SystemExit(f"Missing Jeep archive: {JEEP_ARCHIVE}")
    extracted = Path("jeep-source")
    extracted.mkdir(exist_ok=True)
    subprocess.run(["7z", "x", "-y", f"-o{extracted}", str(JEEP_ARCHIVE)], check=True)
    obj_files = sorted(p for p in extracted.rglob("*.obj") if p.is_file())
    if not obj_files:
        raise SystemExit("The Jeep RAR archive contains no OBJ file.")
    manifest = []
    exported = 0
    for index, obj_path in enumerate(obj_files, start=1):
        # Load from the extracted location so adjacent MTL and texture files are resolved.
        scene = trimesh.load(str(obj_path), force="scene", process=False)
        if not isinstance(scene, trimesh.Scene):
            scene = trimesh.Scene(scene)
        mesh_count = sum(1 for g in scene.geometry.values() if isinstance(g, trimesh.Trimesh) and len(g.faces))
        if mesh_count == 0:
            continue
        target = OUT / "vehicles" / f"JEEP_COMPASS_2021_{index:02d}.glb"
        scene.export(str(target), file_type="glb")

        # Create a separate Godot-ready copy in meters; preserve the source-scale GLB above.
        godot_scene = trimesh.load(str(obj_path), force="scene", process=False)
        if not isinstance(godot_scene, trimesh.Scene):
            godot_scene = trimesh.Scene(godot_scene)
        source_bounds = godot_scene.bounds
        source_extent = source_bounds[1] - source_bounds[0]
        scale_factor = 0.001 if float(source_extent.max()) > 100.0 else 1.0
        if scale_factor != 1.0:
            godot_scene.apply_scale(scale_factor)
        godot_target = OUT / "vehicles" / f"JEEP_COMPASS_2021_GODOT_{index:02d}.glb"
        godot_scene.export(str(godot_target), file_type="glb")
        godot_bounds = godot_scene.bounds
        godot_extent = godot_bounds[1] - godot_bounds[0]
        manifest.append(
            f"vehicles/{target.name}\tsource={obj_path.relative_to(extracted)}\tmeshes={mesh_count}\tsource_scale=preserved"
        )
        manifest.append(
            f"vehicles/{godot_target.name}\tGodot-ready copy\tscale_factor={scale_factor}\t"
            f"dimensions_m={godot_extent[0]:.3f}x{godot_extent[1]:.3f}x{godot_extent[2]:.3f}"
        )
        exported += 1
    if exported == 0:
        raise SystemExit("No usable mesh geometry was exported from the Jeep OBJ archive.")
    return exported, manifest

city_count, city_manifest = export_city_obj()
jeep_count, jeep_manifest = export_jeep()
(OUT / "MANIFEST.txt").write_text(
    "Combined city and vehicle extraction\n"
    f"City GLB parts: {city_count}\n"
    f"Jeep Compass GLB files: {jeep_count}\n"
    "City classification uses OBJ object/group names; unrecognized parts are in other/.\n"
    "Jeep GLB exports are in vehicles/.\n\n"
    + "\n".join(city_manifest + jeep_manifest) + "\n",
    encoding="utf-8"
)
archive = Path("CITY_BUILDINGS_TREES_EXTRACTED.zip")
with zipfile.ZipFile(archive, "w", compression=zipfile.ZIP_DEFLATED) as zf:
    for path in OUT.rglob("*"):
        if path.is_file():
            zf.write(path, path.relative_to(OUT.parent))
print(f"Exported {city_count} city GLB parts and {jeep_count} Jeep GLB file(s); archive: {archive}")
