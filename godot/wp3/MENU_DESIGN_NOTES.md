# Main menu redesign

The menu has been rebuilt as a hand-composed, low-poly railway illustration with a flat editorial/wayfinding layout. It deliberately avoids the previous pair of oversized rounded cards, generic gradient hero panel, and card-stack layout.

## Visual language

- Warm, desaturated railway colour palette: coach silver, Western Railway maroon, platform stone, catenary charcoal, and muted saffron signage.
- Original vector geometry drawn by `scripts/ui/menu_backdrop.gd`; no generated image, stock art, or text baked into a bitmap.
- A single Dadar station board sits inside the illustrated environment.
- A local coach with barred windows and passenger silhouettes anchors the right-hand side.
- Mumbai-style skyline, overhead electrification, canopy, platform, rails, and small commuter figures provide context.
- Flat title, route, start action, and compact controls legend sit over a darkened left edge. No large opaque UI cards.

## Interaction

- Start button, Space, Enter, and keypad Enter begin the run.
- Start action is guarded to prevent repeated scene transitions.
- Keyboard focus is assigned to the start button so keyboard users can activate it immediately.

## Validation note

Godot 4.8 was not available in the preparation environment. Open the project in Godot and verify script parsing, the visual composition at 1920x1080 and 880x495, button hover/focus, and keyboard start behaviour before committing. This change only touches the menu presentation scripts; simulation and collision code are not modified.
