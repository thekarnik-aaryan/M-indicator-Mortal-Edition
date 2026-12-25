extends SceneTree
## Regenerates scenes/run.tscn (greybox). Run after `godot --headless --path . --import`:
##   godot --headless --path . --script res://tools/build_run_scene.gd
## Greybox only: plain grey boxes laid out in the simulation's coordinates
## (x outward from the coach wall, y up, z toward the camera, player at z = 0).
## Replace the meshes with art later; keep the node names and positions.

const DOOR_SPACING := 12.0
const DOOR_COUNT := 11 # z = -60 .. +60

var _root: Node
var _materials := {}


func _init() -> void:
    var t := Tuning.new()
    var root := Node3D.new()
    root.name = "Run"
    root.set_script(load("res://scripts/view/run_controller.gd"))
    _root = root

    var runner := _add(root, Node.new(), "SimRunner")
    runner.set_script(load("res://scripts/view/sim_runner.gd"))

    var world := _add(root, Node3D.new(), "World")
    world.set_script(load("res://scripts/view/world_view.gd"))

    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color(0.86, 0.70, 0.52)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(0.75, 0.75, 0.78)
    env.ambient_light_energy = 0.7
    var we := WorldEnvironment.new()
    we.environment = env
    _add(world, we, "WorldEnvironment")

    var sun := DirectionalLight3D.new()
    sun.rotation_degrees = Vector3(-50.0, -35.0, 0.0)
    sun.light_energy = 1.0
    _add(world, sun, "Sun")

    var rig := _add(world, Node3D.new(), "CameraRig")
    rig.set_script(load("res://scripts/view/camera_rig.gd"))
    var cam := Camera3D.new()
    cam.current = true
    cam.near = 0.1
    cam.far = 260.0
    _add(rig, cam, "Camera3D")

    # Train: coach wall at x = 1.5 (the low barrier hitbox starts exactly there).
    var train := _add(world, Node3D.new(), "Train")
    _box(train, "CoachBody", Vector3(3.0, 3.2, 132.0), Vector3(0.0, 2.4, 0.0), Color(0.80, 0.80, 0.80))
    _box(train, "Roof", Vector3(3.1, 0.2, 132.0), Vector3(0.0, 4.1, 0.0), Color(0.62, 0.62, 0.62))
    _box(train, "Undercarriage", Vector3(2.0, 0.6, 132.0), Vector3(0.0, 0.5, 0.0), Color(0.25, 0.25, 0.27))
    # Footboard top surface at y = footboard_y.
    _box(train, "Footboard", Vector3(0.8, 0.1, 132.0), Vector3(1.9, t.footboard_y - 0.05, 0.0), Color(0.45, 0.45, 0.47))
    var doors := _add(train, Node3D.new(), "Doors")
    for i in DOOR_COUNT:
        var z := -60.0 + DOOR_SPACING * float(i)
        _box(doors, "Door_%d" % i, Vector3(0.06, 2.4, 2.4), Vector3(1.53, 2.3, z), Color(0.30, 0.30, 0.34))

    var track := _add(world, Node3D.new(), "Track")
    _box(track, "Ground", Vector3(80.0, 0.2, 320.0), Vector3(8.0, -0.1, -70.0), Color(0.35, 0.33, 0.30))
    for rail in [["Rail_A1", -0.72], ["Rail_A2", 0.72], ["Rail_B1", 3.98], ["Rail_B2", 5.42]]:
        _box(track, rail[0], Vector3(0.1, 0.14, 320.0), Vector3(rail[1], 0.13, -70.0), Color(0.62, 0.62, 0.65))

    # Player placeholder: the hurtbox as a box. The node origin is at the feet.
    var player := _add(world, Node3D.new(), "PlayerAvatar")
    player.position = Vector3(t.lateral_out_x, t.footboard_y, 0.0)
    _box(player, "Body", Vector3(2.0 * t.player_half_x, t.player_height, 2.0 * t.player_half_z), Vector3(0.0, t.player_height * 0.5, 0.0), Color(0.93, 0.45, 0.18))

    var packed := PackedScene.new()
    var err := packed.pack(root)
    if err != OK:
        push_error("pack failed (%d)" % err)
        quit(1)
        return
    err = ResourceSaver.save(packed, "res://scenes/run.tscn")
    if err != OK:
        push_error("save failed (%d)" % err)
        quit(1)
        return
    print("saved res://scenes/run.tscn")
    root.free()
    quit()


func _add(parent: Node, child: Node, node_name: String) -> Node:
    child.name = node_name
    parent.add_child(child)
    child.owner = _root
    return child


func _box(parent: Node, node_name: String, size: Vector3, pos: Vector3, color: Color) -> MeshInstance3D:
    var mi := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = size
    mi.mesh = mesh
    mi.material_override = _material(color)
    mi.position = pos
    _add(parent, mi, node_name)
    return mi


func _material(color: Color) -> StandardMaterial3D:
    var key := color.to_html()
    if not _materials.has(key):
        var m := StandardMaterial3D.new()
        m.albedo_color = color
        m.roughness = 1.0
        _materials[key] = m
    return _materials[key]
