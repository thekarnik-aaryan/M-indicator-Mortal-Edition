extends BaseTest


func test_legal_transition_table() -> void:
    var S := SimTypes.State
    var legal := [
        [S.DWELL, S.DEPARTING], [S.DEPARTING, S.RUNNING], [S.RUNNING, S.ARRIVING],
        [S.RUNNING, S.DYING], [S.ARRIVING, S.DWELL], [S.ARRIVING, S.ENDED], [S.DYING, S.ENDED],
    ]
    var count := 0
    for from in S.values():
        for to in S.values():
            var expected := [from, to] in legal
            check_eq(Simulation.can_transition(from, to), expected, "transition %d->%d" % [from, to])
            if expected:
                count += 1
    check_eq(count, 7, "exactly seven legal transitions")


func test_initial_state() -> void:
    var sim := new_sim()
    var r := sim.run
    check_eq(r.state, SimTypes.State.DWELL, "starts in DWELL")
    check_eq(r.seg, 0, "segment 0 (Churchgate)")
    check(r.neighbour_present, "neighbour present at start")
    check(r.platform_visible, "platform visible at start")
    check_near(r.platform_z, -1.0, 1e-12, "platform aligned with the doors")
    check_eq(r.result, SimTypes.Result.NONE, "no result yet")


func test_first_segment_exact_tick_counts() -> void:
    var sim := new_sim()
    var t := sim.tuning
    var v := Timeline.segment_speed(t, 0)
    var dep := 0
    while Timeline.departure_speed(t, v, dep) < v:
        dep += 1
    dep += 1  # ticks spent in DEPARTING

    var n := run_until_state(sim, SimTypes.State.DEPARTING)
    check_eq(n, t.dwell_depart_ticks, "DWELL lasts 72 ticks (1.2 s)")
    n = run_until_state(sim, SimTypes.State.RUNNING)
    check_eq(n, dep, "DEPARTING lasts until speed reaches v")
    check_near(sim.run.speed, v, 1e-12, "at full speed when RUNNING starts")
    check_eq(sim.run.run_tick, 0, "run clock starts at 0")
    n = run_until_state(sim, SimTypes.State.ARRIVING)
    check_eq(n, Timeline.arrival_tick(t, v), "RUNNING lasts until the arrival tick")
    check(sim.run.platform_visible, "platform appears when ARRIVING starts")
    n = run_until_state(sim, SimTypes.State.DWELL)
    check_eq(n, t.segment_ticks - Timeline.arrival_tick(t, v), "ARRIVING ends exactly 1800 run ticks after RUNNING began")
    check_eq(sim.run.seg, 1, "now at segment 1 (Marine Lines)")
    check_near(sim.run.platform_z, -1.0, 1e-9, "platform aligned at the stop")
    check_near(sim.run.speed, 0.0, 1e-12, "stopped")


func test_integrated_arrival_matches_closed_form() -> void:
    var sim := new_sim()
    to_running(sim)
    run_until_state(sim, SimTypes.State.ARRIVING)
    var r := sim.run
    var v := Timeline.segment_speed(sim.tuning, r.seg)
    var expected := Timeline.remaining_distance(sim.tuning, v, r.run_tick)
    var travelled := 0.0
    var f := InputFrame.new()
    while r.state == SimTypes.State.ARRIVING:
        sim.step(f)
        travelled += r.speed / float(sim.tuning.tick_rate)
    # r.speed is zeroed on the arrival tick, so add the last tick's distance back.
    travelled += Timeline.speed_at_run_tick(sim.tuning, v, sim.tuning.segment_ticks - 1) / float(sim.tuning.tick_rate)
    check_near(travelled, expected, 1e-9, "distance travelled while ARRIVING equals closed form")


func test_full_line_reaches_dadar() -> void:
    var sim := new_sim()
    var t := sim.tuning
    var expected := 0
    for seg in t.segment_count:
        var v := Timeline.segment_speed(t, seg)
        var dep := 0
        while Timeline.departure_speed(t, v, dep) < v:
            dep += 1
        expected += t.dwell_depart_ticks + dep + 1 + t.segment_ticks
    var n := run_until_state(sim, SimTypes.State.ENDED)
    check_eq(n, expected, "total ticks Churchgate to Dadar")
    check_eq(sim.run.result, SimTypes.Result.WON, "run is won")
    check_eq(sim.run.seg, 8, "Dadar is station index 8")
    check(sim.run.score >= 8.0 * t.arrival_score, "arrival bonuses awarded")
    var tick_before := sim.run.tick
    idle(sim, 3)
    check_eq(sim.run.tick, tick_before, "ENDED is terminal: step is a no-op")


func test_hit_leads_to_dying_then_fell() -> void:
    var sim := new_sim()
    check(not sim.apply_hit(), "hit ignored while DWELL")
    to_running(sim)
    check(sim.apply_hit(), "hit accepted while RUNNING")
    check_eq(sim.run.state, SimTypes.State.DYING, "DYING after hit")
    check(has_event(sim.events, SimTypes.EventType.HIT), "HIT event emitted")
    check(not sim.apply_hit(), "second hit ignored")
    var last_speed := sim.run.speed
    var n := run_until_state(sim, SimTypes.State.ENDED)
    check_eq(n, sim.tuning.dying_ticks, "DYING lasts 54 ticks (0.9 s)")
    check_eq(sim.run.result, SimTypes.Result.FELL, "result is FELL")
    check(sim.run.speed < last_speed, "speed decays while dying")
    check(sim.run.player.y < 0.0, "player falls")


func test_inputs_ignored_outside_running() -> void:
    var sim := new_sim()
    var f := InputFrame.make(true, true, true)
    for i in 10:
        sim.step(f)
    var p := sim.run.player
    check_eq(p.air_tick, -1, "no take-off while DWELL")
    check_eq(p.thrust_ticks, 0, "no thrust while DWELL")
    check_eq(sim.run.shoved_count, 0, "no shove while DWELL")
    check(sim.run.neighbour_present, "neighbour untouched")
    check_near(p.x, sim.tuning.lateral_out_x, 1e-12, "player stays out")
    # And during ARRIVING:
    run_until_state(sim, SimTypes.State.ARRIVING)
    for i in 10:
        sim.step(f)
    check_eq(p.air_tick, -1, "no take-off while ARRIVING")
    check_eq(p.thrust_ticks, 0, "no thrust while ARRIVING")


func test_state_changed_events() -> void:
    var sim := new_sim()
    var seen: Array[int] = []
    var f := InputFrame.new()
    while sim.run.state != SimTypes.State.ARRIVING:
        sim.step(f)
        for e in sim.events:
            if e["type"] == SimTypes.EventType.STATE_CHANGED:
                seen.append(e["to"])
    check_eq(seen, [SimTypes.State.DEPARTING, SimTypes.State.RUNNING, SimTypes.State.ARRIVING], "transition event order")
