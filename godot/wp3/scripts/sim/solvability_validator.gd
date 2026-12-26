class_name SolvabilityValidator
extends RefCounted
## Guarantees a generated hazard schedule can be survived (spec Sec 5).
##
## Model. Within RUNNING the speed is constant, so a hazard's danger window is an
## interval on the track: centre s, reach = half_width + player_half_z. All gaps
## below are measured edge to edge between consecutive windows, in ticks.
##
## Action classes: THRUST (mast, pillar, passing train: hold thrust across the
## window) and JUMP (low barrier: be above its top across the window).
##
## Tier 0 gaps are solvable WITHOUT ever catching the rail. Tier 1 gaps are only
## solvable with a catch (allowed from tier_b_from_segment, at most
## tier_b_max_per_segment per segment). Shove is never assumed (the neighbour may
## be gone), so every schedule is solvable by thrust and jump alone.
##
## All timing constants are derived from Tuning and the player rules, not typed
## in, so retuning cannot silently desynchronise the validator.

const EPS := 1e-9


static func reach_m(t: Tuning, def: HazardDef) -> float:
    return def.half_width + t.player_half_z


## Take-off to window geometry for a JUMP hazard. x = first air tick whose height
## clears the hazard top (the jump must be that many ticks old when the window
## starts); y = last air tick still clearing it (the window must end by then).
static func jump_window(t: Tuning, def: HazardDef) -> Vector2i:
    var clearance := def.y1 - t.footboard_y
    var n_up := -1
    var n_down := -1
    for k in range(1, t.jump_air_ticks):
        if PlayerRules.jump_height(t, k) > clearance:
            if n_up < 0:
                n_up = k
            n_down = k
    return Vector2i(n_up, n_down)


## Ticks of thrust needed before the player's hurtbox is clear of a THRUST hazard.
static func thrust_latency_ticks(t: Tuning, def: HazardDef) -> int:
    var x := t.lateral_out_x
    var n := 0
    while x + t.player_half_x >= def.x0 and n < 120:
        x += (t.lateral_in_x - x) * t.lateral_k
        n += 1
    return n


## Ticks from a jump press until the next action is possible if the rail is NOT
## caught: the landing tick is air tick (jump_air_ticks), then a stumble.
static func no_catch_recovery_ticks(t: Tuning) -> int:
    return t.jump_air_ticks - 1 + t.stumble_ticks


## Ticks from a jump press until the next action is possible with an immediate
## catch: thrust can start on the catch tick; a new jump needs the next tick.
static func catch_recovery_ticks(t: Tuning, next_def: HazardDef) -> int:
    if next_def.dodge == HazardDef.Dodge.THRUST:
        return t.catch_min_tick
    return t.catch_min_tick + 1


## Minimum edge-to-edge gap (ticks) between two consecutive hazards' windows.
## tier 0: no catch needed; tier 1: catch required (only meaningful when prev is JUMP).
static func required_gap_ticks(t: Tuning, prev: HazardDef, next: HazardDef, v: float, tier: int) -> float:
    var dz := v / float(t.tick_rate)
    var slack := float(t.solve_slack_ticks)
    if prev.dodge == HazardDef.Dodge.THRUST:
        if next.dodge == HazardDef.Dodge.THRUST:
            # Separate holds: release lockout + latency of the next hold + slack.
            return float(t.thrust_release_cooldown_ticks + thrust_latency_ticks(t, next)) + slack
        # Thrust then jump: the jump must start n_up ticks before its window.
        return float(jump_window(t, next).x) + slack
    var recover := float(no_catch_recovery_ticks(t)) if tier == 0 else float(catch_recovery_ticks(t, next))
    var lead_next := float(thrust_latency_ticks(t, next)) if next.dodge == HazardDef.Dodge.THRUST else float(jump_window(t, next).x)
    var n_up_prev := float(jump_window(t, prev).x)
    var win_prev := 2.0 * reach_m(t, prev) / dz
    # Latest take-off is n_up_prev ticks before the window; recovery follows it.
    return recover - n_up_prev + lead_next + slack - win_prev


## True if hazards first..last (all THRUST class) can be covered by one continuous
## hold that fits the latched thrust budget with the configured margin.
static func merge_ok(t: Tuning, sch: HazardSchedule, first: int, last: int, v: float) -> bool:
    var dz := v / float(t.tick_rate)
    var fd := t.hazard_def(sch.kinds[first])
    var ld := t.hazard_def(sch.kinds[last])
    var span_m := (sch.s[last] + reach_m(t, ld)) - (sch.s[first] - reach_m(t, fd))
    var hold := float(thrust_latency_ticks(t, fd)) + span_m / dz
    return hold <= float(PlayerRules.thrust_budget_ticks(t, v) - t.solve_merge_margin_ticks) + EPS


## Distance travelled when ARRIVING begins (RUNNING speed is constant until then).
static func arrival_distance(t: Tuning, v: float, stop_at_end: bool = true) -> float:
    if not stop_at_end:
        return Timeline.segment_distance(t, v)
    return v * float(Timeline.arrival_tick(t, v)) / float(t.tick_rate)


static func _gap_ticks(t: Tuning, sch: HazardSchedule, i: int, dz: float) -> float:
    var pd := t.hazard_def(sch.kinds[i - 1])
    var nd := t.hazard_def(sch.kinds[i])
    return ((sch.s[i] - reach_m(t, nd)) - (sch.s[i - 1] + reach_m(t, pd))) / dz


