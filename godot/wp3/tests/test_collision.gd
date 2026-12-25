extends BaseTest
## Collision wired into the simulation (RUNNING at 16 m/s, 0.2667 m per tick).

const DZ := 16.0 / 60.0

const MAST := SimTypes.HazardKind.MAST
const PILLAR := SimTypes.HazardKind.PILLAR
const LOW := SimTypes.HazardKind.LOW
const PASSING := SimTypes.HazardKind.PASSING


func _running() -> Simulation:
    var sim := new_sim()
    to_running(sim)
    return sim


## Adds a hazard whose contact with the player begins during step n (1-based), at
## fraction `frac` of that step.
func _place(sim: Simulation, kind: int, n: int, frac: float = 0.5) -> HazardState:
    var d := sim.tuning.hazard_def(kind)
    var reach := d.half_width + sim.tuning.player_half_z
    return sim.add_hazard(kind, -reach - frac * DZ - float(n - 1) * DZ, d.half_width)


## Plays `steps` ticks. Thrust is held for ticks in [thrust_from, thrust_to); a jump
## is pressed on tick jump_at. Returns true if a HIT event happened.
func _play(sim: Simulation, steps: int, thrust_from: int = -1, thrust_to: int = -1, jump_at: int = -1) -> bool:
    var hit := false
    for i in steps:
        sim.step(InputFrame.make(thrust_from <= i and i < thrust_to, i == jump_at))
        if has_event(sim.events, SimTypes.EventType.HIT):
            hit = true
    return hit


func test_idle_player_is_hit_by_a_mast() -> void:
    var sim := _running()
    var h := _place(sim, MAST, 10)
    var hit := _play(sim, 30)
    check(hit, "HIT happened")
    check_eq(sim.run.state, SimTypes.State.DYING, "state is DYING")
    check(h.hit, "the hazard is flagged")


func test_hit_event_identifies_the_hazard() -> void:
    var sim := _running()
    var h := _place(sim, PILLAR, 5)
    var data := {}
    for i in 20:
        sim.step(InputFrame.new())
        for e in sim.events:
            if e["type"] == SimTypes.EventType.HIT:
                data = e
    check_eq(data.get("kind", -1), PILLAR, "event carries the kind")
    check_eq(data.get("id", -1), h.id, "event carries the id")


func test_thrust_dodges_a_mast_and_early_release_does_not() -> void:
    var sim := _running()
    _place(sim, MAST, 10)
    check(not _play(sim, 40, 0, 30), "holding thrust through the contact avoids it")
    check_eq(sim.run.state, SimTypes.State.RUNNING, "still running")
    var sim2 := _running()
    _place(sim2, MAST, 10)
    check(_play(sim2, 40, 0, 5), "releasing thrust before the contact does not")


func test_thrust_latency_is_enforced_by_collision() -> void:
    # Pillar needs 5 ticks of thrust, mast 2 (SolvabilityValidator.thrust_latency_ticks).
    for case in [[PILLAR, 4, true], [PILLAR, 6, false], [MAST, 1, true], [MAST, 3, false]]:
        var sim := _running()
        _place(sim, case[0], case[1])
        var hit := _play(sim, 40, 0, 60)
        check_eq(hit, case[2], "kind %d, contact in step %d" % [case[0], case[1]])


func test_low_barrier_needs_a_jump_not_a_thrust() -> void:
    var sim := _running()
    _place(sim, LOW, 10)
    check(_play(sim, 40, 0, 60), "thrusting does not clear a barrier that touches the wall")
    var sim2 := _running()
    _place(sim2, LOW, 10)
    check(not _play(sim2, 40, -1, -1, 0), "a well timed jump clears it")
    var sim3 := _running()
    _place(sim3, LOW, 10)
    check(_play(sim3, 40, -1, -1, 8), "jumping too late hits it")
    var sim4 := _running()
    _place(sim4, LOW, 45)
    check(_play(sim4, 70, -1, -1, 0), "jumping too early (already landed) hits it")


func test_jump_never_clears_tall_hazards() -> void:
    for kind in [MAST, PILLAR, PASSING]:
        var sim := _running()
        _place(sim, kind, 10)
        check(_play(sim, 100, -1, -1, 0), "jump does not clear kind %d" % kind)


func test_thrust_budget_limits_a_passing_train() -> void:
    # The train is in contact for about 54 ticks; the budget at 16 m/s is 61.
    var sim := _running()
    _place(sim, PASSING, 6)
    check(not _play(sim, 120, 0, 120), "hold from the start clears a train that ends before the budget does")
    var sim2 := _running()
    _place(sim2, PASSING, 20)
    check(_play(sim2, 140, 0, 140), "the same hold runs out while the train is still alongside")


func test_shove_removes_the_threat() -> void:
    var sim := _running()
    sim.add_hazard(MAST, -10.0, 0.14)
    sim.step(InputFrame.make(false, false, true))
    check(not _play(sim, 120), "shoved hazard never hits")
    var sim2 := _running()
    sim2.add_hazard(MAST, -10.0, 0.14)
    check(_play(sim2, 120), "without the shove the same hazard hits")


func test_collision_only_happens_while_running() -> void:
    var sim := new_sim()
    sim.add_hazard(MAST, 0.0, 0.14)
    for i in 5:
        sim.step(InputFrame.new())
    check_eq(sim.run.state, SimTypes.State.DWELL, "no hit while dwelling")
    check(not sim.run.hazards[0].hit, "hazard untouched")


func test_dying_lasts_54_ticks_after_an_in_step_hit() -> void:
    var sim := _running()
    _place(sim, MAST, 3)
    var guard := 0
    while not has_event(sim.events, SimTypes.EventType.HIT) and guard < 20:
        sim.step(InputFrame.new())
        guard += 1
    check_eq(sim.run.state, SimTypes.State.DYING, "hit detected")
    var n := run_until_state(sim, SimTypes.State.ENDED)
    check_eq(n, sim.tuning.dying_ticks, "same 54 ticks as an externally applied hit")
    check_eq(sim.run.result, SimTypes.Result.FELL, "result FELL")


func test_no_tunnelling_in_the_simulation_at_extreme_speed() -> void:
    var t := Tuning.new()
    t.base_speed = 400.0 # 6.7 m per tick, ten times the window
    t.departure_accel = 1.0e9
    var sim := Simulation.new(t)
    sim.start_run(1)
    to_running(sim)
    sim.add_hazard(MAST, -100.0, 0.14)
    var hit := false
    for i in 40:
        sim.step(InputFrame.new())
        hit = hit or has_event(sim.events, SimTypes.EventType.HIT)
    check(hit, "a 400 m/s mast is still caught")


func test_passed_hazards_are_retired() -> void:
    var sim := _running()
    _place(sim, MAST, 10)
    _play(sim, 20, 0, 20)
    check_eq(sim.run.hazards.size(), 1, "still tracked just after passing")
    _play(sim, 120)
    check_eq(sim.run.hazards.size(), 0, "retired once 14 m behind the player")
