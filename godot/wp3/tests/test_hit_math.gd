extends BaseTest

var t := Tuning.new()


func _def(kind: int) -> HazardDef:
    return t.hazard_def(kind)


## Static player (x, jump height y) versus a hazard moving z_prev -> z_now.
func _hit(kind: int, z_prev: float, z_now: float, px: float = 2.05, py: float = 0.0) -> bool:
    var d := _def(kind)
    return HitMath.swept_hit(z_prev, z_now, d.half_width, d.x0, d.x1, d.y0, d.y1, px, px, py, py, t)


func test_z_window_boundaries() -> void:
    var M := SimTypes.HazardKind.MAST # half width 0.14, reach 0.34
    check(not _hit(M, -0.5, -0.4), "entirely before the window")
    check(_hit(M, -0.4, -0.3), "enters the window during the step")
    check(not _hit(M, -0.5, -0.34), "touching the window edge exactly is not a hit")
    check(_hit(M, 0.33, 0.43), "still inside the window at the start of the step")
    check(not _hit(M, 0.34, 0.44), "leaving: start exactly at the far edge is not a hit")
    check(not _hit(M, 1.0, 1.1), "entirely past")


func test_x_and_y_boundaries_are_strict() -> void:
    var M := SimTypes.HazardKind.MAST # x0 = 2.07, half x 0.15
    check(not _hit(M, -0.2, 0.0, 1.92 - 1e-9), "player edge just short of the mast")
    check(_hit(M, -0.2, 0.0, 1.92 + 1e-6), "player edge just inside the mast")
    var L := SimTypes.HazardKind.LOW # top y1 = 1.5, feet = 0.9 + height
    check(not _hit(L, -0.2, 0.0, 2.05, 0.6 + 1e-9), "feet just above the barrier top")
    check(_hit(L, -0.2, 0.0, 2.05, 0.6 - 1e-6), "feet just below the barrier top")


func test_dodge_matrix() -> void:
    var out_x := t.lateral_out_x
    var in_x := t.lateral_in_x
    var kinds := [SimTypes.HazardKind.MAST, SimTypes.HazardKind.PILLAR, SimTypes.HazardKind.LOW, SimTypes.HazardKind.PASSING]
    # [hit when out, hit when thrusting in, hit when high in the air]
    var expected := {
        SimTypes.HazardKind.MAST: [true, false, true],
        SimTypes.HazardKind.PILLAR: [true, false, true],
        SimTypes.HazardKind.LOW: [true, true, false],
        SimTypes.HazardKind.PASSING: [true, false, true],
    }
    for k in kinds:
        var name: String = SimTypes.HazardKind.keys()[k]
        check_eq(_hit(k, -0.3, 0.3, out_x, 0.0), expected[k][0], "%s vs player out" % name)
        check_eq(_hit(k, -0.3, 0.3, in_x, 0.0), expected[k][1], "%s vs player thrusting in" % name)
        check_eq(_hit(k, -0.3, 0.3, out_x, 1.0), expected[k][2], "%s vs player 1.0 m up" % name)


func test_no_tunnelling_at_any_speed() -> void:
    # A hazard that fully crosses the player within one step must be detected.
    var M := SimTypes.HazardKind.MAST
    var reach := _def(M).half_width + t.player_half_z
    var naive_misses := 0
    for step_m: float in [0.27, 1.0, 5.0, 60.0]:
        var z := -80.0
        while z < 80.0:
            var expected: bool = z < reach and z + step_m > -reach
            check_eq(_hit(M, z, z + step_m), expected, "step %.2f m from z=%.2f" % [step_m, z])
            if expected and absf(z + step_m) >= reach:
                naive_misses += 1 # an end-of-step-only test would have missed this one
            z += 0.0371
    check(naive_misses > 100, "the scenario really contains tunnelling cases (%d)" % naive_misses)


func test_stationary_hazard() -> void:
    var P := SimTypes.HazardKind.PILLAR
    check(_hit(P, 0.0, 0.0), "stopped on top of the player")
    check(not _hit(P, 2.0, 2.0), "stopped well clear")


func _brute(kind: int, z0: float, z1: float, px0: float, px1: float, py0: float, py1: float, n: int) -> bool:
    var d := _def(kind)
    var reach := d.half_width + t.player_half_z
    for k in range(n + 1):
        var f := float(k) / float(n)
        if absf(lerpf(z0, z1, f)) >= reach:
            continue
        var px := lerpf(px0, px1, f)
        var feet := t.footboard_y + lerpf(py0, py1, f)
        if px + t.player_half_x > d.x0 and px - t.player_half_x < d.x1 \
                and feet + t.player_height > d.y0 and feet < d.y1:
            return true
    return false