## Repairs a raw schedule in place: enforces the first-hazard position, pushes
## hazards (and everything after them) later until every pair is solvable, allows
## a limited number of catch-required gaps, and drops trailing hazards that would
## not clear the player before ARRIVING. Deterministic; never re-rolls or reorders.
static func repair(
    t: Tuning, seg: int, sch: HazardSchedule, service: int = SimTypes.Service.SLOW_LOCAL
) -> void:
    var n := sch.size()
    if n == 0:
        return
    var v := Timeline.segment_speed(t, seg, service)
    var dz := v / float(t.tick_rate)
    if sch.s[0] < t.hazard_first_s:
        sch.shift_from(0, t.hazard_first_s - sch.s[0])
    sch.tiers[0] = 0
    var tier_b_used := 0
    var group_first := 0
    for i in range(1, n):
        var pd := t.hazard_def(sch.kinds[i - 1])
        var nd := t.hazard_def(sch.kinds[i])
        var gap := _gap_ticks(t, sch, i, dz)
        var need := required_gap_ticks(t, pd, nd, v, 0)
        var deficit := 0.0
        var tier := 0
        if pd.dodge == HazardDef.Dodge.THRUST and nd.dodge == HazardDef.Dodge.THRUST:
            if gap >= need - EPS:
                group_first = i
            elif merge_ok(t, sch, group_first, i, v):
                pass # one continuous hold covers both
            else:
                deficit = need - gap
                group_first = i
        else:
            if gap < need - EPS:
                var accepted := false
                if pd.dodge == HazardDef.Dodge.JUMP and seg >= t.tier_b_from_segment and tier_b_used < t.tier_b_max_per_segment:
                    if gap >= required_gap_ticks(t, pd, nd, v, 1) - EPS:
                        accepted = true
                        tier = 1
                        tier_b_used += 1
                if not accepted:
                    deficit = need - gap
            if nd.dodge == HazardDef.Dodge.THRUST:
                group_first = i
        if deficit > 0.0:
            sch.shift_from(i, deficit * dz)
        sch.tiers[i] = tier
    var d_arr := arrival_distance(t, v, Timeline.segment_stops_at_end(service, seg))
    while sch.size() > 0:
        var last := sch.size() - 1
        var d := t.hazard_def(sch.kinds[last])
        if sch.s[last] + reach_m(t, d) + t.hazard_clear_margin_m <= d_arr + EPS:
            break
        sch.pop_last()


## Independent re-check of a finished schedule. Empty result means valid.
static func validate(
    t: Tuning, seg: int, sch: HazardSchedule, service: int = SimTypes.Service.SLOW_LOCAL
) -> PackedStringArray:
    var problems := PackedStringArray()
    var n := sch.size()
    if n == 0:
        return problems
    var v := Timeline.segment_speed(t, seg, service)
    var dz := v / float(t.tick_rate)
    if sch.s[0] < t.hazard_first_s - EPS:
        problems.append("first hazard at %.2f m, before %.2f m" % [sch.s[0], t.hazard_first_s])
    var tier_b := 0
    var group_first := 0
    for i in range(1, n):
        if sch.s[i] < sch.s[i - 1]:
            problems.append("hazard %d is out of order" % i)
        var pd := t.hazard_def(sch.kinds[i - 1])
        var nd := t.hazard_def(sch.kinds[i])
        var gap := _gap_ticks(t, sch, i, dz)
        if sch.tiers[i] == 1:
            tier_b += 1
            if pd.dodge != HazardDef.Dodge.JUMP:
                problems.append("hazard %d: only a jump gap can be catch-required" % i)
            if seg < t.tier_b_from_segment:
                problems.append("hazard %d: catch-required gap before segment %d" % [i, t.tier_b_from_segment])
            if gap < required_gap_ticks(t, pd, nd, v, 1) - EPS:
                problems.append("hazard %d: gap %.1f ticks is below even the catch-required minimum" % [i, gap])
            if nd.dodge == HazardDef.Dodge.THRUST:
                group_first = i # a jump precedes it, so a new thrust hold starts here
        else:
            var need := required_gap_ticks(t, pd, nd, v, 0)
            if pd.dodge == HazardDef.Dodge.THRUST and nd.dodge == HazardDef.Dodge.THRUST:
                if gap >= need - EPS:
                    group_first = i
                elif not merge_ok(t, sch, group_first, i, v):
                    problems.append("hazard %d: thrust gap %.1f < %.1f ticks and the merged hold exceeds the budget" % [i, gap, need])
                    group_first = i
            else:
                if gap < need - EPS:
                    problems.append("hazard %d: gap %.1f < %.1f ticks" % [i, gap, need])
                if nd.dodge == HazardDef.Dodge.THRUST:
                    group_first = i
    if tier_b > t.tier_b_max_per_segment:
        problems.append("%d catch-required gaps, limit %d" % [tier_b, t.tier_b_max_per_segment])
    var last := n - 1
    var ld := t.hazard_def(sch.kinds[last])
    if sch.s[last] + reach_m(t, ld) + t.hazard_clear_margin_m > arrival_distance(t, v, Timeline.segment_stops_at_end(service, seg)) + EPS:
        problems.append("last hazard does not clear the player before ARRIVING")
    return problems
