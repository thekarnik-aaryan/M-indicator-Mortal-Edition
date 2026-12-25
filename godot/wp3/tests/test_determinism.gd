extends BaseTest

const TICKS := 4600


## Deterministic scripted input from an integer LCG (no engine randomness).
func _scripted_bits(n: int, lcg_seed: int) -> PackedInt32Array:
    var bits := PackedInt32Array()
    var s := lcg_seed
    for i in n:
        s = (s * 1103515245 + 12345) & 0x7fffffff
        var r := (s >> 16) & 0xff
        var b := 0
        if (i / 20) % 3 == 0:
            b |= InputFrame.BIT_THRUST
        if r % 23 == 0:
            b |= InputFrame.BIT_JUMP
        if r % 41 == 0:
            b |= InputFrame.BIT_SHOVE
        bits.append(b)
    return bits


## Runs the bit log with hazards injected on a fixed schedule; returns digests every 25 ticks + final.
func _run(bits: PackedInt32Array) -> PackedInt64Array:
    var sim := new_sim(42)
    var out := PackedInt64Array()
    var kinds := [SimTypes.HazardKind.MAST, SimTypes.HazardKind.LOW, SimTypes.HazardKind.PILLAR]
    var widths := [0.14, 0.7, 0.45]
    for i in bits.size():
        if i % 300 == 0:
            var k := (i / 300) % 3
            sim.add_hazard(kinds[k], -40.0, widths[k])
        sim.step(InputFrame.from_bits(bits[i]))
        if i % 25 == 0:
            out.append(sim.run.digest())
    out.append(sim.run.digest())
    return out


func test_same_inputs_give_identical_state_hashes() -> void:
    var bits := _scripted_bits(TICKS, 7)
    var a := _run(bits)
    var b := _run(bits)
    check_eq(a.size(), b.size(), "digest count")
    check(a == b, "digest streams identical across two runs")


func test_different_inputs_diverge() -> void:
    var a := _run(_scripted_bits(TICKS, 7))
    var b := _run(_scripted_bits(TICKS, 8))
    check(a[a.size() - 1] != b[b.size() - 1], "different input logs end in different states")


func test_scripted_run_exercises_every_player_mechanic() -> void:
    var sim := new_sim(42)
    var bits := _scripted_bits(TICKS, 7)
    var seen := {}
    for i in bits.size():
        sim.step(InputFrame.from_bits(bits[i]))
        for e in sim.events:
            seen[e["type"]] = true
    for needed in [SimTypes.EventType.THRUST_STARTED, SimTypes.EventType.THRUST_RELEASED, SimTypes.EventType.JUMPED, SimTypes.EventType.STUMBLED]:
        check(seen.has(needed), "scripted run produced event %d" % needed)


func test_input_bits_roundtrip() -> void:
    for bits in 8:
        check_eq(InputFrame.from_bits(bits).to_bits(), bits, "bits %d" % bits)


func test_digest_changes_when_any_field_changes() -> void:
    var sim := new_sim()
    var base := sim.run.digest()
    sim.run.player.x += 1e-9
    check(sim.run.digest() != base, "digest sensitive to player x")
    sim.run.player.x -= 1e-9
    check_eq(sim.run.digest(), base, "digest restored")
    sim.run.score += 1.0
    check(sim.run.digest() != base, "digest sensitive to score")
