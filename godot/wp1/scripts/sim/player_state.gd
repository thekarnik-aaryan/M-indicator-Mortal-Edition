class_name PlayerState
extends RefCounted
## Player data only. All behaviour lives in PlayerRules.
## Lateral and vertical sub-states are derived from counters so they cannot desync.

var x: float = 0.0
var prev_x: float = 0.0
## Height above the footboard (metres). Negative only while dying.
var y: float = 0.0
var prev_y: float = 0.0

## Ticks spent in thrust (0 when not thrusting).
var thrust_ticks: int = 0
## Budget latched at press time, in ticks.
var thrust_budget_ticks: int = 0
var cooldown_ticks: int = 0

## Ticks since take-off (-1 when on the ground).
var air_tick: int = -1
var stumble_ticks: int = 0


func _init(tuning: Tuning) -> void:
    x = tuning.lateral_out_x
    prev_x = x


func lateral_state() -> int:
    if thrust_ticks > 0:
        return SimTypes.Lateral.IN
    if cooldown_ticks > 0:
        return SimTypes.Lateral.COOLDOWN
    return SimTypes.Lateral.OUT


func vertical_state() -> int:
    if air_tick >= 0:
        return SimTypes.Vertical.AIR
    if stumble_ticks > 0:
        return SimTypes.Vertical.STUMBLE
    return SimTypes.Vertical.GROUND
