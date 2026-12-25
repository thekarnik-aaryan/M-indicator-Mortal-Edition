extends BaseTest

const NAMES := {
    SimTypes.HazardKind.MAST: "mast",
    SimTypes.HazardKind.PILLAR: "pillar",
    SimTypes.HazardKind.LOW: "low",
    SimTypes.HazardKind.PASSING: "passing",
}


func test_prototype_hitboxes() -> void:
    var t := Tuning.new()
    var m := t.hazard_def(SimTypes.HazardKind.MAST)
    check(is_equal_approx(m.x0, 2.07) and is_equal_approx(m.x1, 2.33) and is_equal_approx(m.half_width, 0.14), "mast box")
    var p := t.hazard_def(SimTypes.HazardKind.PILLAR)
    check(is_equal_approx(p.x0, 1.9) and is_equal_approx(p.x1, 2.8) and is_equal_approx(p.half_width, 0.45), "pillar box")
    var l := t.hazard_def(SimTypes.HazardKind.LOW)
    check(is_equal_approx(l.x0, 1.5) and is_equal_approx(l.y0, 0.9) and is_equal_approx(l.y1, 1.5) and is_equal_approx(l.half_width, 0.7), "low barrier box (reaches the coach wall)")
    var tr := t.hazard_def(SimTypes.HazardKind.PASSING)
    check(is_equal_approx(tr.x0, 2.15) and is_equal_approx(tr.x1, 5.55) and is_equal_approx(tr.half_width, 7.0), "passing train box")
    check_eq(m.dodge, HazardDef.Dodge.THRUST, "mast is dodged by thrust")
    check_eq(l.dodge, HazardDef.Dodge.JUMP, "low barrier is dodged by jump")
    check(not tr.shovable and m.shovable and p.shovable and l.shovable, "only the passing train cannot be shoved")


func test_shove_rule_matches_defs() -> void:
    # Simulation._resolve_shove hard-codes "not PASSING"; keep it consistent with the data.
    var t := Tuning.new()
    for k in NAMES:
        var d := t.hazard_def(k)
        check_eq(d.shovable, k != SimTypes.HazardKind.PASSING, "%s shovable flag matches the shove rule" % NAMES[k])


func test_tres_files_match_code_defaults() -> void:
    for d in HazardDef.defaults():
        var res: HazardDef = load("res://data/hazards/%s.tres" % NAMES[d.kind])
        check(res != null, "%s.tres loads" % NAMES[d.kind])
        for prop in ["kind", "x0", "x1", "y0", "y1", "half_width", "dodge", "shovable", "weight_early", "weight_late", "gate_segment"]:
            check_eq(res.get(prop), d.get(prop), "%s.tres %s" % [NAMES[d.kind], prop])


func test_shipped_tuning_enables_hazards_and_lists_all_defs() -> void:
    var res: Tuning = load("res://data/tuning.tres")
    check(res.generate_hazards, "tuning.tres turns hazard generation on")
    check_eq(res.hazard_defs.size(), 4, "tuning.tres references the four hazard defs")
    check(not Tuning.new().generate_hazards, "script default stays off so WP1 behaviour is unchanged")
    for k in NAMES:
        check(res.hazard_def(k) != null and Tuning.new().hazard_def(k) != null, "%s resolves from both configurations" % NAMES[k])


func test_spawn_weights_are_normalised_and_gated() -> void:
    var early := 0.0
    var late := 0.0
    var seen := {}
    for d in HazardDef.defaults():
        early += d.weight_early
        late += d.weight_late
        check(not seen.has(d.kind), "unique kinds")
        seen[d.kind] = true
    check_near(early, 1.0, 1e-12, "weights before segment 2 sum to 1")
    check_near(late, 1.0, 1e-12, "weights from segment 2 sum to 1")
    check_near(HazardDef.default_for(SimTypes.HazardKind.PASSING).weight_early, 0.0, 1e-12, "no passing trains before segment 2")


func test_collision_invariant_thinnest_feature_exceeds_player_movement_per_tick() -> void:
    # No longer needed for HitMath's exactness (it intersects the full overlap intervals),
    # but kept as a sanity bound: the player should not cross a whole hazard in one tick.
    var t := Tuning.new()
    var max_dx := (t.lateral_out_x - t.lateral_in_x) * t.lateral_k
    var max_dy := 0.0
    for k in range(1, t.jump_air_ticks):
        max_dy = maxf(max_dy, absf(PlayerRules.jump_height(t, k) - PlayerRules.jump_height(t, k - 1)))
    max_dy = maxf(max_dy, t.dying_fall_speed / float(t.tick_rate))
    for d in HazardDef.defaults():
        var wx := (d.x1 - d.x0) + 2.0 * t.player_half_x
        var wy := (d.y1 - d.y0) + t.player_height
        check(wx > max_dx, "%s: x feature %.3f m > %.3f m moved per tick" % [NAMES[d.kind], wx, max_dx])
        check(wy > max_dy, "%s: y feature %.3f m > %.3f m moved per tick" % [NAMES[d.kind], wy, max_dy])
