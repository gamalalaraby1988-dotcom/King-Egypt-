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


## 6. First-pass outer-band site scan (coordinate screening only)

The six sectors below are defined between the six radial road axes. Angles are measured clockwise from north around the ring centre (0, -55). The nominal centreline of the outer band is radius 235 m. These are **screening cells, not approved building coordinates**.

| Sector | Nominal centre at r=235 | Known constraint from source | Current disposition |
|---|---|---|---|
| North | (0, -290) | Three Giza pyramid landmarks are around z=-252 to -270; northern perimeter/sea transition must be checked | Hold — landmark/terrain scan |
| North-east | (203.5, -172.5) | Logistics compound centred at (185, -170), with 42×32 m yard, hangar, apron and access | Exclude nominal centre — compound clearance |
| South-east | (203.5, 62.5) | Beach-handball promenade/apron, mountain temple approach, and eastern service/shoreline systems require full scan | Hold — access/shoreline scan |
| South | (0, 180) | Adventure/yacht/desert/mountain district approaches and the elevated royal panorama route require full scan | Hold — route/access scan |
| South-west | (-203.5, 62.5) | Fuel station at (-148,57), adventure/desert buildings and west access chains are nearby | Hold — fuel/building/access scan |
| North-west | (-203.5, -172.5) | Northern district approaches and west-side service access require full scan | Hold — road/building scan |

Nominal centres use:
- x = r × sin(angle)
- z = -55 − r × cos(angle)

The candidate centres intentionally remain unapproved. A 10 m ring-road width at radii 215 m and 255 m leaves a nominal radial interior strip from about 220 m to 250 m; however, the radial connectors, building footprints, approach aprons, terrain, and other scene geometry reduce the usable area. A centre point alone is not sufficient evidence that a building fits.

## 7. Findings and next gate

- No new building placement is approved by this scan.
- The north-east nominal cell is already obstructed by the known logistics compound and is not a valid duplicate-building location.
- The other five cells remain conditional until the full production-scene mesh/collision inventory is checked, including all access-road swept widths and the elevated route's actual height/clearance.
- Before assigning any cell, use the intended building's true footprint plus an access/turning envelope; do not use the nominal centre as a placement instruction.
- If a cell fails, keep it as a garden/open plaza or move to another verified cell rather than forcing a fit.
