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
##   4. advance hazards and the platform, spawn scheduled hazards
##   5. resolve shove
##   6. swept collision (RUNNING only); a hit enters DYING and skips this tick's FSM advance
##   7. retire passed hazards, score, advance FSM timers and transitions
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


func start_run(run_seed: int, service: int = SimTypes.Service.SLOW_LOCAL) -> void:
    run = RunState.new(tuning)
    run.run_seed = run_seed
    run.service = service
    events.clear()


static func can_transition(from: int, to: int) -> bool:
    return to in LEGAL_TRANSITIONS.get(from, [])


## Advances exactly one tick and returns this tick's events.
func step(input: InputFrame) -> Array[Dictionary]:
    events.clear()
    var r := run
    if r.state == SimTypes.State.ENDED:
        return events

    var v_seg := Timeline.segment_speed(tuning, r.seg, r.service)
    var stop_at_next_station := Timeline.segment_stops_at_end(r.service, r.seg)
    var frame := input if r.state == SimTypes.State.RUNNING else _idle

    r.speed = _speed_for_tick(v_seg, stop_at_next_station)
    var dz := r.speed / float(tuning.tick_rate)

    _scratch.clear()
    PlayerRules.step(r.player, frame, r.speed, r.state == SimTypes.State.DYING, tuning, _scratch)
    for e in _scratch:
        _emit(e)
        if e == SimTypes.EventType.CAUGHT:
            r.score += tuning.catch_score

    for h in r.hazards:
        h.prev_z = h.z
        h.z += dz
    if r.state == SimTypes.State.RUNNING or r.state == SimTypes.State.ARRIVING or r.state == SimTypes.State.DYING:
        r.run_distance += dz
    _update_platform(dz, v_seg, stop_at_next_station)
    _spawn_scheduled()

    if frame.shove_edge:
        _resolve_shove()

    var state_before := r.state
    if r.state == SimTypes.State.RUNNING:
        _check_collisions()
    _retire_hazards()

    r.score += dz * tuning.score_per_metre
    if r.state == state_before:
        _advance_fsm(v_seg, stop_at_next_station)
    r.tick += 1
    return events


## Enters DYING. Only valid while RUNNING. Called by the collision check and
## directly by tests. `hazard` (optional) is the hazard that was hit.
func apply_hit(hazard: HazardState = null) -> bool:
    if run.state != SimTypes.State.RUNNING:
        return false
    var data := {}
    if hazard != null:
        hazard.hit = true
        data = {"kind": hazard.kind, "id": hazard.id}
    _transition(SimTypes.State.DYING)
    _emit(SimTypes.EventType.HIT, data)
    return true


## Adds a hazard at centre z. Used by the scheduled spawner and by tests.
func add_hazard(kind: int, z: float, half_width: float) -> HazardState:
    var h := HazardState.new()
    h.id = run.next_hazard_id
    run.next_hazard_id += 1
    h.kind = kind
    h.z = z
    h.prev_z = z
    h.half_width = half_width
    run.hazards.append(h)
    return h


## Activates scheduled hazards that have come within spawn_ahead_m. The centre is
## placed at run_distance - s, so a hazard's position is exactly its planned track
## coordinate regardless of when the spawn tick falls.
func _spawn_scheduled() -> void:
    var r := run
    if r.state != SimTypes.State.RUNNING:
        return
    while r.sched_next < r.sched_kinds.size():
        var s := r.sched_s[r.sched_next]
        if s - r.run_distance > tuning.spawn_ahead_m:
            break
        var kind := r.sched_kinds[r.sched_next]
        add_hazard(kind, r.run_distance - s, tuning.hazard_def(kind).half_width)
        r.sched_next += 1


## Swept test of every live hazard against the player; the first hit wins.
func _check_collisions() -> void:
    var p := run.player
    for h in run.hazards:
        if h.hit:
            continue
        var def := tuning.hazard_def(h.kind)
        if HitMath.swept_hit(
            h.prev_z, h.z, h.half_width, def.x0, def.x1, def.y0, def.y1,
            p.prev_x, p.x, p.prev_y, p.y, tuning
        ):
            apply_hit(h)
            return


