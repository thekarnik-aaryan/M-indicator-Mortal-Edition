extends BaseTest

var t := Tuning.new()


func _p() -> PlayerState:
    return PlayerState.new(t)


func _step(p: PlayerState, held: bool, jump: bool = false, speed: float = 16.0) -> Array[int]:
    var ev: Array[int] = []
    PlayerRules.step(p, InputFrame.make(held, jump), speed, false, t, ev)
    return ev


func test_budget_formula() -> void:
    check_eq(PlayerRules.thrust_budget_ticks(t, 16.0), 61, "budget at 16 m/s (1.0125 s)")
    check_eq(PlayerRules.thrust_budget_ticks(t, 24.4), 42, "budget at 24.4 m/s")
    check_eq(PlayerRules.thrust_budget_ticks(t, 30.0), 35, "budget at 30 m/s")
    check_eq(PlayerRules.thrust_budget_ticks(t, 31.8), 34, "budget at Fast Local's provisional maximum 31.8 m/s")
    check_eq(PlayerRules.thrust_budget_ticks(t, 12.0), 66, "upper clamp 1.10 s")
    check_eq(PlayerRules.thrust_budget_ticks(t, 5.0), 66, "speed floor of 12 m/s")
    check_eq(PlayerRules.thrust_budget_ticks(t, 100.0), 27, "lower clamp 0.45 s")


func test_budget_clears_passing_train_with_slack() -> void:
    # Passing train danger window is 2 * (7.0 + 0.20) = 14.4 m; thrust latency is 1 tick.
    var min_slack := 1.0
    var v := 16.0
    while v <= 31.8 + 1e-9:
        var budget := float(PlayerRules.thrust_budget_ticks(t, v)) / float(t.tick_rate)
        var needed := 1.0 / float(t.tick_rate) + 14.4 / v
        min_slack = minf(min_slack, budget - needed)
        v += 0.1
    check(min_slack >= 0.07, "timing slack >= 0.07 s through the provisional 31.8 m/s maximum (min %.4f s)" % min_slack)


func test_press_budget_expiry_and_cooldown() -> void:
    var p := _p()
    var ev := _step(p, true)
    check_eq(p.lateral_state(), SimTypes.Lateral.IN, "IN on first tick")
    check_eq(p.thrust_budget_ticks, 61, "budget latched")
    check(SimTypes.EventType.THRUST_STARTED in ev, "THRUST_STARTED")
    for i in 60:
        _step(p, true)
    check_eq(p.thrust_ticks, 61, "IN for exactly the budget")
    ev = _step(p, true)
    check(SimTypes.EventType.THRUST_EXPIRED in ev, "expires on tick budget+1")
    check_eq(p.lateral_state(), SimTypes.Lateral.COOLDOWN, "COOLDOWN after expiry")
    check_eq(p.cooldown_ticks, 36, "0.6 s expiry cooldown")
    for i in 35:
        _step(p, true)
        check_eq(p.lateral_state(), SimTypes.Lateral.COOLDOWN, "still locked out (held)")
    _step(p, true)
    check_eq(p.lateral_state(), SimTypes.Lateral.IN, "re-enters on the 36th tick after expiry")


func test_release_lockout_is_six_ticks() -> void:
    var p := _p()
    for i in 3:
        _step(p, true)
    var ev := _step(p, false)
    check(SimTypes.EventType.THRUST_RELEASED in ev, "THRUST_RELEASED")
    check_eq(p.cooldown_ticks, 6, "0.1 s release lockout")
    check_eq(p.lateral_state(), SimTypes.Lateral.COOLDOWN, "COOLDOWN after release")
    for i in 5:
        _step(p, true)
        check(p.lateral_state() != SimTypes.Lateral.IN, "blocked during lockout")
    _step(p, true)
    check_eq(p.lateral_state(), SimTypes.Lateral.IN, "allowed on the 6th tick after release")


func test_ticks_to_safe_position() -> void:
    # Latency to clear each hazard's inner x-edge minus the 0.15 m hurtbox half-width.
    var p := _p()
    _step(p, true)
    check(p.x < 2.0, "passing train (x < 2.00) cleared after 1 tick")
    check(p.x >= 1.92, "mast (x < 1.92) not yet cleared after 1 tick")
    _step(p, true)
    check(p.x < 1.92, "mast cleared after 2 ticks")
    check(p.x >= 1.75, "pillar (x < 1.75) not yet cleared after 2 ticks")
    _step(p, true)
    _step(p, true)
    check(p.x >= 1.75, "pillar not yet cleared after 4 ticks")
    _step(p, true)
    check(p.x < 1.75, "pillar cleared after 5 ticks")


func test_budget_is_latched_at_press() -> void:
    var p := _p()
    _step(p, true, false, 16.0)
    for i in 10:
        _step(p, true, false, 30.0)
    check_eq(p.thrust_budget_ticks, 61, "speed change mid-hold does not change the budget")
    for i in 50:
        _step(p, true, false, 30.0)
    check_eq(p.thrust_ticks, 61, "still IN at tick 61")
    var ev := _step(p, true, false, 30.0)
    check(SimTypes.EventType.THRUST_EXPIRED in ev, "expires at the latched budget")


func test_thrust_blocked_in_air_and_while_stumbling() -> void:
    var p := _p()
    _step(p, false, true)
    for i in 10:
        _step(p, true)
        check_eq(p.thrust_ticks, 0, "no thrust while airborne")
    while p.air_tick >= 0:
        _step(p, true)
    check_eq(p.stumble_ticks, 30, "landed into a 30 tick stumble")
    for i in 29:
        _step(p, true)
        check_eq(p.thrust_ticks, 0, "no thrust while stumbling")
    _step(p, true)
    check_eq(p.lateral_state(), SimTypes.Lateral.IN, "thrust allowed 30 ticks after landing")


func test_jump_press_while_thrusting_forces_release() -> void:
    var p := _p()
    for i in 3:
        _step(p, true)
    var ev := _step(p, true, true)
    check_eq(p.thrust_ticks, 0, "thrust released by the jump")
    check(p.air_tick >= 0, "airborne")
    check(SimTypes.EventType.THRUST_RELEASED in ev, "THRUST_RELEASED emitted")
    check_eq(p.cooldown_ticks, 6, "release lockout applies")


func test_dying_player_cannot_thrust() -> void:
    var p := _p()
    _step(p, true)
    var ev: Array[int] = []
    PlayerRules.step(p, InputFrame.make(true, false), 16.0, true, t, ev)
    check_eq(p.thrust_ticks, 0, "thrust cleared when dying")
    check(p.y < 0.0, "falls")
    check(p.x > 1.65, "drifts outward")


func test_player_continues_through_arrival() -> void:
    # A jump started just before ARRIVING keeps resolving (inputs are ignored, physics is not).
    var sim := new_sim()
    to_running(sim)
    var v := Timeline.segment_speed(sim.tuning, 0)
    var arr := Timeline.arrival_tick(sim.tuning, v)
    while sim.run.run_tick < arr - 5:
        sim.step(InputFrame.new())
    sim.step(InputFrame.make(false, true))
    run_until_state(sim, SimTypes.State.ARRIVING)
    check(sim.run.player.air_tick >= 0, "still airborne when ARRIVING starts")
    idle(sim, 60)
    check_eq(sim.run.player.air_tick, -1, "landed during ARRIVING")
