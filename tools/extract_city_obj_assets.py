#!/usr/bin/env python3
"""Extract named/disconnected OBJ parts into individual GLB files."""
from pathlib import Path
import re
import zipfile
import trimesh

SOURCE = Path("assets/models/CITY+BUILDINGS.obj")
OUT = Path("obj-extraction")
for folder in ("buildings", "trees", "other"):
    (OUT / folder).mkdir(parents=True, exist_ok=True)

def clean(value):
    value = re.sub(r"[^A-Za-z0-9._-]+", "_", str(value)).strip("._-")
    return value[:80] or "part"

def category(name):
    s = name.lower()
    if re.search(r"tree|palm|plant|bush|vegetation|oak|pine|palm", s):
        return "trees"
    if re.search(r"build|house|bank|police|station|tower|palace|hotel|shop|mall|museum|school|hospital|mosque|church|villa|skyscraper|building", s):
        return "buildings"
    return "other"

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
    # Split disconnected islands so separately modeled objects can be exported independently.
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

(OUT / "MANIFEST.txt").write_text(
    "Source: assets/models/CITY+BUILDINGS.obj\n"
    f"Exported GLB parts: {written}\n"
    "Classification uses OBJ object/group names; unrecognized parts are in other/.\n\n"
    + "\n".join(manifest) + "\n",
    encoding="utf-8"
)
if written == 0:
    raise SystemExit("No mesh geometry was exported from the OBJ.")

archive = Path("CITY_BUILDINGS_TREES_EXTRACTED.zip")
with zipfile.ZipFile(archive, "w", compression=zipfile.ZIP_DEFLATED) as zf:
    for path in OUT.rglob("*"):
        if path.is_file():
            zf.write(path, path.relative_to(OUT.parent))
print(f"Exported {written} GLB parts; archive: {archive}")
