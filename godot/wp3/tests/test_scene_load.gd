extends BaseTest
## Loads scenes/run.tscn and checks structure, wiring to the existing simulation, the
## greybox train and the landscape camera.

const RUN_SCENE := "res://scenes/run.tscn"


func _tree() -> SceneTree:
    return tree


## Instantiates the Run scene inside the live tree (so _ready runs). Caller frees it.
func _boot() -> RunController:
    var packed := load(RUN_SCENE) as PackedScene
    var run := packed.instantiate() as RunController
    _tree().root.add_child(run)
    return run


func _free(run: Node) -> void:
    _tree().root.remove_child(run)
    run.free()


func test_scene_loads_with_the_expected_nodes() -> void:
    var packed := load(RUN_SCENE) as PackedScene
    check(packed != null, "run.tscn loads")
    var run := packed.instantiate()
    check(run is RunController, "root is a RunController")
    var expected := {
        "SimRunner": SimRunner,
        "World": WorldView,
        "World/WorldEnvironment": WorldEnvironment,
        "World/Sun": DirectionalLight3D,
        "World/CameraRig": CameraRig,
        "World/CameraRig/Camera3D": Camera3D,
        "World/Train/CoachBody": MeshInstance3D,
        "World/Train/Roof": MeshInstance3D,
        "World/Train/Undercarriage": MeshInstance3D,
        "World/Train/Footboard": MeshInstance3D,
        "World/Train/Doors": Node3D,
        "World/Track/Ground": MeshInstance3D,
        "World/Track/Rail_A1": MeshInstance3D,
        "World/PlayerAvatar": Node3D,
        "World/PlayerAvatar/Body": MeshInstance3D,
    }
    for path in expected:
        var node := run.get_node_or_null(path)
        check(node != null and is_instance_of(node, expected[path]), "node %s exists with the right type" % path)
    check_eq(run.get_node("World/Train/Doors").get_child_count(), 11, "eleven door markers (a door every 12 m)")
    run.free()


func test_run_scene_boots_and_drives_the_existing_simulation() -> void:
    var run := _boot()
    var runner := run.get_node("SimRunner") as SimRunner
    check(runner.simulation != null, "SimRunner started a Simulation in _ready")
    var state := runner.get_run_state()
    check_eq(state.state, SimTypes.State.DWELL, "starts dwelling at Churchgate")
    check_eq(state.run_seed, 1, "default seed")
    check(runner.simulation.tuning.generate_hazards, "uses the shipped data/tuning.tres (hazard generation on)")
    for i in 450:
        runner.advance(InputFrame.new())
    state = runner.get_run_state()
    check_eq(state.tick, 450, "450 ticks advanced")
    check_eq(state.state, SimTypes.State.RUNNING, "departed and running")
    check(state.speed > 15.0, "moving at segment speed (%.2f m/s)" % state.speed)
    _free(run)


func test_world_view_mirrors_the_player_state() -> void:
    var run := _boot()
    var runner := run.get_node("SimRunner") as SimRunner
    var world := run.get_node("World") as WorldView
    var avatar := run.get_node("World/PlayerAvatar") as Node3D
    var t := runner.simulation.tuning
    world.sync_view(1.0)
    check_near(avatar.position.x, t.lateral_out_x, 1e-4, "starts out on the footboard (x)")
    check_near(avatar.position.y, t.footboard_y, 1e-4, "feet on the footboard (y)")
    check_near(avatar.position.z, 0.0, 1e-4, "at z = 0")
    while runner.get_run_state().state != SimTypes.State.RUNNING:
        runner.advance(InputFrame.new())
    for i in 20:
        runner.advance(InputFrame.make(true))
    world.sync_view(1.0)
    var p := runner.get_run_state().player
    check(p.x < t.lateral_out_x - 0.3, "the simulation moved the player in (x = %.3f)" % p.x)
    check_near(avatar.position.x, p.x, 1e-4, "the avatar follows x")
    runner.advance(InputFrame.make(false, true))
    runner.advance(InputFrame.new())
    world.sync_view(1.0)
    check(avatar.position.y > t.footboard_y + 0.05, "the avatar rises with the jump (y = %.3f)" % avatar.position.y)
    check_near(avatar.position.y, t.footboard_y + p.y, 1e-4, "the avatar follows y")
    # Interpolation: alpha 0 shows the previous tick, alpha 1 the current one.
    world.sync_view(0.0)
    check_near(avatar.position.y, t.footboard_y + p.prev_y, 1e-4, "alpha 0 shows the previous tick")
    _free(run)


