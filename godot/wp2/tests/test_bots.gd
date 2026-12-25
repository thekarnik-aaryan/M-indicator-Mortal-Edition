extends BaseTest
## End-to-end solvability: bots play complete Churchgate-to-Dadar runs with real
## collision. These do not use the validator's formulas, so they can disprove them.

const SEEDS := 24


func test_do_nothing_bot_dies_in_the_first_segment() -> void:
    for seed in range(1, 21):
        var r := BotRunner.play(BotRunner.make_sim(seed), DoNothingBot.new())
        check(not r["won"], "seed %d: standing still does not win" % seed)
        check_eq(r["died_seg"], 0, "seed %d: first hazard kills" % seed)


func test_baseline_bot_survives_every_no_catch_schedule() -> void:
    var kinds := [0, 0, 0, 0]
    for seed in range(1, SEEDS + 1):
        var r := BotRunner.play(BotRunner.make_sim(seed, 0), BaselineBot.new())
        check(r["won"], "seed %d: died in segment %d to hazard kind %d" % [seed, r["died_seg"], r["hit_kind"]])
        check_eq(r["live_at_arrival"], 0, "seed %d: no un-passed hazard when ARRIVING begins" % seed)
        check_eq(r["catch_pairs"], 0, "seed %d: no catch-required gaps in this configuration" % seed)
        for i in 4:
            kinds[i] += r["kinds"][i]
    for i in 4:
        check(kinds[i] > 100, "hazard kind %d was actually played (%d spawned)" % [i, kinds[i]])


func test_perfect_bot_survives_including_catch_required_gaps() -> void:
    var pairs := 0
    for seed in range(1, SEEDS + 1):
        var r := BotRunner.play(BotRunner.make_sim(seed), PerfectBot.new())
        check(r["won"], "seed %d: died in segment %d to hazard kind %d" % [seed, r["died_seg"], r["hit_kind"]])
        check_eq(r["live_at_arrival"], 0, "seed %d: arrival is hazard-free" % seed)
        pairs += r["catch_pairs"]
    check(pairs >= SEEDS * 3, "catch-required gaps were exercised (%d)" % pairs)


func test_catch_required_gaps_really_require_the_catch() -> void:
    # With them enabled, a bot that never catches must die, and only from segment 4 on.
    for seed in range(1, 5):
        var r := BotRunner.play(BotRunner.make_sim(seed), BaselineBot.new())
        check(not r["won"], "seed %d: a bot that never catches cannot finish" % seed)
        check(r["died_seg"] >= 4, "seed %d: first possible failure is segment 4 (died in %d)" % [seed, r["died_seg"]])


func test_reaction_slack_is_tight_not_vacuous() -> void:
    # At exactly the validator's slack (12 ticks) the bot still finishes; a little slower and it cannot.
    for seed in range(1, 7):
        var at_slack := BaselineBot.new()
        at_slack.reaction_ticks = 12
        check(BotRunner.play(BotRunner.make_sim(seed, 0), at_slack)["won"], "seed %d: reaction of 12 ticks (the slack) survives" % seed)
        var too_slow := BaselineBot.new()
        too_slow.reaction_ticks = 14
        check(not BotRunner.play(BotRunner.make_sim(seed, 0), too_slow)["won"], "seed %d: reaction of 14 ticks does not" % seed)


func test_bot_runs_are_deterministic_and_replayable() -> void:
    var a := BotRunner.play(BotRunner.make_sim(5), PerfectBot.new(), 40000, true)
    var b := BotRunner.play(BotRunner.make_sim(5), PerfectBot.new(), 40000, true)
    check_eq(a["digest"], b["digest"], "same seed and bot, same final digest")
    check(a["bits"] == b["bits"], "same input log")
    # A run is fully described by (seed, input log): replay without any bot.
    var sim := BotRunner.make_sim(5)
    for bits in a["bits"]:
        sim.step(InputFrame.from_bits(bits))
    check_eq(sim.run.digest(), a["digest"], "replaying the recorded inputs reproduces the final state")
    check_eq(sim.run.tick, a["ticks"], "and the tick count")
    check_eq(sim.run.result, SimTypes.Result.WON, "and the result")


func test_different_seeds_play_differently() -> void:
    var seen := {}
    for seed in range(1, 7):
        var r := BotRunner.play(BotRunner.make_sim(seed), PerfectBot.new())
        seen[r["digest"]] = true
    check_eq(seen.size(), 6, "six seeds, six distinct runs")
