class_name HazardState
extends RefCounted
## Minimal hazard record. Hitbox data (HazardDef) and spawning arrive in a later
## work package; WP1 only needs position, width and kind for shove selection.

var id: int = 0
var kind: int = SimTypes.HazardKind.MAST
## Centre z. The player sits at z = 0; hazards move toward +z.
var z: float = 0.0
## Centre z at the start of the current tick (for the swept collision test).
var prev_z: float = 0.0
var half_width: float = 0.0
var hit: bool = false


func leading_edge() -> float:
    return z + half_width
