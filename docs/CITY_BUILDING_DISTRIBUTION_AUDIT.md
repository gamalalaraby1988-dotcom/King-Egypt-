# KING OF EGYPT CITY — Building Distribution Audit

Status: **planning/audit only**. This document does not change production geometry, building positions, road meshes, collisions, or gameplay.

Reference frame:
- Circular-road centre: (0, -55) in X/Z metres.
- Ring radii: 175 m, 215 m, 255 m.
- Six radial road axes are preserved.
- Existing building coordinates below are read directly from `scripts/approved_city_layout.gd::_build_districts()`.

## 1. Existing approved building distribution

There are 26 entries in the current district list. Their radial distance is measured from (0, -55), not from the world origin.

| Building | X | Z | Radius from centre |
|---|---:|---:|---:|
| Royal Palace | 0 | -117 | 62.0 m |
| Royal Bank | 84 | -90 | 91.0 m |
| Supermarket | -55 | -35 | 58.5 m |
| Market | 0 | 5 | 60.0 m |
| Employment Centre | 55 | -35 | 58.5 m |
| Main Restaurant | 112 | -5 | 122.7 m |
| Royal Cafe | -112 | 5 | 127.1 m |
| Commercial Services | 112 | 35 | 143.7 m |
| Apartment Palace 1 | -112 | 55 | 157.0 m |
| Apartment Palace 2 | -85 | 35 | 123.8 m |
| Apartment Palace 3 | 0 | 88 | 143.0 m |
| Apartment Palace 4 | 85 | 35 | 123.8 m |
| Cinema | 112 | -145 | 143.7 m |
| Royal Theater | -112 | -145 | 143.7 m |
| Stadium | -55 | -125 | 89.0 m |
| Sports Club | 55 | -125 | 89.0 m |
| Water City | -105 | -85 | 109.2 m |
| Daily Arcade | 105 | -85 | 109.2 m |
| Police Station | -150 | -7.5 | 157.3 m |
| Courthouse | 150 | -7.5 | 157.3 m |
| Fire & Rescue | -132 | 10 | 147.1 m |
| Train Station | 132 | 10 | 147.1 m |
| Royal Yacht Club | 150 | 75 | 198.5 m |
| Adventure Centre | -150 | 75 | 198.5 m |
| Desert Lodge | -125 | 95 | 195.3 m |
| Mountain Temple | 125 | 95 | 195.3 m |

## 2. What the distribution tells us

- The central area inside the first ring is already relatively dense. Do not add large buildings there without a separate footprint and circulation review.
- The band between the first and second rings (175–215 m) currently contains four approved district buildings, concentrated in the southern-western and southern-eastern sectors.
- The band between the second and third rings (215–255 m) is the strongest candidate for further large facilities, but it also contains radial roads, the logistics compound/access, and other existing world features that must be checked before assigning footprints.
- The city should be balanced around all sides; additions must not all accumulate in one quadrant.
- The existing 26 buildings, the sea, beach, desert district, pyramids, ship, and elevated royal route remain fixed.

## 3. Proposed distribution strategy — not yet placed

Use the available annular spaces as follows:

1. **Large facilities:** reserve the broadest verified open plots in the outer band for hangars, large activity buildings, or duplicated approved facilities. A large plot should be used only where a full vehicle approach and turning space can be provided.
2. **Medium facilities:** use remaining plots in the 175–215 m band for medium buildings, subject to exact clearance checks.
3. **Small facilities:** place small service buildings or a repeated fuel station only in compact residual plots that do not interrupt ring roads, radial links, or pedestrian routes.
4. **Landscape gaps:** keep some plots as gardens, trees, fountains, and open plazas; do not fill every remaining metre with buildings.
5. **Two-sided access:** where a large building is approved for two opposing entrances, both entrances must meet separate, verified asphalt approaches connected to the unified road graph. Do not assume that a visible road intersection is a valid connection.
6. **Reuse:** duplicate only approved building/station templates. Do not alter the original building or fuel station when making a copy.

## 4. Mandatory checks before any new building is added

- Inspect the actual 3D scene and compute each candidate footprint in world coordinates.
- Check full building footprint and collision shell against all three ring roads, radial links, perimeter roads, access roads, utilities, terrain, and neighbouring buildings.
- Reserve the full access corridor, entrance apron, exit, and turning envelope before approving a plot.
- Connect both entrances, where applicable, to named junction nodes in `data/city_road_network_graph.json`.
- Run geometry/SAT checks and the relevant Godot headless tests.
- Capture aerial and ground-level production-scene previews for user review.
- Add new production geometry only after the candidate plots pass those checks.

## 5. Explicit non-changes

This audit does **not**:
- move or resize any of the existing 26 buildings;
- remove or relocate the fuel station, logistics compound, beach, desert, pyramids, ship, or royal route;
- create new production buildings or roads;
- change the approved ring-road layout or widths;
- claim that all open plots have already been measured and cleared.

Next implementation phase: derive exact candidate plots from the production scene, produce a collision-reviewed placement map, then add approved copies in a separate commit with previews and tests.
