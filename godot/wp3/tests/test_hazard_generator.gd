extends BaseTest


func _tuning(tier_b_max: int = 1) -> Tuning:
    var t := Tuning.new()
    t.generate_hazards = true
    t.tier_b_max_per_segment = tier_b_max
    return t


func _same(a: HazardSchedule, b: HazardSchedule) -> bool:
    return a.kinds == b.kinds and a.s == b.s and a.tiers == b.tiers


func test_schedule_is_deterministic_per_seed_and_segment() -> void:
    var t := _tuning()
    check(_same(HazardGenerator.build(t, 9, 3), HazardGenerator.build(t, 9, 3)), "same (seed, segment)")
    check(not _same(HazardGenerator.build(t, 9, 3), HazardGenerator.build(t, 10, 3)), "different seed")
    check(not _same(HazardGenerator.build(t, 9, 3), HazardGenerator.build(t, 9, 4)), "different segment")


func test_schedule_properties_over_many_seeds() -> void:
    var t := _tuning()
    var min_count := 999
    var max_count := 0
    var tier_b_total := 0
    for seed in range(1, 121):
        for seg in 8:
            var sch := HazardGenerator.build(t, seed, seg)
            var tag := "seed %d seg %d" % [seed, seg]
            check_eq(SolvabilityValidator.validate(t, seg, sch).size(), 0, "%s validates" % tag)
            min_count = mini(min_count, sch.size())
            max_count = maxi(max_count, sch.size())
            check(sch.s[0] >= t.hazard_first_s - 1e-9, "%s first hazard at or after 85 m" % tag)
            var min_centre_gap := t.hazard_gap_min - t.hazard_gap_shrink_per_segment * float(seg)
            for i in sch.size():
                if i > 0:
                    check(sch.s[i] - sch.s[i - 1] >= min_centre_gap - 1e-9, "%s centre spacing never below the raw minimum" % tag)
                if seg < 2:
                    check(sch.kinds[i] != SimTypes.HazardKind.PASSING, "%s no passing train before segment 2" % tag)
                if seg < t.tier_b_from_segment:
                    check_eq(sch.tiers[i], 0, "%s no catch-required gap before segment 4" % tag)
            check(sch.catch_required_count() <= t.tier_b_max_per_segment, "%s at most one catch-required gap" % tag)
            tier_b_total += sch.catch_required_count()
    check(min_count >= 4, "every segment has hazards (min %d)" % min_count)
    check(max_count <= t.gen_max_hazards, "bounded (max %d)" % max_count)
    check(tier_b_total > 100, "catch-required gaps do occur in segments 4 to 7 (%d)" % tier_b_total)


func test_kind_frequencies_follow_the_weights() -> void:
    var t := _tuning()
    for case in [[0, [0.40, 0.30, 0.30, 0.0]], [5, [0.40, 0.30, 0.15, 0.15]]]:
        var counts := {SimTypes.HazardKind.MAST: 0, SimTypes.HazardKind.LOW: 0, SimTypes.HazardKind.PILLAR: 0, SimTypes.HazardKind.PASSING: 0}
        var total := 0
        for seed in range(1, 301):
            var sch := HazardGenerator.build(t, seed, case[0])
            for k in sch.kinds:
                counts[k] += 1
                total += 1
        var expected: Array = case[1]
        var order := [SimTypes.HazardKind.MAST, SimTypes.HazardKind.LOW, SimTypes.HazardKind.PILLAR, SimTypes.HazardKind.PASSING]
        for i in 4:
            var share := float(counts[order[i]]) / float(total)
            check(absf(share - expected[i]) < 0.04, "segment %d kind %d share %.3f vs %.2f" % [case[0], order[i], share, expected[i]])


func test_schedule_does_not_depend_on_player_behaviour() -> void:
    # Reach segment 2 with two different (both surviving) players: identical schedules.
    var schedules: Array[PackedFloat64Array] = []
    for bot in [PerfectBot.new(), BaselineBot.new()]:
        var sim := BotRunner.make_sim(77, 0)
        while not (sim.run.seg == 2 and sim.run.state == SimTypes.State.RUNNING) and sim.run.state != SimTypes.State.ENDED:
            sim.step(bot.decide(sim.run, sim.tuning))
        check_eq(sim.run.seg, 2, "reached segment 2")
        schedules.append(sim.run.sched_s)
    check(schedules[0] == schedules[1] and schedules[0].size() > 3, "same schedule regardless of play")


func test_spawned_hazards_sit_exactly_on_their_planned_track_position() -> void:
    var sim := BotRunner.make_sim(5, 0)
    var bot := BaselineBot.new()
    var checked := 0
    for i in 900:
        sim.step(bot.decide(sim.run, sim.tuning))
        if sim.run.seg != 0 or sim.run.state != SimTypes.State.RUNNING:
            continue
        for h in sim.run.hazards:
            if h.id < sim.run.sched_s.size():
                check_near(h.z + sim.run.sched_s[h.id], sim.run.run_distance, 1e-9, "hazard %d at tick %d" % [h.id, i])
                checked += 1
    check(checked > 100, "positions were verified (%d samples)" % checked)


func test_spawn_window_is_55_metres() -> void:
    var sim := BotRunner.make_sim(5, 0)
    var bot := BaselineBot.new()
    var first_id_seen := -1
    for i in 900:
        sim.step(bot.decide(sim.run, sim.tuning))
        if sim.run.state == SimTypes.State.RUNNING and sim.run.hazards.size() > 0 and first_id_seen < 0:
            first_id_seen = i
            var h := sim.run.hazards[0]
            var dz := sim.run.speed / float(sim.tuning.tick_rate)
            check(h.z >= -sim.tuning.spawn_ahead_m - 1e-9 and h.z < -sim.tuning.spawn_ahead_m + dz + 1e-9, "first hazard appears between -55 m and -55 m plus one tick of travel (z=%.3f)" % h.z)
    check(first_id_seen >= 0, "a hazard spawned")


func test_nothing_spawns_when_generation_is_off() -> void:
    var sim := new_sim(3)
    idle(sim, 3000)
    check_eq(sim.run.hazards.size(), 0, "no hazards")
    check_eq(sim.run.sched_kinds.size(), 0, "no schedule")
