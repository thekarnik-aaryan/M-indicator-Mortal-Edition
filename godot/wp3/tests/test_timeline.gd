extends BaseTest


func test_segment_speeds() -> void:
    var t := Tuning.new()
    var expected := [17.20, 18.55, 20.05, 21.70, 23.50, 25.45, 27.55, 29.80]
    for seg in expected.size():
        check_near(Timeline.segment_speed(t, seg), expected[seg], 1e-9, "slow segment %d speed" % seg)


func test_brake_distance_equals_summed_ticks() -> void:
    var t := Tuning.new()
    for seg in 8:
        var v := Timeline.segment_speed(t, seg)
        var sum := 0.0
        for k in range(Timeline.brake_start_tick(t), t.segment_ticks):
            sum += Timeline.speed_at_run_tick(t, v, k) / float(t.tick_rate)
        check_near(sum, Timeline.brake_distance(t, v), 1e-9, "brake distance seg %d" % seg)


func test_remaining_distance_matches_summed_speed_profile() -> void:
    var t := Tuning.new()
    for seg in 8:
        var v := Timeline.segment_speed(t, seg)
        var arr := Timeline.arrival_tick(t, v)
        var sum := 0.0
        for k in range(arr, t.segment_ticks):
            sum += Timeline.speed_at_run_tick(t, v, k) / float(t.tick_rate)
        check_near(sum, Timeline.remaining_distance(t, v, arr), 1e-9, "remaining distance seg %d" % seg)
        check_near(Timeline.remaining_distance(t, v, t.segment_ticks), 0.0, 1e-12, "zero at stop seg %d" % seg)


func test_arrival_tick_is_last_tick_with_at_least_platform_distance() -> void:
    var t := Tuning.new()
    for seg in 8:
        var v := Timeline.segment_speed(t, seg)
        var arr := Timeline.arrival_tick(t, v)
        check(Timeline.remaining_distance(t, v, arr) >= t.platform_ahead_m - 1e-9, "seg %d: platform not closer than planned" % seg)
        check(Timeline.remaining_distance(t, v, arr + 1) < t.platform_ahead_m, "seg %d: arrival tick is the last such tick" % seg)


func test_arrival_tick_known_values() -> void:
    var t := Tuning.new()
    check_eq(Timeline.arrival_tick(t, 16.0), 1444, "arrival tick at 16 m/s (24.07 s)")
    check_eq(Timeline.arrival_tick(t, 24.4), 1535, "arrival tick at 24.4 m/s (25.58 s)")


func test_speed_profile_is_continuous_and_stops() -> void:
    var t := Tuning.new()
    var v := 20.0
    check_near(Timeline.speed_at_run_tick(t, v, 0), v, 1e-12, "steady at start")
    check_near(Timeline.speed_at_run_tick(t, v, 1619), v, 1e-12, "steady until brake start")
    check_near(Timeline.speed_at_run_tick(t, v, 1620), v, 1e-12, "brake starts at full speed")
    check_near(Timeline.speed_at_run_tick(t, v, 1799), v / 180.0, 1e-12, "last braking tick")
    check_near(Timeline.speed_at_run_tick(t, v, 1800), 0.0, 1e-12, "stopped")


func test_departure_speed_ramp() -> void:
    var t := Tuning.new()
    check_near(Timeline.departure_speed(t, 16.0, 0), 7.0 / 60.0, 1e-12, "first tick speed")
    var first_full := -1
    for n in 400:
        if Timeline.departure_speed(t, 16.0, n) >= 16.0:
            first_full = n
            break
    check_eq(first_full, 137, "tick index at which 16 m/s is reached (138 ticks, 2.3 s)")


func test_platform_alignment_is_exact_at_stop() -> void:
    var t := Tuning.new()
    for seg in 8:
        var v := Timeline.segment_speed(t, seg)
        check_near(Timeline.platform_z_arriving(t, v, t.segment_ticks), t.platform_stop_z, 1e-12, "stop z seg %d" % seg)
