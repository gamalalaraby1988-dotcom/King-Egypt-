# KING OF EGYPT CITY — Road Network Unification Audit

Status: diagnostic baseline only. This document records the current geometry and the approved constraints. It does not change production road meshes, building positions, or collisions.

## Non-negotiable approved constraints

- Preserve the three circular roads (radii 175 m, 215 m, 255 m; width 9 m) and their six radial links.
- Preserve the elevated southern Royal Panorama route and its plaza.
- Preserve approved building positions, footprints, and entrances.
- Vehicle-capable ordinary access corridors should target 8 m width. Building dual-gate asphalt strips are currently 4.2 m and need a deliberate widening/transition design.
- Parking courts must remain open-air: no canopies, roofs, or shade structures.
- Every new road, driveway, and parking aisle must connect to the same road graph; no isolated mesh strips or accidental same-level overlaps.
- Do not treat an elevated crossing as a ground-level connection.

## Current production geometry

### Circular network
- `scripts/circular_city_transport_network.gd` creates 3 × 32 circular box segments, 6 radial shortcut boxes, zebra markings, and 36 elevated-route segments.
- Circular and radial meshes each carry their own StaticBody3D collision. At the six spoke/ring crossings, the geometry is intentionally intersecting but is represented by overlapping road/collision boxes rather than a single explicit junction surface.
- The elevated southern route joins the outer ring at its west and east endpoints. Its midspan rises to 8 m; it must remain a separate grade from ground roads.

### Perimeter loop
- `scripts/main.gd::_create_city()` creates north, west, east, and south perimeter straights plus four chamfered corners.
- The west/east perimeter straights at x = ±205 cross the middle and outer circular-road bands in plan view. These are four crossings per side (eight total) that need explicit junction treatment, not merely coincident road meshes.
- The north perimeter straight at z = -315 overlaps the northern edge band of the outer ring (r = 255, centre z = -55) in plan view. This needs a designed junction/merge boundary.
- Beach access and Kings Summit connectors are separate legacy links and must be mapped into the same graph before more connectors are added.

### Approved-layout access corridors
- `scripts/approved_city_layout.gd::_build_access_roads_and_parking()` includes several 8 m access spurs and entrance walks.
- The 18 entries in `entrance_walks` are 8 m wide, but several are short door approaches rather than complete links to a public vehicle road.
- The 26-building dual-gate routine creates 51 asphalt access strips at 4.2 m width. The adventure-centre rear entrance reuses the fuel forecourt instead of creating a separate strip.
- Pedestrian pocket links are 2.4 m wide and must remain pedestrian-only; do not widen them automatically.
- Two small service parking courts already exist. They are open-air, but their access and turning geometry has not yet been proven against the unified road network.
- The fuel station has a forecourt and an 8 m access spur. Its entrance/exit circulation must be represented as a connected node/edge rather than assumed from visual contact.

## Required network model before geometry changes

1. Define stable junction IDs for the perimeter loop, each circular-road/spoke crossing, beach access, summit access, fuel forecourt, and each vehicle-capable district access.
2. Represent every road as a graph edge with endpoint junction IDs, width, surface level, and role (public road, driveway, parking aisle, pedestrian-only).
3. Split edges at true at-grade intersections. Use one junction surface/collision body per junction, and trim adjoining road meshes/collisions to avoid duplicate overlapping collision volumes.
4. Keep the elevated Royal Panorama route on a separate level; only its two outer-ring endpoints are ground-level graph connections.
5. Validate graph connectivity from the perimeter/circular network to every vehicle-accessible building entrance, fuel station, beach access, and parking court.
6. Run oriented-rectangle/polygon checks for road-vs-building and road-vs-road geometry. Permit overlap only inside explicitly declared junction polygons. Check grade separation independently.
7. Only after the graph and geometry tests pass, widen the 4.2 m dual-gate approaches where the footprint allows, and add open-air parking courts with clear entry, exit, aisle, and turning space.

## Known test coverage gap

`tests/city_geometry_clearance_test.gd` currently checks building footprints against other buildings, the 51 dual-gate strips, and the 102 circular/radial road segments. It does not yet validate the complete perimeter loop, all local access corridors, parking circulation, road-to-road junctions, or graph connectivity. Passing that test alone is therefore not sufficient to declare the road network unified.

## Change policy

This audit is not approval to move buildings, alter the three ring alignments, remove the elevated Royal Panorama route, or create new unapproved destinations. Implement the graph and junction work incrementally on `feature/expanded-city-master-plan`; do not merge to the default branch without explicit approval.
