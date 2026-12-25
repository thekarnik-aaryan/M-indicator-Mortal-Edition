extends BaseTest
## Enforces spec Sec 1: nothing under scripts/sim may touch nodes, input devices,
## wall-clock time, randomness or trigonometry.

const FORBIDDEN := [
    "extends Node", "extends Control", "extends Node3D", "extends Resource",
    "Input.", "get_tree", "Time.", "OS.", "Engine.", "DisplayServer",
    "randi", "randf", "randomize", "RandomNumberGenerator",
    "sin(", "cos(", "tan(", "preload(", "load(",
]


func test_sim_scripts_are_pure() -> void:
    var dir := DirAccess.open("res://scripts/sim")
    var scanned := 0
    for f in dir.get_files():
        if not f.ends_with(".gd"):
            continue
        scanned += 1
        var text := FileAccess.get_file_as_string("res://scripts/sim/" + f)
        check(text.find("extends RefCounted") >= 0, "%s extends RefCounted" % f)
        var line_no := 0
        for line in text.split("\n"):
            line_no += 1
            var code: String = line.split("#")[0]
            for token in FORBIDDEN:
                check(code.find(token) < 0, "%s:%d uses forbidden token '%s'" % [f, line_no, token])
    check(scanned >= 8, "scanned the sim scripts (%d)" % scanned)
