# WP3 Graphics Refresh — Environment and Railway Detail

This pass updates the presentation layer only. It does not intentionally change simulation rules, train speeds, station timing, service stopping patterns, hazard schedules, hitboxes, collision math, controls, scoring, or RNG.

## Updated files

- `scripts/view/mumbai_environment.gd`
  - Longer 240 m district scenery cycle.
  - More widely separated building masses and varied setbacks/heights to avoid a continuous wall silhouette.
  - Layered façades: dark/lit windows, frames, sills, floor bands, balconies, shopfronts, air-conditioning units and rooftop water tanks/antennas.
  - District silhouettes and landmarks for the existing eight Churchgate–Dadar corridors.
  - Coastal water, promenade, maidan and racecourse surfaces raised above the base ground plane so they are not occluded.
  - Trees and palms batched through `MultiMesh` to control repeated-object draw calls.
- `scripts/view/track_detail_builder.gd`
  - Ballast stone scatter and rail fastening clips, instanced.
  - More complete catenary supports, braces, insulators and droppers.
- `scripts/view/world_view.gd`
  - Softer blue coastal sky, warm directional sunlight, improved ambient colour and fog/tonemapping.
- `scenes/run.tscn`
  - Matching fallback environment and darker, less chalk-white track materials.

## Deliberately unchanged

- `scripts/sim/`
- `scripts/data/`
- `data/`
- `tests/`

All eight existing station-to-station environment profiles remain in the same order and retain their existing names/styles. The camera and side-of-train gameplay framing are unchanged.

## Validation status

- Compared against the supplied speed-progression project: only the four files above were changed.
- Confirmed no missing `res://` resource paths in the project/scene resources.
- Confirmed all simulation, tuning, data and test files are byte-for-byte unchanged.
- Godot 4.8 is not installed in this build workspace; editor parsing, runtime rendering and device profiling still require validation in Godot.
