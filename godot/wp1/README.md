# M-Indicator: Mortal Edition (Godot 4.8)

Work Package 1: simulation foundation only. No rendering, collision, or hazard generation yet.

## Run the tests

    GODOT=/path/to/Godot_v4.8-stable_linux.x86_64 ./tools/run_tests.sh

Exits non-zero on any failure. Pinned engine for this package: Godot 4.8 stable.

## Layout

    project.godot            Compatibility renderer, 60 Hz physics tick
    data/tuning.tres         Default Tuning resource (every constant)
    scripts/data/tuning.gd   Tuning resource class
    scripts/sim/             Pure simulation (RefCounted only; enforced by a lint test)
      sim_types.gd           Enums: State, Lateral, Vertical, HazardKind, Result, EventType
      input_frame.gd         One tick of input (thrust held, jump edge, shove edge)
      player_state.gd        Player data (counters; lateral/vertical states are derived)
      hazard_state.gd        Minimal hazard record (position, width, kind)
      run_state.gd           Full state + digest() for determinism tests
      timeline.gd            Closed-form speed / stopping-distance / platform profile
      player_rules.gd        Thrust, jump, catch, stumble rules (one tick)
      simulation.gd          FSM + fixed per-tick order; apply_hit() and add_hazard() hooks
    tests/                   Headless runner + 46 test methods

## Not in this package

Swept collision, hazard definitions and generation, solvability validator, bots, any
view or UI code. `Simulation.apply_hit()` and `Simulation.add_hazard()` are the hooks the
next package attaches to.
