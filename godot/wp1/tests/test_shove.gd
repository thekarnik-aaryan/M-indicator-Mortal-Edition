extends BaseTest


func _running_sim() -> Simulation:
    var sim := new_sim()
    to_running(sim)
    return sim


func _dz(sim: Simulation) -> float:
    return Timeline.segment_speed(sim.tuning, 0) / float(sim.tuning.tick_rate)


## Adds a hazard whose leading edge will be exactly `edge` after the next tick's advance.
func _hazard_with_edge(sim: Simulation, kind: int, hw: float, edge: float) -> HazardState:
    return sim.add_hazard(kind, edge - hw - _dz(sim), hw)


func test_shove_picks_nearest_non_passing_hazard() -> void:
    var sim := _running_sim()
    var mast := _hazard_with_edge(sim, SimTypes.HazardKind.MAST, 0.14, -19.6)
    var pillar := _hazard_with_edge(sim, SimTypes.HazardKind.PILLAR, 0.45, -9.3)
    var passing := _hazard_with_edge(sim, SimTypes.HazardKind.PASSING, 7.0, -0.7)
    var low := _hazard_with_edge(sim, SimTypes.HazardKind.LOW, 0.7, -39.0)
    var score_before := sim.run.score
    sim.step(InputFrame.make(false, false, true))
    check_eq(sim.run.hazards.size(), 3, "one hazard removed")
    check(not (pillar in sim.run.hazards), "nearest eligible hazard (pillar) removed")
    check(mast in sim.run.hazards and passing in sim.run.hazards and low in sim.run.hazards, "others untouched")
    check(not sim.run.neighbour_present, "neighbour is gone")
    check_eq(sim.run.shoved_count, 1, "shoved count")
    check_near(sim.run.score, score_before + _dz(sim) * sim.tuning.score_per_metre + sim.tuning.shove_score, 1e-9, "+5 score")
    var found := false
    for e in sim.events:
        if e["type"] == SimTypes.EventType.SHOVED:
            found = true
            check_eq(e["kind"], SimTypes.HazardKind.PILLAR, "event carries hazard kind")
    check(found, "SHOVED event")


func test_passing_train_is_never_shoved() -> void:
    var sim := _running_sim()
    _hazard_with_edge(sim, SimTypes.HazardKind.PASSING, 7.0, -5.0)
    sim.step(InputFrame.make(false, false, true))
    check(has_event(sim.events, SimTypes.EventType.SHOVE_NO_TARGET), "no target")
    check(sim.run.neighbour_present, "neighbour kept")
    check_eq(sim.run.hazards.size(), 1, "train untouched")


func test_shove_range_boundaries() -> void:
    # [edge, should_shove]; window is (-30, -0.2) exclusive.
    var cases := [[-29.9, true], [-30.1, false], [-0.25, true], [-0.15, false]]
    for c in cases:
        var sim := _running_sim()
        _hazard_with_edge(sim, SimTypes.HazardKind.MAST, 0.14, c[0])
        sim.step(InputFrame.make(false, false, true))
        var shoved := has_event(sim.events, SimTypes.EventType.SHOVED)
        check_eq(shoved, c[1], "edge %.2f m" % c[0])
        if not c[1]:
            check(has_event(sim.events, SimTypes.EventType.SHOVE_NO_TARGET), "SHOVE_NO_TARGET at edge %.2f" % c[0])


func test_second_shove_needs_the_neighbour_back() -> void:
    var sim := _running_sim()
    _hazard_with_edge(sim, SimTypes.HazardKind.MAST, 0.14, -10.0)
    sim.step(InputFrame.make(false, false, true))
    _hazard_with_edge(sim, SimTypes.HazardKind.MAST, 0.14, -10.0)
    sim.step(InputFrame.make(false, false, true))
    check(has_event(sim.events, SimTypes.EventType.SHOVE_NO_NEIGHBOUR), "SHOVE_NO_NEIGHBOUR")
    check_eq(sim.run.hazards.size(), 1, "second hazard stays")
    check_eq(sim.run.shoved_count, 1, "still one shove")


func test_neighbour_reboards_at_dwell_tick_36() -> void:
    var sim := _running_sim()
    _hazard_with_edge(sim, SimTypes.HazardKind.PILLAR, 0.45, -12.0)
    sim.step(InputFrame.make(false, false, true))
    check(not sim.run.neighbour_present, "gone after shove")
    run_until_state(sim, SimTypes.State.DWELL)
    check_eq(sim.run.seg, 1, "arrived at the next station")
    check(not sim.run.neighbour_present, "still gone on arrival")
    idle(sim, 35)
    check(not sim.run.neighbour_present, "not yet at dwell tick 35")
    idle(sim, 1)
    check(sim.run.neighbour_present, "boards at dwell tick 36")
    check(has_event(sim.events, SimTypes.EventType.NEIGHBOUR_BOARDED), "NEIGHBOUR_BOARDED event")


func test_shove_ignored_outside_running() -> void:
    var sim := new_sim()
    sim.add_hazard(SimTypes.HazardKind.MAST, -10.0, 0.14)
    sim.step(InputFrame.make(false, false, true))
    check(not has_event(sim.events, SimTypes.EventType.SHOVED), "no shove in DWELL")
    check(not has_event(sim.events, SimTypes.EventType.SHOVE_NO_TARGET), "no shove attempt reported in DWELL")
    check(sim.run.neighbour_present, "neighbour untouched")


func test_hazards_advance_with_speed() -> void:
    var sim := _running_sim()
    var h := sim.add_hazard(SimTypes.HazardKind.MAST, -50.0, 0.14)
    idle(sim, 10)
    check_near(h.z, -50.0 + 10.0 * _dz(sim), 1e-9, "10 ticks at 16 m/s")