func _retire_hazards() -> void:
    var hs := run.hazards
    var i := hs.size() - 1
    while i >= 0:
        var h := hs[i]
        if h.z - h.half_width > tuning.hazard_retire_m:
            hs.remove_at(i)
        i -= 1


func _speed_for_tick(v_seg: float, stop_at_next_station: bool) -> float:
    var r := run
    match r.state:
        SimTypes.State.DWELL:
            return 0.0
        SimTypes.State.DEPARTING:
            return Timeline.departure_speed(tuning, v_seg, r.state_ticks)
        SimTypes.State.RUNNING:
            return Timeline.speed_at_run_tick(tuning, v_seg, r.run_tick, stop_at_next_station)
        SimTypes.State.ARRIVING:
            return Timeline.speed_at_run_tick(tuning, v_seg, r.run_tick, true)
        SimTypes.State.DYING:
            return r.speed + (tuning.dying_speed_factor * v_seg - r.speed) * tuning.dying_speed_k
    return 0.0


func _update_platform(dz: float, v_seg: float, stop_at_next_station: bool) -> void:
    var r := run
    match r.state:
        SimTypes.State.DEPARTING:
            if r.platform_visible:
                r.platform_z += dz
                if r.platform_z > tuning.platform_hide_z:
                    r.platform_visible = false
        SimTypes.State.RUNNING:
            # Fast Local stations that are passed still scroll by in the view, but
            # do not trigger ARRIVING, DWELL, doors, or boarding.
            if not stop_at_next_station and not r.platform_visible:
                if r.run_tick >= Timeline.pass_platform_appear_tick(tuning, v_seg):
                    r.platform_visible = true
                    r.platform_z = -tuning.platform_ahead_m
            if r.platform_visible:
                r.platform_z += dz
                if r.platform_z > tuning.platform_hide_z:
                    r.platform_visible = false
        SimTypes.State.ARRIVING:
            # End-of-tick position, from the closed form (no integration drift).
            var v := Timeline.segment_speed(tuning, r.seg, r.service)
            r.platform_z = Timeline.platform_z_arriving(tuning, v, r.run_tick + 1)


func _advance_fsm(v_seg: float, stop_at_next_station: bool) -> void:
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
            if stop_at_next_station:
                if r.run_tick >= Timeline.arrival_tick(tuning, v_seg):
                    _transition(SimTypes.State.ARRIVING)
            elif r.run_tick >= tuning.segment_ticks:
                _pass_station()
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
            _build_segment_schedule()
        SimTypes.State.ARRIVING:
            var v := Timeline.segment_speed(tuning, r.seg, r.service)
            r.platform_visible = true
            r.platform_z = Timeline.platform_z_arriving(tuning, v, r.run_tick)
            _emit(SimTypes.EventType.PLATFORM_APPEARED)
    _emit(SimTypes.EventType.STATE_CHANGED, {"from": from, "to": to})


func _build_segment_schedule() -> void:
    var r := run
    r.sched_next = 0
    if tuning.generate_hazards:
        var sch := HazardGenerator.build(tuning, r.run_seed, r.seg, r.service)
        r.sched_kinds = sch.kinds
        r.sched_s = sch.s
        r.sched_tiers = sch.tiers
    else:
        r.sched_kinds = PackedInt64Array()
        r.sched_s = PackedFloat64Array()
        r.sched_tiers = PackedInt64Array()


## A non-stop Fast Local passes the station at full speed. It awards the same
## per-segment arrival score as Slow Local, but does not enter ARRIVING/DWELL,
## stop the train, close doors, or restore the neighbour.
func _pass_station() -> void:
    var r := run
    var passed_station := r.seg + 1
    _emit(SimTypes.EventType.ARRIVED, {"seg": r.seg, "station_index": passed_station, "stopped": false})
    r.score += tuning.arrival_score
    r.seg += 1
    r.run_tick = 0
    r.run_distance = 0.0
    if r.seg < tuning.segment_count:
        _build_segment_schedule()


func _arrive() -> void:
    var r := run
    _emit(SimTypes.EventType.ARRIVED, {"seg": r.seg, "station_index": r.seg + 1, "stopped": true})
    r.score += tuning.arrival_score
    r.seg += 1
    r.run_tick = 0
    r.run_distance = 0.0
    r.speed = 0.0
    r.hazards.clear()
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
