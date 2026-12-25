extends BaseTest

const MAST := SimTypes.HazardKind.MAST
const PILLAR := SimTypes.HazardKind.PILLAR
const LOW := SimTypes.HazardKind.LOW
const PASSING := SimTypes.HazardKind.PASSING

var t := Tuning.new()


func _sched(kinds: Array, positions: Array) -> HazardSchedule:
    var sch := HazardSchedule.new()
    for i in kinds.size():
        sch.add(kinds[i], positions[i])
    return sch


func _gap_ticks(sch: HazardSchedule, i: int, seg: int) -> float:
    var v := Timeline.segment_speed(t, seg)
    var dz := v / float(t.tick_rate)
    var a := t.hazard_def(sch.kinds[i - 1])
    var b := t.hazard_def(sch.kinds[i])
    return ((sch.s[i] - SolvabilityValidator.reach_m(t, b)) - (sch.s[i - 1] + SolvabilityValidator.reach_m(t, a))) / dz


## Centre position of a hazard of `kind` whose window starts `gap_ticks` after the previous one ends.
func _next_s(prev_kind: int, prev_s: float, kind: int, gap_ticks: float, seg: int) -> float:
    var dz := Timeline.segment_speed(t, seg) / float(t.tick_rate)
    return prev_s + SolvabilityValidator.reach_m(t, t.hazard_def(prev_kind)) + gap_ticks * dz + SolvabilityValidator.reach_m(t, t.hazard_def(kind))


func test_derived_constants() -> void:
    check_eq(SolvabilityValidator.jump_window(t, t.hazard_def(LOW)), Vector2i(5, 37), "low barrier: 5 ticks to clear, clear until air tick 37")
    check_eq(SolvabilityValidator.thrust_latency_ticks(t, t.hazard_def(MAST)), 2, "mast latency")
    check_eq(SolvabilityValidator.thrust_latency_ticks(t, t.hazard_def(PILLAR)), 5, "pillar latency")
    check_eq(SolvabilityValidator.thrust_latency_ticks(t, t.hazard_def(PASSING)), 1, "passing train latency")
    check_eq(SolvabilityValidator.no_catch_recovery_ticks(t), 71, "recovery without a catch (41 air + 30 stumble)")
    check_eq(SolvabilityValidator.catch_recovery_ticks(t, t.hazard_def(PILLAR)), 26, "catch then thrust")
    check_eq(SolvabilityValidator.catch_recovery_ticks(t, t.hazard_def(LOW)), 27, "catch then jump")


func test_required_gaps_at_16_m_per_s() -> void:
    var v := 16.0
    var win := 2.0 * 0.9 / (v / 60.0) # a low barrier's window is 6.75 ticks long
    var d := func(k: int) -> HazardDef: return t.hazard_def(k)
    var g := func(a: int, b: int, tier: int) -> float: return SolvabilityValidator.required_gap_ticks(t, d.call(a), d.call(b), v, tier)
    check_near(g.call(MAST, MAST, 0), 6 + 2 + 12, 1e-9, "thrust to thrust, mast")
    check_near(g.call(MAST, PILLAR, 0), 6 + 5 + 12, 1e-9, "thrust to thrust, pillar")
    check_near(g.call(PASSING, LOW, 0), 5 + 12, 1e-9, "thrust to jump")
    check_near(g.call(LOW, PILLAR, 0), 71 - 5 + 5 + 12 - win, 1e-9, "jump to thrust, no catch")
    check_near(g.call(LOW, PILLAR, 1), 26 - 5 + 5 + 12 - win, 1e-9, "jump to thrust, catch")
    check_near(g.call(LOW, LOW, 0), 71 - 5 + 5 + 12 - win, 1e-9, "jump to jump, no catch")
    check_near(g.call(LOW, LOW, 1), 27 - 5 + 5 + 12 - win, 1e-9, "jump to jump, catch")


func test_close_jumps_are_pushed_apart() -> void:
    var sch := _sched([LOW, LOW], [85.0, 90.0])
    check(SolvabilityValidator.validate(t, 0, sch).size() > 0, "validator rejects two barriers 5 m apart")
    SolvabilityValidator.repair(t, 0, sch)
    check_eq(SolvabilityValidator.validate(t, 0, sch).size(), 0, "valid after repair")
    var need := SolvabilityValidator.required_gap_ticks(t, t.hazard_def(LOW), t.hazard_def(LOW), 16.0, 0)
    check_near(_gap_ticks(sch, 1, 0), need, 1e-6, "pushed to exactly the minimum")
    check_near(sch.s[0], 85.0, 1e-12, "the first hazard does not move")


func test_short_thrust_gaps_merge_when_the_hold_fits_the_budget() -> void:
    var seg := 0
    var s1 := _next_s(MAST, 85.0, MAST, 5.0, seg) # 5 ticks between windows: below the 20 tick separate minimum
    var sch := _sched([MAST, MAST], [85.0, s1])
    SolvabilityValidator.repair(t, seg, sch)
    check_near(sch.s[1], s1, 1e-12, "merged hold is feasible, so nothing moves")
    check_eq(SolvabilityValidator.validate(t, seg, sch).size(), 0, "valid")


