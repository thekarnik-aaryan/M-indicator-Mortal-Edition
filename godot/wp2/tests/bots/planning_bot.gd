class_name PlanningBot
extends BotBase
## Full-information bot that plays the schedule with just-in-time actions.
##
## Reaction model (the "human slack" the validator budgets for): after finishing
## an action (thrust released or expired, jump landed or caught) the bot waits
## reaction_ticks before STARTING another one. Individual actions are timed to
## the tick. Continuing a thrust hold costs no reaction.
##
## Timing rule. A hazard's contact begins during step n_c (1-based). The player
## must be safe at the start of that step, so thrust is pressed once
## (n_c - 1) <= latency + cushion, and a jump once (n_c - 1) <= n_up + cushion.

var reaction_ticks: int = 10
var use_catch: bool = false
var thrust_cushion: int = 1
var jump_cushion: int = 1

var _free_at: int = 0
var _was_thrusting: bool = false
var _was_airborne: bool = false


func decide(run: RunState, t: Tuning) -> InputFrame:
    var p := run.player
    var thrusting := p.thrust_ticks > 0
    var airborne := p.air_tick >= 0
    if _was_thrusting and not thrusting:
        _free_at = run.tick + reaction_ticks
    if _was_airborne and not airborne:
        _free_at = run.tick + maxi(0, p.stumble_ticks - 1) + reaction_ticks
    _was_thrusting = thrusting
    _was_airborne = airborne

    if run.state != SimTypes.State.RUNNING or run.speed <= 0.0:
        return InputFrame.new()

    var dz := run.speed / float(t.tick_rate)
    var want_thrust := false
    var merge_hold := false
    var need_jump := false
    var catch_blocked := false
    for h in run.hazards:
        if h.hit:
            continue
        var def := t.hazard_def(h.kind)
        var reach := h.half_width + t.player_half_z
        if h.z >= reach:
            continue # window over
        var d := -reach - h.z
        var n_c := 0 if d <= 0.0 else ceili(d / dz)
        if def.dodge == HazardDef.Dodge.THRUST:
            var latency := SolvabilityValidator.thrust_latency_ticks(t, def)
            if n_c - 1 <= latency + thrust_cushion:
                want_thrust = true
            elif n_c - 1 <= t.thrust_release_cooldown_ticks + latency + thrust_cushion + 1:
                merge_hold = true # releasing now would hit the re-press lockout
        else:
            if n_c - 1 <= SolvabilityValidator.jump_window(t, def).x + jump_cushion:
                need_jump = true
            if h.z < reach and h.z + dz > -reach:
                catch_blocked = true # a catch now would drop the player onto the barrier

    var hold := false
    if want_thrust:
        hold = thrusting or run.tick >= _free_at
    elif merge_hold and thrusting:
        hold = true

    var jump := false
    if need_jump and run.tick >= _free_at and p.air_tick < 0 and p.stumble_ticks <= 1:
        jump = true
    elif use_catch and airborne and p.air_tick >= t.catch_min_tick and not catch_blocked:
        jump = true
    return InputFrame.make(hold, jump)
