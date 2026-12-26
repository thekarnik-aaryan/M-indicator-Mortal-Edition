class_name BotRunner
extends RefCounted
## Plays a simulation to the end with a bot and gathers statistics.


## Returns {won, ticks, died_seg, hit_kind, kinds, catch_pairs, live_at_arrival,
## spawned, digest, bits}. `bits` (the recorded InputFrame bits) is only filled
## when record_bits is true.
static func play(sim: Simulation, bot: BotBase, max_ticks: int = 40000, record_bits: bool = false) -> Dictionary:
    var stats := {
        "won": false, "ticks": 0, "died_seg": -1, "hit_kind": -1,
        "kinds": [0, 0, 0, 0], "catch_pairs": 0, "live_at_arrival": 0,
        "spawned": 0, "digest": 0, "bits": PackedInt32Array(),
    }
    var n := 0
    while sim.run.state != SimTypes.State.ENDED and n < max_ticks:
        var frame := bot.decide(sim.run, sim.tuning)
        if record_bits:
            stats["bits"].append(frame.to_bits())
        sim.step(frame)
        n += 1
        for e in sim.events:
            var type: int = e["type"]
            if type == SimTypes.EventType.STATE_CHANGED and e["to"] == SimTypes.State.RUNNING:
                for k in sim.run.sched_kinds:
                    stats["kinds"][k] += 1
                stats["spawned"] += sim.run.sched_kinds.size()
                for tier in sim.run.sched_tiers:
                    stats["catch_pairs"] += tier
            elif type == SimTypes.EventType.ARRIVED and not e.get("stopped", true):
                # Fast Local builds the next segment schedule without changing FSM state.
                # Count that schedule here just as a stopped segment is counted on RUNNING.
                for k in sim.run.sched_kinds:
                    stats["kinds"][k] += 1
                stats["spawned"] += sim.run.sched_kinds.size()
                for tier in sim.run.sched_tiers:
                    stats["catch_pairs"] += tier
            elif type == SimTypes.EventType.STATE_CHANGED and e["to"] == SimTypes.State.ARRIVING:
                # Hazards that have not yet passed the player must not exist.
                for h in sim.run.hazards:
                    if h.z < h.half_width + sim.tuning.player_half_z:
                        stats["live_at_arrival"] += 1
            elif type == SimTypes.EventType.HIT:
                stats["died_seg"] = sim.run.seg
                stats["hit_kind"] = e.get("kind", -1)
    stats["ticks"] = n
    stats["won"] = sim.run.result == SimTypes.Result.WON
    stats["digest"] = sim.run.digest()
    return stats


## A fresh simulation with hazard generation enabled (the shipped configuration).
static func make_sim(
    run_seed: int,
    tier_b_max: int = 1,
    service: int = SimTypes.Service.SLOW_LOCAL
) -> Simulation:
    var t := Tuning.new()
    t.generate_hazards = true
    t.tier_b_max_per_segment = tier_b_max
    var sim := Simulation.new(t)
    sim.start_run(run_seed, service)
    return sim
