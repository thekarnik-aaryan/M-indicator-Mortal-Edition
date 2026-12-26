class_name RunState
extends RefCounted
## Complete simulation state. The view reads it; only Simulation writes it.

var run_seed: int = 0
## Completed simulation ticks.
var tick: int = 0
var state: int = SimTypes.State.DWELL
var result: int = SimTypes.Result.NONE
## Service selected at the menu. This is simulation-relevant and included in digest().
var service: int = SimTypes.Service.SLOW_LOCAL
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
## Hazard schedule of the current segment (built when RUNNING begins): kind and
## track coordinate (metres since RUNNING began) per hazard, whether the gap
## before it relies on catching (1) or not (0), and the next index to spawn.
var sched_kinds: PackedInt64Array = PackedInt64Array()
var sched_s: PackedFloat64Array = PackedFloat64Array()
var sched_tiers: PackedInt64Array = PackedInt64Array()
var sched_next: int = 0


func _init(tuning: Tuning) -> void:
    player = PlayerState.new(tuning)
    platform_z = tuning.platform_stop_z


## 64-bit FNV-1a over the exact byte encoding of every gameplay-relevant field
## (ints as int64, floats as IEEE-754 doubles), for determinism tests and replays.
## Ints are never routed through floats, so large seeds cannot lose low bits.
## Every script variable of RunState, PlayerState and HazardState must be covered
## here; tests/test_digest.gd fails if a field is added without being hashed.
const FNV_OFFSET := -3750763034362895579 # 0xcbf29ce484222325 as signed int64
const FNV_PRIME := 1099511628211


func digest() -> int:
    var ints := PackedInt64Array([
        run_seed, tick, state, result, service, seg, state_ticks, run_tick,
        shoved_count, int(neighbour_present), int(platform_visible), next_hazard_id,
        player.thrust_ticks, player.thrust_budget_ticks, player.cooldown_ticks,
        player.air_tick, player.stumble_ticks,
        hazards.size(), sched_next, sched_kinds.size(),
    ])
    var floats := PackedFloat64Array([
        run_distance, speed, score, platform_z,
        player.x, player.prev_x, player.y, player.prev_y,
    ])
    for h in hazards:
        ints.append_array(PackedInt64Array([h.id, h.kind, int(h.hit)]))
        floats.append_array(PackedFloat64Array([h.z, h.prev_z, h.half_width]))
    ints.append_array(sched_kinds)
    ints.append_array(sched_tiers)
    floats.append_array(sched_s)
    var bytes := ints.to_byte_array()
    bytes.append_array(floats.to_byte_array())
    var acc := FNV_OFFSET
    for b in bytes:
        acc = (acc ^ b) * FNV_PRIME
    return acc
