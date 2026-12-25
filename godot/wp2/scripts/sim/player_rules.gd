class_name PlayerRules
extends RefCounted
## Thrust, jump, catch and stumble rules. Advances a PlayerState by exactly one
## tick. Pure: no nodes, no input devices, no clock, no randomness.
##
## Order inside one tick (fixed, tested):
##   1. record previous x / y (for the swept collision test in a later package)
##   2. count down stumble and thrust cooldown
##   3. jump press: take off, or catch if airborne at or past catch_min_tick
##   4. vertical advance: parabola arc, landing causes a stumble
##   5. lateral: thrust enter / hold / release / budget expiry
##   6. lateral smoothing toward the target x


## Thrust budget in ticks, latched at press time (not recomputed while held).
static func thrust_budget_ticks(t: Tuning, speed: float) -> int:
    var secs := t.thrust_budget_numerator / maxf(speed, t.thrust_budget_speed_floor) + t.thrust_budget_margin
    secs = clampf(secs, t.thrust_budget_min, t.thrust_budget_max)
    return roundi(secs * float(t.tick_rate))


## Jump height after air_tick ticks: a parabola, so no trigonometry in the simulation.
static func jump_height(t: Tuning, air_tick: int) -> float:
    var u := float(air_tick) / float(t.jump_air_ticks)
    return 4.0 * t.jump_height * u * (1.0 - u)


## Appends SimTypes.EventType ints to out_events.
static func step(
    p: PlayerState,
    input: InputFrame,
    speed: float,
    dying: bool,
    t: Tuning,
    out_events: Array[int]
) -> void:
    p.prev_x = p.x
    p.prev_y = p.y
    p.stumble_ticks = maxi(0, p.stumble_ticks - 1)
    p.cooldown_ticks = maxi(0, p.cooldown_ticks - 1)

    if dying:
        _step_dying(p, t)
        return

    if input.jump_edge:
        _on_jump_press(p, t, out_events)

    if p.air_tick >= 0:
        p.air_tick += 1
        if p.air_tick >= t.jump_air_ticks:
            p.air_tick = -1
            p.y = 0.0
            p.stumble_ticks = t.stumble_ticks
            out_events.append(SimTypes.EventType.STUMBLED)
        else:
            p.y = jump_height(t, p.air_tick)

    _step_lateral(p, input.thrust_held, speed, t, out_events)

    var target := t.lateral_in_x if p.thrust_ticks > 0 else t.lateral_out_x
    p.x += (target - p.x) * t.lateral_k


static func _on_jump_press(p: PlayerState, t: Tuning, out_events: Array[int]) -> void:
    if p.air_tick < 0:
        if p.stumble_ticks == 0:
            p.air_tick = 0
            out_events.append(SimTypes.EventType.JUMPED)
    elif p.air_tick >= t.catch_min_tick:
        # Catch: snap back to the footboard, no stumble.
        p.air_tick = -1
        p.y = 0.0
        out_events.append(SimTypes.EventType.CAUGHT)


static func _step_lateral(
    p: PlayerState, held: bool, speed: float, t: Tuning, out_events: Array[int]
) -> void:
    var can_thrust := held and p.cooldown_ticks == 0 and p.air_tick < 0 and p.stumble_ticks == 0
    if can_thrust:
        if p.thrust_ticks == 0:
            p.thrust_budget_ticks = thrust_budget_ticks(t, speed)
            out_events.append(SimTypes.EventType.THRUST_STARTED)
        p.thrust_ticks += 1
        if p.thrust_ticks > p.thrust_budget_ticks:
            p.thrust_ticks = 0
            p.cooldown_ticks = t.thrust_expiry_cooldown_ticks
            out_events.append(SimTypes.EventType.THRUST_EXPIRED)
    elif p.thrust_ticks > 0:
        p.thrust_ticks = 0
        p.cooldown_ticks = maxi(p.cooldown_ticks, t.thrust_release_cooldown_ticks)
        out_events.append(SimTypes.EventType.THRUST_RELEASED)


static func _step_dying(p: PlayerState, t: Tuning) -> void:
    p.thrust_ticks = 0
    p.y = maxf(t.dying_min_y, p.y - t.dying_fall_speed / float(t.tick_rate))
    p.x += (t.dying_target_x - p.x) * t.dying_lateral_k
