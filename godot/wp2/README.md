# M-Indicator: Mortal Edition (Godot 4.8)

Simulation only: no rendering or UI yet. Pinned engine for these packages: Godot 4.8 stable.

## Run the tests

    GODOT=/path/to/Godot_v4.8-stable_linux.x86_64 ./tools/run_tests.sh        # ~25 s, 106 test methods
    godot --headless --path . --script res://tools/bot_sweep.gd -- 150          # ~70 s, 300 full runs

Both exit non-zero on failure. `data/*.tres` can be regenerated from the code defaults with
`tools/export_defaults.gd` (a test keeps the two in sync).

## Layout

    project.godot              Compatibility renderer, 60 Hz physics tick
    data/tuning.tres           Shipped config (hazard generation ON, references the 4 hazard defs)
    data/hazards/*.tres        mast, pillar, low, passing hitboxes and spawn weights
    scripts/data/              Tuning and HazardDef resource classes
    scripts/sim/               Pure simulation (RefCounted only; a lint test enforces it)
      simulation.gd            FSM + fixed per-tick order; collision, spawning, shove, hit hook
      player_rules.gd          Thrust, jump, catch, stumble
      timeline.gd              Closed-form speed / stopping distance / platform profile
      hit_math.gd              Swept collision (cannot tunnel)
      hazard_generator.gd      Seeded schedule per (run seed, segment)
      solvability_validator.gd Makes every schedule survivable; independent validate()
      hazard_schedule.gd       Schedule container
      sim_rng.gd               Self-contained deterministic PRNG
      run_state.gd             Full state + 64-bit digest()
      player_state.gd, hazard_state.gd, input_frame.gd, sim_types.gd
    tests/                     Headless runner + suites; tests/bots/ holds the bot harness
    tools/                     run_tests.sh, bot_sweep.gd, export_defaults.gd

## Switches worth knowing

`Tuning.generate_hazards` defaults to false so `Tuning.new()` behaves exactly like Work
Package 1; `data/tuning.tres` turns it on. `tier_b_from_segment` / `tier_b_max_per_segment`
control how many catch-required gaps a segment may contain (see the validator header).

## Not yet implemented

Views, UI, touch controls, audio, art, export presets, performance measurement on devices.
