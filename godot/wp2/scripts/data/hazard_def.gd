class_name HazardDef
extends Resource
## Authoritative hazard data: axis-aligned hitbox, dodge class and spawn weights.
## Visual geometry must equal this hitbox (spec Sec 4). Defaults match the
## HTML prototype; data/hazards/*.tres mirror them (a test keeps both in sync).

enum Dodge { THRUST, JUMP }

@export var kind: int = SimTypes.HazardKind.MAST
## Hitbox in world metres: x outward from the coach wall, y up from the track bed.
@export var x0: float = 0.0
@export var x1: float = 0.0
@export var y0: float = 0.0
@export var y1: float = 0.0
## Half length along the track (z).
@export var half_width: float = 0.0
@export var dodge: int = Dodge.THRUST
## Shove can remove it (a passing train cannot be shoved).
@export var shovable: bool = true
## Spawn weights before / from gate_segment (prototype: passing trains and the
## extra pillar share only appear from segment 2).
@export var weight_early: float = 0.0
@export var weight_late: float = 0.0
@export var gate_segment: int = 2

static var _defaults: Array[HazardDef] = []


static func make(
    p_kind: int, p_x0: float, p_x1: float, p_y0: float, p_y1: float, p_half_width: float,
    p_dodge: int, p_shovable: bool, p_weight_early: float, p_weight_late: float
) -> HazardDef:
    var d := HazardDef.new()
    d.kind = p_kind
    d.x0 = p_x0
    d.x1 = p_x1
    d.y0 = p_y0
    d.y1 = p_y1
    d.half_width = p_half_width
    d.dodge = p_dodge
    d.shovable = p_shovable
    d.weight_early = p_weight_early
    d.weight_late = p_weight_late
    return d


## The four prototype hazards, in spawn-selection order.
static func defaults() -> Array[HazardDef]:
    if _defaults.is_empty():
        var list: Array[HazardDef] = []
        list.append(make(SimTypes.HazardKind.MAST, 2.07, 2.33, 0.0, 5.6, 0.14, Dodge.THRUST, true, 0.40, 0.40))
        list.append(make(SimTypes.HazardKind.LOW, 1.50, 2.80, 0.9, 1.5, 0.70, Dodge.JUMP, true, 0.30, 0.30))
        list.append(make(SimTypes.HazardKind.PILLAR, 1.90, 2.80, 0.0, 6.0, 0.45, Dodge.THRUST, true, 0.30, 0.15))
        list.append(make(SimTypes.HazardKind.PASSING, 2.15, 5.55, 0.5, 4.2, 7.0, Dodge.THRUST, false, 0.0, 0.15))
        _defaults = list
    return _defaults


static func default_for(p_kind: int) -> HazardDef:
    for d in defaults():
        if d.kind == p_kind:
            return d
    return null
