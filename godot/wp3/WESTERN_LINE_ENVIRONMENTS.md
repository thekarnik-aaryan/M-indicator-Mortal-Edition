# M-Indicator — Western Line environment pass

## Route slice

The current playable route contains these nine stations and eight inter-station stretches:

1. Churchgate → Marine Lines
2. Marine Lines → Charni Road
3. Charni Road → Grant Road
4. Grant Road → Mumbai Central
5. Mumbai Central → Mahalaxmi
6. Mahalaxmi → Lower Parel
7. Lower Parel → Prabhadevi
8. Prabhadevi → Dadar

## Art direction by stretch

| Stretch | Identity | Geometry and prop language | Palette direction |
|---|---|---|---|
| Churchgate → Marine Lines | South Mumbai civic core | Heritage masonry, cornices, pilasters, clock-tower silhouette, open maidan edge | Warm limestone, muted stone, park green |
| Marine Lines → Charni Road | Coastal edge | Sea horizon, seawall, promenade, palms, lower residential blocks | Sea teal, faded cream, coastal grey |
| Charni Road → Grant Road | Girgaon residential streets | Chawl-like blocks, stacked balconies, rooftop water tanks, laundry lines | Terracotta, ochre, faded pastel |
| Grant Road → Mumbai Central | Market district | Shopfront awnings, street signs, compact mixed-use blocks | Rust red, warm beige, muted green |
| Mumbai Central → Mahalaxmi | Rail corridor | Larger sheds, gantries, trackside utility structures | Steel blue, weathered concrete |
| Mahalaxmi → Lower Parel | Green edge | Open infield, racecourse-inspired track strip, perimeter fence and trees | Grass green, earth red, pale stone |
| Lower Parel → Prabhadevi | Mill lands to high-rises | Brick mill warehouses, chimneys, newer towers and construction crane | Brick, charcoal, glass blue |
| Prabhadevi → Dadar | Dense urban junction | Closely packed buildings, shopfronts and pedestrian footbridge | Warm concrete, faded signage, railway blue |

The motifs are broad visual interpretations for a stylised game. They should not be read as exact trackside survey data; landmark positions should be checked against corridor photography before being portrayed as literal.

## Runtime behaviour

- `RunState.seg` selects the current inter-station environment.
- The existing static-train/world-scroll model is preserved.
- A single district geometry set is built at a time. It is replaced when the player reaches the next station, avoiding eight hidden scenery sets in memory.
- Station stops also update the platform canopy/sign colours and commuter count.
- All environment geometry is presentation-only. No simulation, deterministic RNG, schedule generation, solvability validation, collision code or hazard bounds are changed.

## Validation required in Godot 4.8

1. Run the headless test suite, including `tests/test_environment_profiles.gd`.
2. Play through each of the eight stretches and verify the scenery changes at station stops.
3. Check the coastal water, green infield and tall buildings are visible from the existing side camera at 16:9 and 880×495.
4. Confirm platform boards render Marathi and English correctly with the target system's font fallback.
5. Check the station transition does not cause a visible hitch or stale geometry.
6. Profile draw calls and memory on the target Android device before treating the environment pass as final.