func test_greybox_train_matches_the_collision_coordinates() -> void:
    var run := _boot()
    var t := (run.get_node("SimRunner") as SimRunner).simulation.tuning
    var body := run.get_node("World/Train/CoachBody") as MeshInstance3D
    var wall_x := body.position.x + (body.mesh as BoxMesh).size.x * 0.5
    check_near(wall_x, t.hazard_def(SimTypes.HazardKind.LOW).x0, 1e-4, "the coach wall is where the low barrier hitbox starts (x = 1.5)")
    var foot := run.get_node("World/Train/Footboard") as MeshInstance3D
    check_near(foot.position.y + (foot.mesh as BoxMesh).size.y * 0.5, t.footboard_y, 1e-4, "footboard top is footboard_y")
    check(foot.position.x - (foot.mesh as BoxMesh).size.x * 0.5 <= wall_x + 1e-4, "footboard starts at the wall")
    var hurt := run.get_node("World/PlayerAvatar/Body") as MeshInstance3D
    var size := (hurt.mesh as BoxMesh).size
    check_near(size.x, 2.0 * t.player_half_x, 1e-4, "placeholder width is the hurtbox width")
    check_near(size.y, t.player_height, 1e-4, "placeholder height is the hurtbox height")
    check_near(size.z, 2.0 * t.player_half_z, 1e-4, "placeholder depth is the hurtbox depth")
    var coach_len := (body.mesh as BoxMesh).size.z
    check(coach_len >= 130.0, "the coach spans the whole visible line (%.0f m)" % coach_len)
    var doors := run.get_node("World/Train/Doors")
    check_near((doors.get_child(5) as Node3D).position.z, 0.0, 1e-4, "a door sits at z = 0, the player's door")
    _free(run)


func test_camera_is_set_for_the_landscape_gameplay_view() -> void:
    var run := _boot()
    var cam := run.get_node("World/CameraRig/Camera3D") as Camera3D
    check(cam.current, "the gameplay camera is current")
    check(cam.global_position.is_equal_approx(Vector3(7.0, 3.4, 11.0)), "outside the train, behind the player (%s)" % str(cam.global_position))
    var forward := -cam.global_transform.basis.z
    check(forward.z < -0.9, "looks down the line, toward -z (%s)" % str(forward))
    check(forward.x < 0.0, "and slightly toward the train (-x)")
    var t := (run.get_node("SimRunner") as SimRunner).simulation.tuning
    var player_pos := Vector3(t.lateral_out_x, t.footboard_y + 0.9, 0.0)
    check(cam.is_position_in_frustum(player_pos), "the player is in view")
    for z in [0.0, -12.0, -24.0, -36.0, -50.0]:
        check(cam.is_position_in_frustum(Vector3(2.0, 2.0, z)), "the track and train are in view at z = %.0f" % z)
    check(not cam.is_position_in_frustum(Vector3(2.0, 2.0, 40.0)), "nothing behind the camera is in view")
    # The headless dummy window is 64x64 (a 1:1 visible rect), so first check the wiring:
    # the camera uses the projection for the viewport's actual aspect.
    var rig := run.get_node("World/CameraRig") as CameraRig
    var size := rig.get_viewport().get_visible_rect().size
    var expected := CameraRig.projection_for_aspect(size.x / size.y, rig.vertical_fov_at_16x9)
    check_eq(cam.keep_aspect, expected["keep_aspect"], "camera uses the projection for the live aspect (%.2f)" % (size.x / size.y))
    check_near(cam.fov, expected["fov"], 1e-4, "and its FOV")
    check(rig.get_viewport().size_changed.is_connected(rig._update_projection), "the rig re-projects when the viewport resizes")
    # Then a 16:9 viewport keeps the vertical FOV.
    tree.root.size = Vector2i(1920, 1080)
    rig._update_projection()
    var size2 := rig.get_viewport().get_visible_rect().size
    check_near(size2.x / size2.y, 16.0 / 9.0, 1e-3, "the test viewport is now 16:9 (%s)" % str(size2))
    check_eq(cam.keep_aspect, Camera3D.KEEP_HEIGHT, "16:9 keeps the vertical FOV")
    check_near(cam.fov, 50.0, 1e-4, "vertical FOV 50 degrees at 16:9")
    _free(run)


