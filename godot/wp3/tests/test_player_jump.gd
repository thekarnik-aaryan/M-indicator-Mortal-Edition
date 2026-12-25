extends BaseTest

var t := Tuning.new()


func _p() -> PlayerState:
    return PlayerState.new(t)


func _step(p: PlayerState, held: bool, jump: bool = false) -> Array[int]:
    var ev: Array[int] = []
    PlayerRules.step(p, InputFrame.make(held, jump), 16.0, false, t, ev)
    return ev


func test_arc_numbers() -> void:
    var p := _p()
    var ev := _step(p, false, true)
    check(SimTypes.EventType.JUMPED in ev, "JUMPED")
    var ys := {}
    ys[p.air_tick] = p.y
    while true:
        ev = _step(p, false)
        if SimTypes.EventType.STUMBLED in ev:
            break
        ys[p.air_tick] = p.y
    check_eq(ys.size(), 41, "air ticks 1..41 are in the air, 42 lands")
    check_near(ys[21], 1.5, 1e-12, "peak is 1.5 m at air tick 21")
    var above := 0
    for k in ys:
        if ys[k] > 0.6:
            above += 1
    check_eq(above, 33, "33 ticks above 0.6 m (0.55 s), enough to clear a 0.6 m barrier")
    check_eq(p.air_tick, -1, "grounded after landing")
    check_near(p.y, 0.0, 1e-12, "y back to 0")
    check_eq(p.stumble_ticks, 30, "30 tick stumble")


func test_catch_window_starts_at_air_tick_26() -> void:
    var p := _p()
    _step(p, false, true)
    for i in 24:
        _step(p, false)
    check_eq(p.air_tick, 25, "setup: air tick 25")
    var ev := _step(p, false, true)
    check(not (SimTypes.EventType.CAUGHT in ev), "press at air tick 25 is not a catch")
    check_eq(p.air_tick, 26, "still airborne")

    var q := _p()
    _step(q, false, true)
    for i in 25:
        _step(q, false)
    check_eq(q.air_tick, 26, "setup: air tick 26")
    ev = _step(q, false, true)
    check(SimTypes.EventType.CAUGHT in ev, "press at air tick 26 is a catch")
    check_eq(q.air_tick, -1, "back on the footboard")
    check_near(q.y, 0.0, 1e-12, "snapped to ground")
    check_eq(q.stumble_ticks, 0, "no stumble after a catch")
    ev = _step(q, false, true)
    check(SimTypes.EventType.JUMPED in ev, "can jump again on the next tick")


func test_early_presses_are_ignored() -> void:
    for k in range(1, 26):
        var p := _p()
        _step(p, false, true)
        for i in k - 1:
            _step(p, false)
        check_eq(p.air_tick, k, "setup air tick %d" % k)
        var ev := _step(p, false, true)
        check(not (SimTypes.EventType.CAUGHT in ev), "no catch at air tick %d" % k)
        check_eq(p.air_tick, k + 1, "arc undisturbed at air tick %d" % k)


func test_landing_stumble_blocks_jump_for_30_ticks() -> void:
    var p := _p()
    _step(p, false, true)
    while p.air_tick >= 0:
        _step(p, false)
    check_eq(p.stumble_ticks, 30, "stumble starts on the landing tick")
    for i in 29:
        var ev := _step(p, false, true)
        check(not (SimTypes.EventType.JUMPED in ev), "jump blocked while stumbling")
        check_eq(p.air_tick, -1, "still grounded")
    var ev2 := _step(p, false, true)
    check(SimTypes.EventType.JUMPED in ev2, "jump allowed 30 ticks after landing")


func test_cannot_jump_again_while_airborne_before_catch_window() -> void:
    var p := _p()
    _step(p, false, true)
    var before := p.air_tick
    var ev := _step(p, false, true)
    check(not (SimTypes.EventType.JUMPED in ev), "no double jump")
    check_eq(p.air_tick, before + 1, "arc continues")
