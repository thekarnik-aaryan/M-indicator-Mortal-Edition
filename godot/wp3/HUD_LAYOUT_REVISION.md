# HUD layout revision

This revision replaces the full-width top panel and large bottom panels with a compact, text-only overlay. The top line contains the route/station at left and score/distance at right. Controls are a small two-line hint at bottom-left; the current state appears as text at bottom-right and is hidden on the results screen. Pause/result dialogs remain centered but use a smaller footprint and tighter spacing.

Only `scripts/ui/run_hud.gd` and this note are changed in this revision. Simulation, hazard definitions, collision geometry and world rendering are untouched.

Runtime validation still needs to be performed in Godot 4.8.
