extends SceneTree
## Large solvability sweep (too slow for the default suite):
##   godot --headless --path . --script res://tools/bot_sweep.gd -- 200
## Plays N seeds with BaselineBot (catch-required gaps off) and PerfectBot (shipped
## configuration) and reports any failure with its seed, segment and hazard kind.


func _init() -> void:
    var n := 100
    var args := OS.get_cmdline_user_args()
    if args.size() > 0:
        n = int(args[0])
    var t0 := Time.get_ticks_msec()
    var failures: Array[String] = []
    var kinds := [0, 0, 0, 0]
    var pairs := 0
    var runs := 0
    for seed in range(1, n + 1):
        var rb := BotRunner.play(BotRunner.make_sim(seed, 0), BaselineBot.new())
        var rp := BotRunner.play(BotRunner.make_sim(seed), PerfectBot.new())
        runs += 2
        for i in 4:
            kinds[i] += rp["kinds"][i]
        pairs += rp["catch_pairs"]
        if not rb["won"] or rb["live_at_arrival"] > 0:
            failures.append("Baseline seed %d: died seg %d kind %d, live_at_arrival %d" % [seed, rb["died_seg"], rb["hit_kind"], rb["live_at_arrival"]])
        if not rp["won"] or rp["live_at_arrival"] > 0:
            failures.append("Perfect seed %d: died seg %d kind %d, live_at_arrival %d" % [seed, rp["died_seg"], rp["hit_kind"], rp["live_at_arrival"]])
    print("%d runs (%d seeds x 8 segments x 2 bots), %d failures, %d s" % [runs, n, failures.size(), (Time.get_ticks_msec() - t0) / 1000])
    print("hazards played by PerfectBot [mast, pillar, low, passing]: %s, catch-required gaps: %d" % [str(kinds), pairs])
    for f in failures:
        print("  FAIL " + f)
    quit(1 if not failures.is_empty() else 0)
