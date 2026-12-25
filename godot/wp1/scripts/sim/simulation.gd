class_name Simulation
extends RefCounted
## Fixed-tick simulation core: explicit FSM plus the per-tick order of operations.
## One call to step() is exactly one tick (1 / tick_rate s). Pure: no nodes, no
## Input, no clock, no randomness. A run is fully described by its seed and the
## per-tick InputFrame list.
##
## Per-tick order (spec Sec 2):
##   1. mask input (accepted only in RUNNING)
##   2. choose this tick's speed from the closed-form profile
##   3. update the player (PlayerRules)
##   4. advance hazards and the platform
##   5. resolve shove
##   6. [collision: next work package; it will call apply_hit()]
##   7. score, advance FSM timers and transitions
##
## FSM: DWELL -> DEPARTING -> RUNNING -> ARRIVING -> DWELL (or ENDED at Dadar);
## RUNNING -> DYING -> ENDED. Nothing else is legal.

const LEGAL_TRANSITIONS := {
    SimTypes.State.DWELL: [SimTypes.State.DEPARTING],
    SimTypes.State.DEPARTING: [SimTypes.State.RUNNING],
    SimTypes.State.RUNNING: [SimTypes.State.ARRIVING, SimTypes.State.DYING],
    SimTypes.State.ARRIVING: [SimTypes.State.DWELL, SimTypes.State.ENDED],
    SimTypes.State.DYING: [SimTypes.State.ENDED],
    SimTypes.State.ENDED: [],
}

var tuning: Tuning
var run: RunState
## Events produced by the most recent step() (or apply_hit()). Valid until the next step().
var events: Array[Dictionary] = []

var _idle := InputFrame.new()
var _scratch: Array[int] = []


func _init(p_tuning: Tuning = null) -> void:
    tuning = p_tuning if p_tuning != null else Tuning.new()
    run = RunState.new(tuning)


func start_run(run_seed: int) -> void:
    run = RunState.new(tuning)
    run.run_seed = run_seed
    events.clear()


static func can_transition(from: int, to: int) -> bool:
    return to in LEGAL_TRANSITIONS.get(from, [])


## Advances exactly one tick and returns this tick's events.
func step(input: InputFrame) -> Array[Dictionary]:
    events.clear()
    var r := run
    if r.state == SimTypes.State.ENDED:
        return events

    var v_seg := Timeline.segment_speed(tuning, r.seg)
    var frame := input if r.state == SimTypes.State.RUNNING else _idle

    r.speed = _speed_for_tick(v_seg)
    var dz := r.speed / float(tuning.tick_rate)

    _scratch.clear()
    PlayerRules.step(r.player, frame, r.speed, r.state == SimTypes.State.DYING, tuning, _scratch)
    for e in _scratch:
        _emit(e)
        if e == SimTypes.EventType.CAUGHT:
            r.score += tuning.catch_score

    for h in r.hazards:
        h.z += dz
    if r.state == SimTypes.State.RUNNING or r.state == SimTypes.State.ARRIVING or r.state == SimTypes.State.DYING:
        r.run_distance += dz
    _update_platform(dz)

    if frame.shove_edge:
        _resolve_shove()

    r.score += dz * tuning.score_per_metre
    _advance_fsm(v_seg)
    r.tick += 1
    return events


## Hook for the collision package. Only valid while RUNNING.
func apply_hit() -> bool:
    if run.state != SimTypes.State.RUNNING:
        return false
    _transition(SimTypes.State.DYING)
    _emit(SimTypes.EventType.HIT)
    return true


## Injection point for the hazard generator (next package) and for tests.
func add_hazard(kind: int, z: float, half_width: float) -> HazardState:
    var h := HazardState.new()
    h.id = run.next_hazard_id
    run.next_hazard_id += 1
    h.kind = kind
    h.z = z
    h.half_width = half_width
    run.hazards.append(h)
    return h


func _speed_for_tick(v_seg: float) -> float:
    var r := run
    match r.state:
        SimTypes.State.DWELL:
            return 0.0
        SimTypes.State.DEPARTING:
            return Timeline.departure_speed(tuning, v_seg, r.state_ticks)
        SimTypes.State.RUNNING, SimTypes.State.ARRIVING:
            return Timeline.speed_at_run_tick(tuning, v_seg, r.run_tick)
        SimTypes.State.DYING:
            return r.speed + (tuning.dying_speed_factor * v_seg - r.speed) * tuning.dying_speed_k
    return 0.0