func test_projection_keeps_the_16x9_action_frame_at_other_aspects() -> void:
    var wide := CameraRig.projection_for_aspect(20.0 / 9.0, 50.0)
    check_eq(wide["keep_aspect"], Camera3D.KEEP_HEIGHT, "20:9 phone keeps the vertical FOV")
    check_near(wide["fov"], 50.0, 1e-9, "and shows more to the sides")
    var exact := CameraRig.projection_for_aspect(16.0 / 9.0, 50.0)
    check_eq(exact["keep_aspect"], Camera3D.KEEP_HEIGHT, "exactly 16:9")
    var tablet := CameraRig.projection_for_aspect(4.0 / 3.0, 50.0)
    check_eq(tablet["keep_aspect"], Camera3D.KEEP_WIDTH, "4:3 tablet keeps the horizontal FOV")
    check_near(tablet["fov"], 79.4, 0.1, "horizontal FOV of the 16:9 frame (%.2f degrees)" % tablet["fov"])


func test_sim_runner_steps_one_tick_per_physics_tick_and_consumes_input() -> void:
    var run := _boot()
    var runner := run.get_node("SimRunner") as SimRunner
    var dt := 1.0 / float(Engine.physics_ticks_per_second)
    check_eq(Engine.physics_ticks_per_second, 60, "project runs physics at 60 Hz")
    for i in 5:
        runner._physics_process(dt)
    check_eq(runner.get_run_state().tick, 5, "one simulation tick per physics tick")
    var guard := 0
    while runner.get_run_state().state != SimTypes.State.RUNNING and guard < 2000:
        runner._physics_process(dt)
        guard += 1
    check(guard < 2000, "reached RUNNING through physics ticks alone")
    # A jump pressed between ticks reaches the very next tick, once.
    var ev := InputEventAction.new()
    ev.action = InputLatch.JUMP
    ev.pressed = true
    runner._unhandled_input(ev)
    runner._physics_process(dt)
    check(runner.get_run_state().player.air_tick >= 1, "the latched jump took off on the next tick")
    var before := runner.get_run_state().tick
    runner._physics_process(dt)
    check_eq(runner.get_run_state().tick, before + 1, "and the next tick advanced once more")
    # A finished run stops advancing.
    check(runner.simulation.apply_hit(), "a hit is accepted while RUNNING")
    guard = 0
    while runner.get_run_state().state != SimTypes.State.ENDED and guard < 500:
        runner._physics_process(dt)
        guard += 1
    check(guard < 500, "the run ended through physics ticks alone")
    var ended_at := runner.get_run_state().tick
    runner._physics_process(dt)
    check_eq(runner.get_run_state().tick, ended_at, "no ticks after ENDED")
    _free(run)


func test_fast_local_scene_selects_fast_service() -> void:
    var packed := load("res://scenes/run_fast.tscn") as PackedScene
    check(packed != null, "run_fast.tscn loads")
    if packed == null:
        return
    var run := packed.instantiate() as RunController
    check(run != null, "Fast Local scene inherits the RunController")
    if run == null:
        return
    _tree().root.add_child(run)
    var runner := run.get_node("SimRunner") as SimRunner
    check_eq(runner.get_run_state().service, SimTypes.Service.FAST_LOCAL, "scene selects Fast Local")
    var guard := 0
    while runner.get_run_state().state != SimTypes.State.RUNNING and guard < 500:
        runner.advance(InputFrame.new())
        guard += 1
    check(guard < 500, "Fast Local departs")
    check_near(runner.get_run_state().speed, 17.45, 1e-9, "first Fast Local segment starts at 17.45 m/s")
    _free(run)
