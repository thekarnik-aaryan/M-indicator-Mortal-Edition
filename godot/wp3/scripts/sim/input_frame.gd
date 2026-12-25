class_name InputFrame
extends RefCounted
## One tick of player input. Edges (jump, shove) are true for exactly one tick;
## the view layer latches them between ticks so taps are never lost.

const BIT_THRUST := 1
const BIT_JUMP := 2
const BIT_SHOVE := 4

var thrust_held: bool = false
var jump_edge: bool = false
var shove_edge: bool = false


static func make(thrust: bool = false, jump: bool = false, shove: bool = false) -> InputFrame:
    var f := InputFrame.new()
    f.thrust_held = thrust
    f.jump_edge = jump
    f.shove_edge = shove
    return f


static func from_bits(bits: int) -> InputFrame:
    return make((bits & BIT_THRUST) != 0, (bits & BIT_JUMP) != 0, (bits & BIT_SHOVE) != 0)


func to_bits() -> int:
    var bits := 0
    if thrust_held:
        bits |= BIT_THRUST
    if jump_edge:
        bits |= BIT_JUMP
    if shove_edge:
        bits |= BIT_SHOVE
    return bits