func _update_platform(dz: float) -> void:
    var r := run
    match r.state:
        SimTypes.State.DEPARTING, SimTypes.State.RUNNING:
            if r.platform_visible:
                r.platform_z += dz
                if r.platform_z > tuning.platform_hide_z:
                    r.platform_visible = false
        SimTypes.State.ARRIVING:
            # End-of-tick position, from the closed form (no integration drift).
            var v := Timeline.segment_speed(tuning, r.seg)
            r.platform_z = Timeline.platform_z_arriving(tuning, v, r.run_tick + 1)


func _advance_fsm(v_seg: float) -> void:
    var r := run
    match r.state:
        SimTypes.State.DWELL:
            r.state_ticks += 1
            if not r.neighbour_present and r.state_ticks >= tuning.neighbour_board_tick:
                r.neighbour_present = true
                _emit(SimTypes.EventType.NEIGHBOUR_BOARDED)
            if r.state_ticks >= tuning.dwell_depart_ticks:
                _transition(SimTypes.State.DEPARTING)
                _emit(SimTypes.EventType.DOORS_CLOSING)
        SimTypes.State.DEPARTING:
            r.state_ticks += 1
            if r.speed >= v_seg:
                _transition(SimTypes.State.RUNNING)
        SimTypes.State.RUNNING:
            r.run_tick += 1
            if r.run_tick >= Timeline.arrival_tick(tuning, v_seg):
                _transition(SimTypes.State.ARRIVING)
        SimTypes.State.ARRIVING:
            r.run_tick += 1
            if r.run_tick >= tuning.segment_ticks:
                _arrive()
        SimTypes.State.DYING:
            r.state_ticks += 1
            if r.state_ticks >= tuning.dying_ticks:
                _end(SimTypes.Result.FELL)


func _transition(to: int) -> void:
    var r := run
    assert(can_transition(r.state, to), "illegal FSM transition %d -> %d" % [r.state, to])
    var from := r.state
    r.state = to
    r.state_ticks = 0
    match to:
        SimTypes.State.RUNNING:
            r.run_tick = 0
            r.run_distance = 0.0
        SimTypes.State.ARRIVING:
            var v := Timeline.segment_speed(tuning, r.seg)
            r.platform_visible = true
            r.platform_z = Timeline.platform_z_arriving(tuning, v, r.run_tick)
            _emit(SimTypes.EventType.PLATFORM_APPEARED)
    _emit(SimTypes.EventType.STATE_CHANGED, {"from": from, "to": to})


func _arrive() -> void:
    var r := run
    _emit(SimTypes.EventType.ARRIVED, {"seg": r.seg})
    r.score += tuning.arrival_score
    r.seg += 1
    r.run_tick = 0
    r.run_distance = 0.0
    r.speed = 0.0
    r.platform_z = tuning.platform_stop_z
    r.platform_visible = true
    if r.seg >= tuning.segment_count:
        _end(SimTypes.Result.WON)
    else:
        _transition(SimTypes.State.DWELL)


func _end(result: int) -> void:
    run.result = result
    _transition(SimTypes.State.ENDED)


## Pushes the neighbour into the nearest eligible hazard ahead (never a passing
## train). Eligible: leading edge between shove_min_ahead and shove_max_ahead.
func _resolve_shove() -> void:
    var r := run
    if not r.neighbour_present:
        _emit(SimTypes.EventType.SHOVE_NO_NEIGHBOUR)
        return
    var best: HazardState = null
    var best_edge := -INF
    for h in r.hazards:
        if h.hit or h.kind == SimTypes.HazardKind.PASSING:
            continue
        var edge := h.leading_edge()
        if edge < -tuning.shove_min_ahead and edge > -tuning.shove_max_ahead and edge > best_edge:
            best = h
            best_edge = edge
    if best == null:
        _emit(SimTypes.EventType.SHOVE_NO_TARGET)
        return
    r.hazards.erase(best)
    r.neighbour_present = false
    r.shoved_count += 1
    r.score += tuning.shove_score
    _emit(SimTypes.EventType.SHOVED, {"kind": best.kind, "id": best.id})


func _emit(type: int, data: Dictionary = {}) -> void:
    var e := {"type": type, "tick": run.tick}
    e.merge(data)
    events.append(e)
