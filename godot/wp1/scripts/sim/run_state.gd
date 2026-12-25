class_name RunState
extends RefCounted
## Complete simulation state. The view reads it; only Simulation writes it.

var run_seed: int = 0
## Completed simulation ticks.
var tick: int = 0
var state: int = SimTypes.State.DWELL
var result: int = SimTypes.Result.NONE
## Current segment (0..segment_count-1); equals the station index while dwelling.
var seg: int = 0
## Ticks spent in the current DWELL, DEPARTING or DYING state.
var state_ticks: int = 0
## Ticks since RUNNING began; continues through ARRIVING until the stop.
var run_tick: int = 0
## Metres since RUNNING began (track coordinate for the hazard schedule).
var run_distance: float = 0.0
var speed: float = 0.0
var score: float = 0.0
var shoved_count: int = 0
var neighbour_present: bool = true
var platform_z: float = 0.0
var platform_visible: bool = true
var player: PlayerState
var hazards: Array[HazardState] = []
var next_hazard_id: int = 0


func _init(tuning: Tuning) -> void:
    player = PlayerState.new(tuning)
    platform_z = tuning.platform_stop_z


## Order-sensitive hash of every gameplay-relevant field, for determinism tests.
func digest() -> int:
    var parts: Array = [
        tick, state, result, seg, state_ticks, run_tick, run_distance, speed,
        score, shoved_count, neighbour_present, platform_z, platform_visible,
        player.x, player.y, player.thrust_ticks, player.thrust_budget_ticks,
        player.cooldown_ticks, player.air_tick, player.stumble_ticks,
    ]
    for h in hazards:
        parts.append_array([h.id, h.kind, h.z, h.half_width, h.hit])
    return hash(parts)
