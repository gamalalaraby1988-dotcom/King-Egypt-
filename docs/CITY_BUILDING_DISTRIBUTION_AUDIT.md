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


## 8. Source-verified landmark and compound coordinates

Additional constraints read from the production layout source:

| Existing feature | Source position / footprint | Approx. radius from ring centre | Effect on candidate planning |
|---|---|---:|---|
| Giza pyramid 1 | (-48, -252), base radius 18 m | 202.8 m to centre | Northern landmark zone; preserve its visual and ground footprint |
| Giza pyramid 2 | (0, -270), base radius 16 m | 215.0 m to centre | At the inner edge of the outer-band study; do not place a building in its landmark envelope |
| Giza pyramid 3 | (48, -252), base radius 14 m | 202.8 m to centre | Northern landmark zone |
| Sphinx landmark | (70, -246), 12×4×5 m visual box | 203.4 m to centre | Preserve landmark footprint and sightline |
| Logistics compound | yard centre (185, -170), paved yard 42×32 m; includes office, hangar, fence, gate and apron | 217.8 m to centre | Existing compound occupies the north-east inner edge of the 215–255 m band; do not duplicate into this footprint |
| Open sea | 440×280 m surface centred at (0, -660) | Centre 605 m from ring centre | Northern waterfront is outside the ring study; preserve shoreline and promenade |
| Royal ship | centred at (-45, -657) | 603.7 m to centre | Separate waterfront region; not an outer-ring infill plot |
| Beach handball | 42×36 m apron centred at (180, -430) | 407.3 m to centre | Eastern waterfront activity zone, outside ring infill band |

The production ring generator builds six radial shortcuts at 60-degree intervals, so all six radial corridors must remain unobstructed. The circular roads themselves occupy approximately 5 m on either side of radii 175, 215, and 255 m. The candidate scan must reserve these full widths, not just their centre lines.

**Important measurement limitation:** the table reports source coordinates and centre-to-centre distances. It is not a polygon/SAT clearance certificate. For the logistics compound in particular, the full 42×32 m yard and its associated hangar/fence/apron must be evaluated as separate world-space geometry against ring segments and radial corridors before any nearby site is approved.


## 9. Usable width between the circular roads — critical sizing gate

The circular roads are 10 m wide and their centreline radii are 175 m, 215 m, and 255 m. Their paved edges therefore sit at:

- Ring 1: radius 170–180 m.
- Ring 2: radius 210–220 m.
- Ring 3: radius 250–260 m.

This leaves only **30 m of radial clear band** between each adjacent pair of paved rings:
- between Ring 1 and Ring 2: radii 180–210 m;
- between Ring 2 and Ring 3: radii 220–250 m.

The six radial connectors are 9 m wide and cross both bands, splitting each band into six separate sectors. Consequently:
- a large building with a 20–30 m radial footprint cannot be assumed to fit with safe clearance and an independent entrance apron;
- placing a building at the nominal sector midpoint does not prove clearance from the radial connector or the neighbouring ring;
- the north-east logistics compound already occupies part of the outer band;
- the pyramid/Sphinx landmarks occupy part of the northern band.

**Planning conclusion:** do not treat the entire area between two ring roads as a large-building plot. The inner and middle bands are narrow transport corridors with only small residual pockets. Prioritize small low-footprint facilities or landscaping there only after exact scene checks. Search for large facilities in genuinely wider open plots outside the rings or in separately approved inner-city redevelopment areas, without moving existing buildings or changing the road network.

## 10. Candidate sizing rules for the next geometry pass

For each candidate, record:
1. measured free polygon after subtracting both ring-road swept widths, all six radial connector swept widths, existing buildings/landmarks, access roads and terrain features;
2. the actual reusable building template footprint and collision shell;
3. a separate approach/exit apron and turning envelope;
4. whether two opposing asphalt entrances are physically possible without crossing another road;
5. SAT/mesh clearance result and a production-scene screenshot.

A candidate is rejected if its remaining polygon is narrower than the building footprint plus the required clearance, or if its access route cannot join the road network at a named junction. Do not shrink an approved building template or narrow an approved road to force a fit.


## 11. First-pass outer-band plot candidates (not approved for production)

For reproducible screening, the six sector midlines are sampled at radius 235 m from the ring centre (0, -55). These are **test centres only**, not construction approvals:

| Sector angle | Candidate centre (X, Z) | Initial disposition |
|---:|---:|---|
| 30° | (203.5, 62.5) | Candidate for exact scene test |
| 90° | (0, 180) | Candidate for exact scene test |
| 150° | (-203.5, 62.5) | Candidate for exact scene test |
| 210° | (-203.5, -172.5) | Candidate for exact scene test |
| 270° | (0, -290) | Landmark-sensitive; test against pyramid/Sphinx geometry |
| 330° | (203.5, -172.5) | Exclude from first pass: logistics compound and its access apron occupy this sector |

A useful first reusable template to test is a 16 m tangential × 18 m radial building, oriented so its front and rear gates face the two neighbouring circular roads. At radius 235 m this leaves nominal 9 m from each building face to the nearest paved ring edge; a 6 m access strip from each gate would nominally reach the ring edge. This arithmetic is only a layout hypothesis: it does not prove a connected junction, safe turning apron, collision clearance, or a clear plot.

The four candidate centres at 30°, 90°, 150°, and 210° must each be checked against the complete production scene, including all 26 buildings, the full local-access inventory, the 97 remaining ring/radial segments, the five existing shared road-junction surfaces, logistics and landmark meshes/collisions, and any other tagged world geometry. The 270° north sector requires explicit landmark clearance before it can be considered. No building has been placed and no production geometry has been changed by this audit.


## 12. Correction: reject the first six nominal sector midpoints

A coordinate cross-check against the production perimeter-road layout found that the first-pass 30°/90°/150°/210°/270°/330° samples were not all usable plot centres:
- 30°, 150°, 210°, and 330° lie almost directly on the east/west perimeter roads at X = ±205 m.
- 270° is close to the northern perimeter road and the pyramid/Sphinx landmark area.
- 90° remains a possible sample but is not sufficient by itself for a distributed building plan.

The nominal radial clearance at radius 235 m is **6 m**, not 9 m: the outer edge of the inner ring is radius 220 m and the inner edge of the outer ring is radius 250 m; a building with 18 m radial depth centred at 235 m spans radii 226–244 m. Its two gate thresholds therefore have only 6 m to the adjacent asphalt edges. An 8 m-wide approach can bridge that gap only as a directly aligned gate connection; there is no spare width for a turning apron within that 6 m gap.

## 13. Revised outer-band samples for the next exact-scene test

To avoid sampling directly on the six radial connector centre-lines or the X = ±205 m perimeter roads, use four revised *test centres* at radius 235 m and angles 45°, 135°, 225°, and 315°:

| Sector | Candidate centre (X, Z) | Disposition |
|---|---:|---|
| NE | (166.2, 111.2) | Candidate for exact-scene screening |
| NW | (-166.2, 111.2) | Candidate for exact-scene screening |
| SW | (-166.2, -221.2) | Candidate for exact-scene screening |
| SE | (166.2, -221.2) | Candidate for exact-scene screening |

These centres are intended to keep the 16 m tangential × 18 m radial template away from the perimeter-road centre-lines, while preserving radial front/rear gates. They remain **unapproved hypotheses**. The 6 m gate-to-ring-edge connection, all approach widths, perimeter road swept widths, exact building collision shells, landmarks, existing local roads, and the actual junction polygon must be evaluated in the production scene before any candidate is accepted. No production building or road geometry has been changed.
