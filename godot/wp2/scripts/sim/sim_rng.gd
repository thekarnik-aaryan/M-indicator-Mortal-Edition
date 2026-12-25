class_name SimRng
extends RefCounted
## Self-contained deterministic PRNG (64-bit LCG with a SplitMix64-mixed seed).
## Used instead of the engine's RandomNumberGenerator so the hazard schedule
## cannot change when the engine's algorithm changes. Pure integer arithmetic on
## wrapping int64; the output uses the top 31 bits (a logical shift via mask).

const MULT := 6364136223846793005
const INC := 1442695040888963407
const SM1 := -4658895280553007687 # 0xBF58476D1CE4E5B9
const SM2 := -7723592293110705685 # 0x94D049BB133111EB
const GAMMA := -7046029254386353131 # 0x9E3779B97F4A7C15

var _state: int = 0


## stream separates independent sequences under one run seed (the segment index).
func _init(run_seed: int = 0, stream: int = 0) -> void:
    _state = _mix(run_seed) ^ _mix((stream + 1) * GAMMA)
    next_u31()
    next_u31()


static func _mix(x: int) -> int:
    var z := x
    z = (z ^ ((z >> 30) & 0x3FFFFFFFF)) * SM1
    z = (z ^ ((z >> 27) & 0x1FFFFFFFFF)) * SM2
    return z ^ ((z >> 31) & 0x1FFFFFFFF)


## Uniform integer in [0, 2^31).
func next_u31() -> int:
    _state = _state * MULT + INC
    return (_state >> 33) & 0x7FFFFFFF


## Uniform float in [0, 1).
func next_float() -> float:
    return float(next_u31()) / 2147483648.0


func range_f(lo: float, hi: float) -> float:
    return lo + (hi - lo) * next_float()