func test_merge_is_rejected_when_the_hold_would_exceed_the_budget() -> void:
    var seg := 2
    var s1 := _next_s(PASSING, 85.0, MAST, 5.0, seg) # a train plus a mast: about 62 ticks of hold
    var sch := _sched([PASSING, MAST], [85.0, s1])
    check(SolvabilityValidator.validate(t, seg, sch).size() > 0, "validator rejects it")
    SolvabilityValidator.repair(t, seg, sch)
    check_eq(SolvabilityValidator.validate(t, seg, sch).size(), 0, "valid after repair")
    check_near(_gap_ticks(sch, 1, seg), 20.0, 1e-6, "separated by the 20 tick thrust minimum")


func test_catch_required_gaps_are_limited_and_gated() -> void:
    var gap_between := 50.0 # ticks: above the catch-required minimum (~34), below the no-catch minimum (~78)
    for case in [[3, 1], [4, 1], [4, 0]]:
        var seg: int = case[0]
        var t2 := Tuning.new()
        t2.tier_b_max_per_segment = case[1]
        var s1 := _next_s(LOW, 85.0, LOW, gap_between, seg)
        var s2 := _next_s(LOW, s1, LOW, gap_between, seg)
        var sch := _sched([LOW, LOW, LOW], [85.0, s1, s2])
        SolvabilityValidator.repair(t2, seg, sch)
        check_eq(SolvabilityValidator.validate(t2, seg, sch).size(), 0, "valid (segment %d, limit %d)" % [seg, case[1]])
        if seg == 4 and case[1] == 1:
            check_eq(sch.tiers[1], 1, "segment 4: the first close pair relies on a catch")
            check_near(sch.s[1], s1, 1e-12, "and is left where it is")
            check_eq(sch.tiers[2], 0, "the second close pair is pushed instead (limit 1)")
        else:
            check_eq(sch.catch_required_count(), 0, "segment %d limit %d: no catch-required gaps" % [seg, case[1]])


func test_validator_reports_each_kind_of_problem() -> void:
    var unsorted := _sched([MAST, MAST], [100.0, 90.0])
    check("out of order" in "\n".join(SolvabilityValidator.validate(t, 0, unsorted)), "unsorted")
    var early := _sched([MAST], [50.0])
    check("before" in "\n".join(SolvabilityValidator.validate(t, 0, early)), "first hazard too early")
    var late := _sched([MAST], [10000.0])
    check("clear" in "\n".join(SolvabilityValidator.validate(t, 0, late)), "last hazard does not clear before arrival")
    var gated := _sched([LOW, LOW], [85.0, _next_s(LOW, 85.0, LOW, 50.0, 2)])
    gated.tiers[1] = 1
    check("catch-required gap before" in "\n".join(SolvabilityValidator.validate(t, 2, gated)), "catch-required before segment 4")
    var wrong_class := _sched([MAST, LOW], [85.0, 200.0])
    wrong_class.tiers[1] = 1
    check("only a jump gap" in "\n".join(SolvabilityValidator.validate(t, 5, wrong_class)), "catch-required after a thrust hazard")
    var many := _sched([LOW, LOW, LOW], [85.0, _next_s(LOW, 85.0, LOW, 50.0, 5), 0.0])
    many.s[2] = _next_s(LOW, many.s[1], LOW, 50.0, 5)
    many.tiers[1] = 1
    many.tiers[2] = 1
    check("limit" in "\n".join(SolvabilityValidator.validate(t, 5, many)), "too many catch-required gaps")
    check_eq(SolvabilityValidator.validate(t, 0, HazardSchedule.new()).size(), 0, "an empty schedule is valid")


func test_fuzzed_schedules_are_repaired_idempotently() -> void:
    var rng := SimRng.new(99, 4)
    var kinds := [MAST, PILLAR, LOW, PASSING]
    for i in 300:
        var seg := rng.next_u31() % 8
        var n := 2 + rng.next_u31() % 14
        var ks: Array = []
        var ps: Array = []
        var pos := rng.range_f(60.0, 95.0)
        for j in n:
            ks.append(kinds[rng.next_u31() % 4])
            ps.append(pos)
            pos += rng.range_f(0.0, 30.0)
        var sch := _sched(ks, ps)
        SolvabilityValidator.repair(t, seg, sch)
        check_eq(SolvabilityValidator.validate(t, seg, sch).size(), 0, "fuzz %d (segment %d) valid after repair: %s" % [i, seg, str(SolvabilityValidator.validate(t, seg, sch))])
        for j in sch.size():
            check(sch.s[j] >= ps[j] - 1e-9, "fuzz %d: hazards are only ever pushed later" % i)
        var again := _sched(sch.kinds, sch.s)
        again.tiers = sch.tiers.duplicate()
        SolvabilityValidator.repair(t, seg, again)
        check(again.s == sch.s and again.tiers == sch.tiers and again.kinds == sch.kinds, "fuzz %d: repair is idempotent" % i)
