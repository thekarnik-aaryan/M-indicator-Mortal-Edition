extends SceneTree
## Regenerates data/hazards/*.tres and data/tuning.tres from the code defaults.
##   godot --headless --path . --script res://tools/export_defaults.gd
## The shipped game config enables hazard generation; Tuning.new() keeps it off
## so the WP1 behaviour (and its tests) is unchanged.

const NAMES := {
    SimTypes.HazardKind.MAST: "mast",
    SimTypes.HazardKind.PILLAR: "pillar",
    SimTypes.HazardKind.LOW: "low",
    SimTypes.HazardKind.PASSING: "passing",
}


func _init() -> void:
    var loaded: Array[HazardDef] = []
    for d in HazardDef.defaults():
        var path := "res://data/hazards/%s.tres" % NAMES[d.kind]
        var err := ResourceSaver.save(d, path)
        if err != OK:
            push_error("failed to save %s (%d)" % [path, err])
            quit(1)
            return
        loaded.append(ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REPLACE))
    var t := Tuning.new()
    t.generate_hazards = true
    t.hazard_defs = loaded
    var err2 := ResourceSaver.save(t, "res://data/tuning.tres")
    if err2 != OK:
        push_error("failed to save tuning.tres (%d)" % err2)
        quit(1)
        return
    print("exported 4 hazard defs and tuning.tres")
    quit()
