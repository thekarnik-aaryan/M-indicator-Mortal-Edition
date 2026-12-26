extends BaseTest

const FAST := SimTypes.Service.FAST_LOCAL
const SLOW := SimTypes.Service.SLOW_LOCAL
const FAST_STOPS := [0, 4, 8]


func test_speed_progression_uses_owner_supplied_mps_increments() -> void:
    var t := Tuning.new()
    var expected_slow := [17.20, 18.55, 20.05, 21.70, 23.50, 25.45, 27.55, 29.80]
    var expected_fast := [17.45, 19.05, 20.80, 22.70, 24.75, 26.95, 29.30, 31.80]
    for seg in t.segment_count:
        var slow_speed := Timeline.segment_speed(t, seg, SLOW)
        var fast_speed := Timeline.segment_speed(t, seg, FAST)
        check_near(slow_speed, expected_slow[seg], 1e-9, "Slow Local segment %d m/s" % seg)
        check_near(fast_speed, expected_fast[seg], 1e-9, "Fast Local segment %d m/s" % seg)
        check(fast_speed > slow_speed, "Fast Local is faster on segment %d" % seg)
        if seg == 0:
            check_near(slow_speed - t.base_speed, t.slow_speed_increments_mps[0], 1e-9, "Slow Local first-step increment")
            check_near(fast_speed - t.base_speed, t.fast_speed_increments_mps[0], 1e-9, "Fast Local first-step increment")
        else:
            check_near(slow_speed - Timeline.segment_speed(t, seg - 1, SLOW), t.slow_speed_increments_mps[seg], 1e-9, "Slow Local progression increment on segment %d" % seg)
            check_near(fast_speed - Timeline.segment_speed(t, seg - 1, FAST), t.fast_speed_increments_mps[seg], 1e-9, "Fast Local progression increment on segment %d" % seg)


def test_progression_tables_keep_future_values_for_route_expansion() -> void:
    var t := Tuning.new()
    check_eq(t.slow_speed_increments_mps.size(), 11, "11 provisional Slow Local progression entries retained")
    check_eq(t.fast_speed_increments_mps.size(), 11, "11 provisional Fast Local progression entries retained")
    for i in 11:
        check_near(t.fast_speed_increments_mps[i] - t.slow_speed_increments_mps[i], 0.25, 1e-9, "service increment difference at step %d" % i)


func test_fast_local_stops_only_at_approved_stations() -> void:
    for station in 9:
        check_eq(Timeline.station_is_stop(FAST, station), station in FAST_STOPS, "station %d stop pattern" % station)
        check(Timeline.station_is_stop(SLOW, station), "Slow Local still stops at station %d" % station)


func test_non_stop_segment_has_constant_speed_and_no_braking() -> void:
    var t := Tuning.new()
    var v := Timeline.segment_speed(t, 0, FAST)
    check_near(Timeline.speed_at_run_tick(t, v, t.segment_ticks - 1, false), v, 1e-12, "last tick before passed station remains at cruise speed")
    check_eq(Timeline.pass_platform_appear_tick(t, v), 1555, "platform appears about 71 m before the pass-through station at 17.45 m/s")


func test_passed_station_platform_scrolls_by_without_stopping_the_train() -> void:
    var t := Tuning.new()
    t.generate_hazards = false
    var sim := Simulation.new(t)
    sim.start_run(44, FAST)
    to_running(sim)

    var appear_tick := Timeline.pass_platform_appear_tick(t, Timeline.segment_speed(t, 0, FAST))
    while sim.run.run_tick < appear_tick:
        sim.step(InputFrame.new())
    sim.step(InputFrame.new())
    check(sim.run.platform_visible, "the skipped station platform becomes visible ahead")
    check_eq(sim.run.state, SimTypes.State.RUNNING, "showing a passed platform does not enter ARRIVING")

    while sim.run.seg == 0 and sim.run.state == SimTypes.State.RUNNING:
        sim.step(InputFrame.new())
    check_eq(sim.run.seg, 1, "the simulation advances past Marine Lines")
    check_eq(sim.run.state, SimTypes.State.RUNNING, "the train does not stop at Marine Lines")
    check(sim.run.platform_visible, "the platform continues scrolling past the player")


func test_fast_local_passes_intermediate_stations_without_dwell() -> void:
    var t := Tuning.new()
    t.generate_hazards = false
    var sim := Simulation.new(t)
    sim.start_run(42, FAST)
    to_running(sim)
    var passed: Array[int] = []
    var max_ticks := 30000
    var ticks := 0
    while not (sim.run.seg == 4 and sim.run.state == SimTypes.State.DWELL) and sim.run.state != SimTypes.State.ENDED and ticks < max_ticks:
        sim.step(InputFrame.new())
        for e in sim.events:
            if e["type"] == SimTypes.EventType.ARRIVED and not e.get("stopped", true):
                passed.append(e["station_index"])
        ticks += 1
    check_eq(passed, [1, 2, 3], "Marine Lines, Charni Road and Grant Road are passed without stopping")
    check_eq(sim.run.seg, 4, "next segment begins at Mumbai Central")
    check_eq(sim.run.state, SimTypes.State.DWELL, "train stops at Mumbai Central")


func test_fast_local_finishes_at_dadar_and_does_not_stop_at_passed_stations() -> void:
    var t := Tuning.new()
    t.generate_hazards = false
    var sim := Simulation.new(t)
    sim.start_run(43, FAST)
    var passed: Array[int] = []
    var stopped: Array[int] = [0]
    var ticks := 0
    while sim.run.state != SimTypes.State.ENDED and ticks < 40000:
        sim.step(InputFrame.new())
        for e in sim.events:
            if e["type"] == SimTypes.EventType.ARRIVED:
                if e.get("stopped", false):
                    stopped.append(e["station_index"])
                else:
                    passed.append(e["station_index"])
        ticks += 1
    check_eq(sim.run.result, SimTypes.Result.WON, "Fast Local completes the route")
    check_eq(passed, [1, 2, 3, 5, 6, 7], "all non-stop stations are passed")
    check_eq(stopped, [0, 4, 8], "Fast Local stops at Churchgate, Mumbai Central and Dadar")


func test_fast_local_hazard_schedules_validate_for_all_segments() -> void:
    var t := Tuning.new()
    t.generate_hazards = true
    for seed in range(1, 25):
        for seg in t.segment_count:
            var sch := HazardGenerator.build(t, seed, seg, FAST)
            var errors := SolvabilityValidator.validate(t, seg, sch, FAST)
            check_eq(errors.size(), 0, "Fast Local seed %d segment %d validates: %s" % [seed, seg, str(errors)])


func test_fast_local_perfect_bot_survives_generated_schedules() -> void:
    for seed in range(1, 9):
        var result := BotRunner.play(BotRunner.make_sim(seed, 1, FAST), PerfectBot.new())
        check(result["won"], "Fast Local seed %d completes (died segment %d, hazard %d)" % [seed, result["died_seg"], result["hit_kind"]])