func test_matches_brute_force_reference() -> void:
    var rng := SimRng.new(2026, 1)
    var kinds := [SimTypes.HazardKind.MAST, SimTypes.HazardKind.PILLAR, SimTypes.HazardKind.LOW, SimTypes.HazardKind.PASSING]
    var mismatches: Array[String] = []
    var hits := 0
    var cases := 1500
    for i in cases:
        var kind: int = kinds[rng.next_u31() % 4]
        var d := _def(kind)
        var reach := d.half_width + t.player_half_z
        var z0 := rng.range_f(-reach - 3.0, reach + 3.0)
        var dz := rng.range_f(0.0, 1.6) if rng.next_float() < 0.7 else rng.range_f(0.0, 25.0)
        var px0 := rng.range_f(1.6, 2.1)
        var px1 := clampf(px0 + rng.range_f(-0.4, 0.4), 1.6, 2.1)
        var py0 := rng.range_f(0.0, 1.5)
        var py1 := clampf(py0 + rng.range_f(-0.56, 0.56), 0.0, 1.5)
        var swept := HitMath.swept_hit(z0, z0 + dz, d.half_width, d.x0, d.x1, d.y0, d.y1, px0, px1, py0, py1, t)
        var brute := _brute(kind, z0, z0 + dz, px0, px1, py0, py1, 1000)
        if swept:
            hits += 1
        if swept != brute:
            mismatches.append("case %d kind %d z0=%.4f dz=%.4f px %.3f->%.3f py %.3f->%.3f swept=%s brute=%s" % [i, kind, z0, dz, px0, px1, py0, py1, swept, brute])
    check(mismatches.is_empty(), "swept == 1000-substep reference; first mismatches: %s" % str(mismatches.slice(0, 3)))
    check(hits > 150 and hits < cases - 150, "the random cases include both hits and misses (%d hits of %d)" % [hits, cases])


# ---------------------------------------------------------------------------
# Two-axis (corner clip) cases. A hazard that constrains BOTH x and y can be touched
# in the middle of the z-overlap window without touching at either end of it.
# ---------------------------------------------------------------------------

## Synthetic hazard: a sign hanging above head height. Not one of the shipped hazards.
const SIGN_HW := 0.14
const SIGN_X0 := 2.07
const SIGN_X1 := 2.33
const SIGN_Y0 := 2.7
const SIGN_Y1 := 5.6


## Independent point-in-time box overlap (does not use any HitMath internals).
func _touch_at(f: float, x0: float, x1: float, y0: float, y1: float, px0: float, px1: float, py0: float, py1: float) -> bool:
    var px := lerpf(px0, px1, f)
    var feet := t.footboard_y + lerpf(py0, py1, f)
    return px + t.player_half_x > x0 and px - t.player_half_x < x1 \
        and feet + t.player_height > y0 and feet < y1


## The previous algorithm (boxes tested only at the ends of the z interval), kept here
## to show these scenarios really are corner clips that it could not see.
func _endpoint_only(z0: float, z1: float, hw: float, x0: float, x1: float, y0: float, y1: float, px0: float, px1: float, py0: float, py1: float) -> bool:
    var reach := hw + t.player_half_z
    var dz := z1 - z0
    if not (z0 < reach and z1 > -reach):
        return false
    var f_in := clampf((-reach - z0) / dz, 0.0, 1.0)
    var f_out := clampf((reach - z0) / dz, 0.0, 1.0)
    return _touch_at(f_in, x0, x1, y0, y1, px0, px1, py0, py1) or _touch_at(f_out, x0, x1, y0, y1, px0, px1, py0, py1)


func _brute_generic(z0: float, z1: float, hw: float, x0: float, x1: float, y0: float, y1: float, px0: float, px1: float, py0: float, py1: float, n: int) -> bool:
    var reach := hw + t.player_half_z
    for k in range(n + 1):
        var f := float(k) / float(n)
        if absf(lerpf(z0, z1, f)) < reach and _touch_at(f, x0, x1, y0, y1, px0, px1, py0, py1):
            return true
    return false


func _sign_hit(z0: float, z1: float, px0: float, px1: float, py0: float, py1: float) -> bool:
    return HitMath.swept_hit(z0, z1, SIGN_HW, SIGN_X0, SIGN_X1, SIGN_Y0, SIGN_Y1, px0, px1, py0, py1, t)


func test_regression_corner_clip_inside_the_z_window_is_detected() -> void:
    # The reported counterexample. z overlap spans f in [0.33, 0.67]; the boxes truly
    # touch only for f in (0.5, 0.6), where x is still overlapping (leaving at 0.6) and
    # y has begun to overlap (entering at 0.5). Neither end of the z window sees both.
    var z0 := -1.0
    var z1 := 1.0
    var px0 := 1.95
    var px1 := 1.90
    var py0 := 0.0
    var py1 := 0.1
    check(not _endpoint_only(z0, z1, SIGN_HW, SIGN_X0, SIGN_X1, SIGN_Y0, SIGN_Y1, px0, px1, py0, py1), "scenario check: an endpoint-only test misses it")
    check(_brute_generic(z0, z1, SIGN_HW, SIGN_X0, SIGN_X1, SIGN_Y0, SIGN_Y1, px0, px1, py0, py1, 100000), "scenario check: the boxes really touch (fine sampling)")
    check(_sign_hit(z0, z1, px0, px1, py0, py1), "swept_hit detects the mid-window collision")


