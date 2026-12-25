class_name BaseTest
extends RefCounted
## Minimal assertion base class and simulation helpers. Test scripts live in
## tests/test_*.gd and expose methods named test_*. The runner creates a fresh
## instance per method.

var failures: Array[String] = []
var assertions: int = 0
var context: String = ""
## The running SceneTree (set by the runner; Engine.get_main_loop() is still null in _init).
var tree: SceneTree


func check(cond: bool, msg: String) -> void:
    assertions += 1
    if not cond:
        failures.append("%s: %s" % [context, msg])


func check_eq(got, expected, msg: String) -> void:
    check(got == expected, "%s (got %s, expected %s)" % [msg, str(got), str(expected)])


func check_near(got: float, expected: float, eps: float, msg: String) -> void:
    check(absf(got - expected) <= eps, "%s (got %s, expected %s +/- %s)" % [msg, str(got), str(expected), str(eps)])


func new_sim(run_seed: int = 1) -> Simulation:
    var sim := Simulation.new(Tuning.new())
    sim.start_run(run_seed)
    return sim


## Steps n ticks with an idle frame.
func idle(sim: Simulation, n: int = 1) -> void:
    var f := InputFrame.new()
    for i in n:
        sim.step(f)


## Steps with idle input until the state is reached (max_ticks guard).
func run_until_state(sim: Simulation, state: int, max_ticks: int = 20000) -> int:
    var n := 0
    var f := InputFrame.new()
    while sim.run.state != state and n < max_ticks:
        sim.step(f)
        n += 1
    return n


func to_running(sim: Simulation) -> void:
    run_until_state(sim, SimTypes.State.RUNNING)


func has_event(events: Array, type: int) -> bool:
    for e in events:
        if e["type"] == type:
            return true
    return false
