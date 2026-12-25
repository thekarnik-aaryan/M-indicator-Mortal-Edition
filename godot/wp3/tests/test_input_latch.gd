extends BaseTest


func _action_event(action: StringName, pressed: bool = true) -> InputEventAction:
    var ev := InputEventAction.new()
    ev.action = action
    ev.pressed = pressed
    return ev


func test_default_actions_are_registered_once() -> void:
    InputLatch.ensure_actions()
    InputLatch.ensure_actions()
    for a in [InputLatch.THRUST, InputLatch.JUMP, InputLatch.SHOVE]:
        check(InputMap.has_action(a), "%s is bound" % a)
        check(InputMap.action_get_events(a).size() >= 2, "%s has keyboard bindings" % a)


func test_press_edges_are_latched_until_the_next_tick() -> void:
    InputLatch.ensure_actions()
    var latch := InputLatch.new()
    latch.on_event(_action_event(InputLatch.JUMP))
    latch.on_event(_action_event(InputLatch.SHOVE))
    var f := latch.consume()
    check(f.jump_edge and f.shove_edge, "both edges reach the next tick")
    check(not f.thrust_held, "thrust was not pressed")
    var f2 := latch.consume()
    check(not f2.jump_edge and not f2.shove_edge, "edges fire once, then clear")


func test_a_thrust_tap_between_ticks_still_holds_for_one_tick() -> void:
    InputLatch.ensure_actions()
    var latch := InputLatch.new()
    latch.on_event(_action_event(InputLatch.THRUST, true))
    latch.on_event(_action_event(InputLatch.THRUST, false))
    check(latch.consume().thrust_held, "a press and release between ticks is not lost")
    check(not latch.consume().thrust_held, "and lasts one tick")


func test_held_thrust_persists_and_releases() -> void:
    var latch := InputLatch.new()
    latch.thrust_held = true
    check(latch.consume().thrust_held and latch.consume().thrust_held, "held across ticks")
    latch.thrust_held = false
    check(not latch.consume().thrust_held, "released")


func test_releases_and_echoes_do_not_create_edges() -> void:
    InputLatch.ensure_actions()
    var latch := InputLatch.new()
    latch.on_event(_action_event(InputLatch.JUMP, false))
    var key := InputEventKey.new()
    key.physical_keycode = KEY_SPACE
    key.pressed = true
    key.echo = true
    latch.on_event(key)
    check(not latch.consume().jump_edge, "no jump from a release or a key echo")