func test_two_axis_synthetic_cases() -> void:
    # [description, z0, z1, px0, px1, py0, py1, expected hit, is a corner clip]
    var cases := [
        ["x leaves while y enters (the reported case)", -1.0, 1.0, 1.95, 1.90, 0.0, 0.1, true, true],
        ["player descends while moving in: y leaves while x enters", -0.2, 0.2, 1.88, 1.98, 0.15, 0.0, true, true],
        ["x has already left before y enters: the intervals are disjoint", -1.0, 1.0, 1.95, 1.85, 0.0, 0.1, false, false],
        ["same corner clip but the hazard never reaches the player in z", -3.0, -1.0, 1.95, 1.90, 0.0, 0.1, false, false],
        ["z window opens at f = 0.58, just before the clip ends at 0.6 (the end of the window sees it)", -1.5, 0.5, 1.95, 1.90, 0.0, 0.1, true, false],
        ["z window opens at f = 0.62, after the clip has ended", -1.58, 0.42, 1.95, 1.90, 0.0, 0.1, false, false],
        ["z window opens at f = 0.55: the clip lies inside the window", -1.44, 0.56, 1.95, 1.90, 0.0, 0.1, true, false],
        ["both axes overlap for the whole step", -0.2, 0.2, 2.0, 2.0, 0.3, 0.3, true, false],
        ["y never reaches the hazard", -0.2, 0.2, 2.0, 2.0, 0.0, 0.0, false, false],
    ]
    for c in cases:
        var swept := _sign_hit(c[1], c[2], c[3], c[4], c[5], c[6])
        var brute := _brute_generic(c[1], c[2], SIGN_HW, SIGN_X0, SIGN_X1, SIGN_Y0, SIGN_Y1, c[3], c[4], c[5], c[6], 100000)
        check_eq(brute, c[7], "%s: reference agrees with the expectation" % c[0])
        check_eq(swept, c[7], "%s: swept_hit" % c[0])
        if c[8]:
            check(not _endpoint_only(c[1], c[2], SIGN_HW, SIGN_X0, SIGN_X1, SIGN_Y0, SIGN_Y1, c[3], c[4], c[5], c[6]), "%s: endpoint-only would miss this" % c[0])


func test_two_axis_random_boxes_match_the_reference() -> void:
    # Random synthetic boxes that constrain both x and y, with small player motion
    # (within the per-tick limits), compared against fine sampling.
    var rng := SimRng.new(31, 7)
    var corner_clips := 0
    var hits := 0
    var cases := 500
    for i in cases:
        var hw := rng.range_f(0.1, 0.8)
        var reach := hw + t.player_half_z
        var z0 := rng.range_f(-reach - 1.0, reach + 1.0)
        var z1 := z0 + rng.range_f(0.2, 3.0)
        var x0 := rng.range_f(1.6, 2.1)
        var x1 := x0 + rng.range_f(0.2, 0.8)
        var y0 := rng.range_f(2.0, 3.2)
        var y1 := y0 + rng.range_f(0.2, 2.0)
        var px0 := rng.range_f(1.7, 2.1)
        var px1 := clampf(px0 + rng.range_f(-0.1, 0.1), 1.65, 2.05)
        var py0 := rng.range_f(0.0, 0.6)
        var py1 := clampf(py0 + rng.range_f(-0.14, 0.14), 0.0, 1.5)
        if i % 2 == 1:
            # Build the corner-clip geometry on purpose: x stops overlapping at step fraction
            # f_x (player moving inward), y starts overlapping at f_y (player rising). The
            # boxes then touch mid-step iff f_y < f_x.
            var f_x := rng.range_f(0.1, 0.9)
            var f_y := rng.range_f(0.1, 0.9)
            px0 = rng.range_f(1.85, 2.05)
            px1 = px0 - rng.range_f(0.03, 0.1)
            x0 = lerpf(px0, px1, f_x) + t.player_half_x
            x1 = x0 + rng.range_f(0.2, 0.8)
            py0 = rng.range_f(0.0, 0.2)
            py1 = py0 + rng.range_f(0.03, 0.14)
            y0 = t.footboard_y + t.player_height + lerpf(py0, py1, f_y)
            y1 = y0 + rng.range_f(0.5, 2.0)
        var swept := HitMath.swept_hit(z0, z1, hw, x0, x1, y0, y1, px0, px1, py0, py1, t)
        var brute := _brute_generic(z0, z1, hw, x0, x1, y0, y1, px0, px1, py0, py1, 2000)
        if swept != brute:
            brute = _brute_generic(z0, z1, hw, x0, x1, y0, y1, px0, px1, py0, py1, 200000) # a very thin overlap
        check_eq(swept, brute, "random two-axis case %d" % i)
        if swept:
            hits += 1
            if not _endpoint_only(z0, z1, hw, x0, x1, y0, y1, px0, px1, py0, py1):
                corner_clips += 1
    check(hits > 40 and hits < cases - 40, "the random cases include hits and misses (%d hits of %d)" % [hits, cases])
    check(corner_clips >= 20, "the random cases include real corner clips the old test missed (%d)" % corner_clips)
