extends BaseTest
## The view must never write simulation state. Only SimRunner and RunController
## (the wiring) may touch the Simulation; WorldView and CameraRig may not.

const VIEW_ONLY := ["world_view.gd", "camera_rig.gd"]
const FORBIDDEN := [
    "Simulation", ".step(", "apply_hit", "add_hazard", "start_run",
    "SimRunner", "InputFrame", "InputLatch", ".run.",
]


func test_world_and_camera_scripts_cannot_drive_the_simulation() -> void:
    for f in VIEW_ONLY:
        var text := FileAccess.get_file_as_string("res://scripts/view/" + f)
        check(text.length() > 100, "%s was read" % f)
        var line_no := 0
        for line in text.split("\n"):
            line_no += 1
            var code: String = line.split("#")[0]
            for token in FORBIDDEN:
                check(code.find(token) < 0, "%s:%d uses forbidden token '%s'" % [f, line_no, token])


func test_view_scripts_do_not_contain_gameplay_rules() -> void:
    # Rules live in scripts/sim. The view may not reimplement them.
    for f in ["world_view.gd", "sim_runner.gd", "run_controller.gd", "input_latch.gd", "camera_rig.gd"]:
        var text := FileAccess.get_file_as_string("res://scripts/view/" + f)
        for token in ["thrust_budget", "catch_min_tick", "stumble", "swept_hit", "HazardGenerator"]:
            check(text.find(token) < 0, "%s does not reference '%s'" % [f, token])
