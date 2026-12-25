extends BaseTest
## Regression tests for RunState.digest(): every gameplay-relevant field must change
## the hash. The reflection test fails if a variable is added to RunState,
## PlayerState or HazardState without being hashed (and without a test here).

## Fields handled by dedicated tests instead of generic scalar mutation.
const STRUCTURED_RUN_FIELDS := ["player", "hazards"]


func _script_vars(obj: Object) -> Array[String]:
    var names: Array[String] = []
    for p in obj.get_property_list():
        if (p["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE) != 0:
            names.append(String(p["name"]))
    return names


## Mutates a scalar property so its bit pattern changes. Returns false for non-scalars.
func _mutate(obj: Object, field: String) -> bool:
    var v = obj.get(field)
    match typeof(v):
        TYPE_INT:
            obj.set(field, v + 1)
        TYPE_FLOAT:
            obj.set(field, v + 0.25)
        TYPE_BOOL:
            obj.set(field, not v)
        TYPE_PACKED_INT64_ARRAY:
            var ia: PackedInt64Array = v
            ia.append(1)
            obj.set(field, ia)
        TYPE_PACKED_FLOAT64_ARRAY:
            var fa: PackedFloat64Array = v
            fa.append(1.0)
            obj.set(field, fa)
        _:
            return false
    return true


func _sim_with_hazard() -> Simulation:
    var sim := new_sim(5)
    sim.add_hazard(SimTypes.HazardKind.PILLAR, -20.0, 0.45)
    return sim


func test_every_run_state_field_changes_the_digest() -> void:
    var names := _script_vars(new_sim().run)
    check(names.size() >= 21, "reflection found the RunState variables (%d)" % names.size())
    for field in names:
        if field in STRUCTURED_RUN_FIELDS:
            continue
        var sim := new_sim(5)
        var base := sim.run.digest()
        check(_mutate(sim.run, field), "RunState.%s is a scalar the test can mutate (add handling if you added a new type)" % field)
        check(sim.run.digest() != base, "RunState.%s changes the digest" % field)


func test_every_player_state_field_changes_the_digest() -> void:
    var names := _script_vars(new_sim().run.player)
    check(names.size() >= 9, "reflection found the PlayerState variables (%d)" % names.size())
    for field in names:
        var sim := new_sim(5)
        var base := sim.run.digest()
        check(_mutate(sim.run.player, field), "PlayerState.%s is mutable by the test" % field)
        check(sim.run.digest() != base, "PlayerState.%s changes the digest" % field)


func test_every_hazard_state_field_changes_the_digest() -> void:
    var names := _script_vars(HazardState.new())
    check(names.size() >= 5, "reflection found the HazardState variables (%d)" % names.size())
    for field in names:
        var sim := _sim_with_hazard()
        var base := sim.run.digest()
        check(_mutate(sim.run.hazards[0], field), "HazardState.%s is mutable by the test" % field)
        check(sim.run.digest() != base, "HazardState.%s changes the digest" % field)


func test_explicitly_requested_fields() -> void:
    var sim := new_sim(5)
    var base := sim.run.digest()
    sim.run.run_seed += 1
    check(sim.run.digest() != base, "run_seed")
    sim.run.run_seed -= 1
    sim.run.next_hazard_id += 1
    check(sim.run.digest() != base, "next_hazard_id")
    sim.run.next_hazard_id -= 1
    sim.run.player.prev_x += 0.5
    check(sim.run.digest() != base, "player.prev_x")
    sim.run.player.prev_x -= 0.5
    sim.run.player.prev_y += 0.5
    check(sim.run.digest() != base, "player.prev_y")
    sim.run.player.prev_y -= 0.5
    check_eq(sim.run.digest(), base, "digest returns to baseline once all four are restored")


func test_digest_is_bit_exact_for_floats() -> void:
    var sim := new_sim(5)
    var base := sim.run.digest()
    sim.run.player.prev_x += 1e-12
    check(sim.run.digest() != base, "a 1e-12 change in prev_x is detected")
    sim.run.player.prev_x = sim.run.player.x
    sim.run.player.x += 1e-12
    check(sim.run.digest() != base, "a 1e-12 change in x is detected")


func test_large_seeds_differing_in_low_bits_do_not_collide() -> void:
    # The previous implementation converted ints through floats: 2^60 and 2^60+1 are the same double.
    var a := new_sim(1 << 60)
    var b := new_sim((1 << 60) + 1)
    check(a.run.digest() != b.run.digest(), "2^60 vs 2^60+1")
    var c := new_sim(-1)
    var d := new_sim(-2)
    check(c.run.digest() != d.run.digest(), "negative seeds")


func test_digest_uses_the_full_64_bits() -> void:
    var seen := {}
    var beyond_32_bits := 0
    for i in 3000:
        var sim := new_sim(i)
        sim.run.score = float(i) * 0.37
        var d := sim.run.digest()
        seen[d] = true
        if d < 0 or d > 4294967295:
            beyond_32_bits += 1
    check_eq(seen.size(), 3000, "no collisions across 3000 distinct states")
    check(beyond_32_bits > 2500, "digest values span the 64-bit range (%d of 3000 outside 32 bits)" % beyond_32_bits)


func test_hazard_list_structure_is_hashed() -> void:
    var base := new_sim(5)
    var one := new_sim(5)
    one.add_hazard(SimTypes.HazardKind.MAST, 0.0, 0.0)
    check(one.run.digest() != base.run.digest(), "an all-zero hazard still changes the digest (length is hashed)")
    var ab := new_sim(5)
    ab.add_hazard(SimTypes.HazardKind.MAST, -10.0, 0.14)
    ab.add_hazard(SimTypes.HazardKind.LOW, -20.0, 0.7)
    var ba := new_sim(5)
    ba.add_hazard(SimTypes.HazardKind.LOW, -20.0, 0.7)
    ba.add_hazard(SimTypes.HazardKind.MAST, -10.0, 0.14)
    check(ab.run.digest() != ba.run.digest(), "hazard order matters")


func test_identical_states_hash_identically() -> void:
    var a := new_sim(9)
    var b := new_sim(9)
    idle(a, 500)
    idle(b, 500)
    check_eq(a.run.digest(), b.run.digest(), "same seed and inputs, same digest")
    check(a.run.digest() != new_sim(9).run.digest(), "digest moves as the run advances")


func test_schedule_contents_change_the_digest() -> void:
    var t := Tuning.new()
    t.generate_hazards = true
    var sim := Simulation.new(t)
    sim.start_run(11)
    to_running(sim)
    var r := sim.run
    check(r.sched_kinds.size() > 3, "a schedule was built (%d hazards)" % r.sched_kinds.size())
    var base := r.digest()
    r.sched_kinds[1] = (r.sched_kinds[1] + 1) % 4
    check(r.digest() != base, "editing one scheduled kind changes the digest")
    r.sched_kinds[1] = (r.sched_kinds[1] + 3) % 4
    check_eq(r.digest(), base, "restored")
    r.sched_s[2] += 1e-9
    check(r.digest() != base, "editing one scheduled track position changes the digest")
    r.sched_s[2] -= 1e-9
    r.sched_tiers[1] += 1
    check(r.digest() != base, "editing one catch-required flag changes the digest")
    r.sched_tiers[1] -= 1
    r.sched_next += 1
    check(r.digest() != base, "the spawn cursor changes the digest")
    r.sched_next -= 1
    check_eq(r.digest(), base, "back to baseline")
