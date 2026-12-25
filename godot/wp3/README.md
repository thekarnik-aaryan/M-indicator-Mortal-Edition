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

The container used to prepare this package did not have the Godot 4.8 executable, so a live engine parse, render, and runtime test could not be run here. The gameplay simulation and collision scripts were not intentionally changed. Run the existing suite locally in PowerShell from the project root:

```powershell
godot --headless --path . --import
godot --headless --path . --script res://tests/run_tests.gd
```

Then launch the project in the Godot editor and visually inspect it at 1920x1080 and at your target device aspect ratio. Devanagari station glyph support depends on the font fallback available on the target system and must be checked in-engine. Also measure performance on your target Android device; this pass uses procedural meshes and is a visual foundation, not a final optimized asset pack.

## Boundaries

- No simulation rules, deterministic RNG, hazard schedules, collision math, or `HazardDef` dimensions were deliberately changed.
- Train, player, platform, city, crowd, and hazard visuals are presentation-only.
- This is a procedural low-poly art pass. Custom production-quality character/coach GLB assets, detailed texture atlases, audio, animation, touch controls, and device performance tuning remain future work.
