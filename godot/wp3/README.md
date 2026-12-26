# M-Indicator: Mortal Edition — WP3 visual upgrade

Godot target: **4.8 stable**. Renderer: Compatibility. Display: landscape.

This package extends the supplied WP3 visual-pass2 project with a view-only visual and presentation pass. It adds a title/instructions screen, in-run HUD, pause/result overlays, a more detailed Mumbai suburban coach, coach-window passenger silhouettes, station/platform crowd and props, track sleepers and electrification, station boards, trackside signals, a low-poly city backdrop, and scrolling exterior scenery.

## Important camera/gameplay decision

The approved visual reference is an interior-aisle composition. The existing M-Indicator game specification and simulation, however, are built around an **exterior side-of-train camera**: the player hangs on the footboard and must read hazards outside the coach. This upgrade therefore carries across the reference's low-poly visual language, warm/cool palette, detail density, crowd presence, and Mumbai railway identity, while retaining the existing exterior gameplay camera. Moving the camera inside the coach would hide or invalidate the existing player/hazard presentation and would require a separate gameplay redesign.

## What's changed

- `project.godot` now opens `scenes/menu.tscn`, with a title screen, explicit start action, route description, objective, controls, and a safety note.
- `scripts/ui/run_hud.gd` adds station/run information, control hints, pause, restart, and result overlays.
- `scripts/view/mumbai_environment.gd` procedurally builds a platform, station name board (Devanagari + English), commuters, benches, canopy, footbridge, buildings, trees, water tanks, trackside signals and railway markers. It scrolls the city backdrop and follows the authoritative platform visibility/position.
- `scripts/view/track_detail_builder.gd` adds instanced sleepers, rail seats, ballast and overhead electrification. Track details scroll using view-only distance.
- `scripts/view/coach_detail_builder.gd` adds window frames and grille bars, door hardware, roof ribs/vents, bogies, wheels and Western Railway markings.
- `scenes/run.tscn` makes the coach window material translucent so the passenger silhouettes can read through the side windows.
- `scripts/view/world_view.gd` adds lighting, view-only scenery scroll, HUD wiring and shaped hazard meshes fitted to the existing `HazardDef` bounds.

## Apply / open

1. Keep a backup or commit of your current local `godot/wp3/` before replacing anything.
2. Extract this package to a separate folder and open the extracted folder's `project.godot` in Godot 4.8 first.
3. Check that the title screen opens, start the journey, then inspect the train side, player, hazards, station platform, crowd, and scenery.
4. If it opens cleanly, copy the changed project files into your repository's `godot/wp3/` folder and review the diff before committing. Do not overwrite your WP1/WP2 folders.

## Validation

The container used to prepare this package did not have the Godot 4.8 executable, so a live engine parse, render, and runtime test could not be run here. This package adds Fast Local service selection, service-specific speeds, and station pass-through handling; it preserves the existing player movement rules, collision mathematics, hitbox dimensions, hazard definitions, and the Slow Local route. Run the suite locally in PowerShell from the project root:

```powershell
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
```

Then launch the project in the Godot editor and visually inspect it at 1920x1080 and at your target device aspect ratio. Devanagari station glyph support depends on the font fallback available on the target system and must be checked in-engine. Also measure performance on your target Android device; this pass uses procedural meshes and is a visual foundation, not a final optimized asset pack.

## Boundaries

- Slow Local uses the provisional owner-supplied station-based speed increments, retains its all-station stop pattern, and keeps the existing player rules, collision math, and hazard definitions.
- Fast Local adds only the approved m/s speed-increment progression and stop/pass pattern; no new moves, hazard types, controls, or dodge rules were introduced.
- Train, player, platform, city, crowd, and hazard visuals remain presentation-only.
- This is a procedural low-poly art pass. Custom production-quality character/coach GLB assets, detailed texture atlases, audio, animation, touch controls, and device performance tuning remain future work.


## Western Line district environments (current nine-station slice)

The scenery now changes by inter-station segment rather than repeating one generic city block. The route stays view-only: it reads `RunState.seg`, selects the matching environment, and keeps the existing scrolling model. A single district geometry set is active at a time and is replaced at the station stop, limiting hidden scenery memory on mobile.

| Segment | Visual identity | Main motifs |
|---|---|---|
| Churchgate → Marine Lines | South Mumbai civic core | Heritage stone façades, civic tower silhouette and maidan greenery |
| Marine Lines → Charni Road | Coastal edge | Sea horizon, promenade, seawall and palms |
| Charni Road → Grant Road | Girgaon residential streets | Chawl-like mid-rises, balconies, rooftop tanks and laundry |
| Grant Road → Mumbai Central | Market district | Shopfronts, awnings, street signage and denser façades |
| Mumbai Central → Mahalaxmi | Rail corridor | Larger rail sheds, yard gantries and railway structures |
| Mahalaxmi → Lower Parel | Green edge | Open infield, running-track strip, fence and trees |
| Lower Parel → Prabhadevi | Mill lands to high-rises | Brick mill warehouses, chimneys, newer towers and construction crane |
| Prabhadevi → Dadar | Dense urban junction | Compressed residential blocks, shops and pedestrian footbridge |

These are stylised corridor-inspired profiles, not survey-accurate trackside reconstructions. Specific landmark placement should be checked against route photography before being treated as literal. The station platform also changes canopy/sign palette and visible commuter count by station.

A focused profile test was added at `tests/test_environment_profiles.gd`; it checks the eight route pairs, distinct styles and boundary clamping. The simulation, schedule generation, solvability validator, hitboxes and collision math were not changed by this environment pass.


## Services

- **Slow Local** (default): stops at all nine stations from Churchgate to Dadar and uses the provisional Slow Local m/s increment table.
- **Fast Local**: uses the owner-approved provisional speed-increment table in m/s, cumulatively added to the existing 16.0 m/s base. On the current route its target speed progresses from 17.45 to 31.80 m/s. It stops only at Churchgate, Mumbai Central and Dadar. Marine Lines, Charni Road, Grant Road, Mahalaxmi, Lower Parel and Prabhadevi are passed without entering ARRIVING or DWELL.

The Fast Local stopping pattern and both provisional m/s increment tables are explicit project decisions. No other gameplay rules are changed by the service selection. Hazard schedules are generated and validated using the service-specific speed and each segment's actual stop/pass boundary.
Implementation details and the exact station/speed configuration are documented in [FAST_LOCAL_IMPLEMENTATION.md](FAST_LOCAL_IMPLEMENTATION.md).


## WP3 Graphics Refresh

See [GRAPHICS_REFRESH.md](GRAPHICS_REFRESH.md) for the environment/railway art pass. It updates district architecture, facades, landmarks, track detail and lighting while keeping simulation and gameplay data untouched.
