# Fast Local implementation (WP3)

## Approved service behaviour

- Slow Local remains the all-stations service.
- Fast Local stops only at station indices 0, 4 and 8: Churchgate, Mumbai Central and Dadar.
- Marine Lines, Charni Road, Grant Road, Mahalaxmi, Lower Parel and Prabhadevi are passed without dwell, doors-closing, boarding or arrival braking. Their platforms still scroll past.
- Both services use the same simulation, hazard types, player moves, controls, collision rules and scoring rules.
- Fast Local gains a speed progression step at every station-to-station transition, including stations it passes without stopping.

## Provisional speed progression (m/s increments)

The values below are **increments in metres per second**, not absolute speeds or multipliers. The existing `base_speed` of 16.0 m/s is retained. For progression step `seg`, the target speed is the base speed plus the cumulative increments from entries 0 through `seg`. The first entry applies to the first running stretch; each subsequent stretch adds the next entry.

| Step | Slow increment | Fast increment | Slow target speed | Fast target speed |
|---:|---:|---:|---:|---:|
| 1 | 1.20 | 1.45 | 17.20 | 17.45 |
| 2 | 1.35 | 1.60 | 18.55 | 19.05 |
| 3 | 1.50 | 1.75 | 20.05 | 20.80 |
| 4 | 1.65 | 1.90 | 21.70 | 22.70 |
| 5 | 1.80 | 2.05 | 23.50 | 24.75 |
| 6 | 1.95 | 2.20 | 25.45 | 26.95 |
| 7 | 2.10 | 2.35 | 27.55 | 29.30 |
| 8 | 2.25 | 2.50 | 29.80 | 31.80 |
| 9 | 2.40 | 2.65 | Reserved | Reserved |
| 10 | 2.55 | 2.80 | Reserved | Reserved |
| 11 | 2.70 | 2.95 | Reserved | Reserved |

The current Churchgate–Dadar slice uses the first eight progression entries (eight inter-station stretches). Entries 9–11 are retained for future route expansion and are not consumed by the current route. These are provisional test parameters and may be rebalanced after playtesting.

## Stopping pattern

Fast Local stops at Churchgate, Mumbai Central and Dadar. The six other stations are passed at running speed without entering ARRIVING or DWELL. The station platform remains visible in the view as it scrolls past.

## Validation

Hazard generation and the existing solvability validator use the service-specific target speed. Collision geometry, player controls, thrust/jump/shove rules, and hazard dodge rules are unchanged. Fast Local's maximum target speed on the current route is 31.8 m/s; hazard solvability and the player thrust budget must be tested at that speed and across all current segments.

Godot 4.8 runtime validation is required on the target machine before committing.
