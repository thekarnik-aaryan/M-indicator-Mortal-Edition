extends SceneTree
## Headless test runner:  godot --headless --path . --script res://tests/run_tests.gd
## Discovers tests/test_*.gd, runs every method named test_*, exits non-zero on failure.


func _init() -> void:
    var files: Array[String] = []
    var dir := DirAccess.open("res://tests")
    for f in dir.get_files():
        if f.begins_with("test_") and f.ends_with(".gd"):
            files.append(f)
    files.sort()

    var methods_run := 0
    var assertions := 0
    var failures: Array[String] = []

    for f in files:
        var script = load("res://tests/" + f)
        if script == null or not script.can_instantiate():
            failures.append("%s: script failed to load or compile" % f)
            continue
        var names: Array[String] = []
        for m in script.get_script_method_list():
            if String(m["name"]).begins_with("test_"):
                names.append(String(m["name"]))
        names.sort()
        for n in names:
            var inst = script.new()
            inst.context = "%s::%s" % [f, n]
            inst.call(n)
            methods_run += 1
            assertions += inst.assertions
            failures.append_array(inst.failures)
            print("%s %s" % ["FAIL" if not inst.failures.is_empty() else "ok  ", inst.context])

    print("")
    print("%d test methods, %d assertions, %d failures" % [methods_run, assertions, failures.size()])
    for msg in failures:
        print("  FAILED  " + msg)
    quit(1 if not failures.is_empty() else 0)
