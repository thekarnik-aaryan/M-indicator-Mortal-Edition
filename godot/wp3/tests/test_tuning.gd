extends BaseTest


func test_default_resource_matches_script_defaults() -> void:
    var res: Tuning = load("res://data/tuning.tres")
    var d := Tuning.new()
    check(res != null, "tuning.tres loads")
    for prop in ["tick_rate", "segment_count", "segment_ticks", "base_speed", "slow_speed_increments_mps", "fast_speed_increments_mps",
            "departure_accel", "brake_ticks", "dwell_depart_ticks", "neighbour_board_tick",
            "platform_ahead_m", "lateral_k", "thrust_budget_margin", "jump_air_ticks",
            "catch_min_tick", "stumble_ticks", "dying_ticks"]:
        check_eq(res.get(prop), d.get(prop), "tuning.tres %s" % prop)


func test_prototype_parity_values() -> void:
    var t := Tuning.new()
    check_eq(t.tick_rate, 60, "60 Hz")
    check_eq(t.segment_ticks, 1800, "30 s segments")
    check_eq(t.dwell_depart_ticks, 72, "1.2 s dwell")
    check_eq(t.neighbour_board_tick, 36, "neighbour boards at 0.6 s")
    check_eq(t.jump_air_ticks, 42, "0.7 s jump")
    check_eq(t.catch_min_tick, 26, "catch from 0.43 s")
    check_eq(t.stumble_ticks, 30, "0.5 s stumble")
    check_eq(t.thrust_release_cooldown_ticks, 6, "0.1 s release lockout")
    check_eq(t.thrust_expiry_cooldown_ticks, 36, "0.6 s expiry lockout")
    check_eq(t.dying_ticks, 54, "0.9 s death")
    check_near(t.lateral_out_x, 2.05, 1e-12, "outer x")
    check_near(t.lateral_in_x, 1.65, 1e-12, "thrust x")
    # The brake window must fit inside the segment, and platform distance must exceed braking distance.
    check(t.brake_ticks < t.segment_ticks, "brake fits the segment")
    check(t.platform_ahead_m > Timeline.brake_distance(t, Timeline.segment_speed(t, t.segment_count - 1)), "platform appears before braking starts at top speed")
