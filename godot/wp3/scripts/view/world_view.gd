class_name WorldView
extends Node3D
## View-only world representation. It reads RunState and never changes simulation state.

var _get_state: Callable
var _tuning: Tuning
var _hazard_views: Dictionary = {}
var _hazard_root: Node3D
var _environment: Node3D
var _hud: CanvasLayer
var _visual_distance := 0.0

@onready var _player: Node3D = $PlayerAvatar

const HAZARD_COLORS := {
    SimTypes.HazardKind.MAST: Color(0.95, 0.48, 0.12),
    SimTypes.HazardKind.LOW: Color(0.95, 0.78, 0.16),
    SimTypes.HazardKind.PILLAR: Color(0.82, 0.22, 0.20),
    SimTypes.HazardKind.PASSING: Color(0.22, 0.62, 0.88),
}

func _ready() -> void:
    _hazard_root = Node3D.new()
    _hazard_root.name = "HazardViews"
    add_child(_hazard_root)

    var environment_script := load("res://scripts/view/mumbai_environment.gd")
    _environment = Node3D.new()
    _environment.name = "MumbaiEnvironment"
    _environment.set_script(environment_script)
    add_child(_environment)

    var hud_script := load("res://scripts/ui/run_hud.gd")
    _hud = CanvasLayer.new()
    _hud.name = "RunHUD"
    _hud.set_script(hud_script)
    add_child(_hud)

    _apply_world_lighting()

func bind(state_provider: Callable, tuning: Tuning) -> void:
    _get_state = state_provider
    _tuning = tuning
    if _environment != null and _environment.has_method("sync_run"):
        var initial_state: RunState = _get_state.call()
        if initial_state != null:
            _environment.sync_run(initial_state, _visual_distance)
    if _hud != null and _hud.has_method("bind"):
        _hud.bind(state_provider)

func _process(delta: float) -> void:
    if not _get_state.is_valid() or _tuning == null:
        return
    var run: RunState = _get_state.call()
    if run == null:
        return
    if run.speed > 0.0:
        _visual_distance += run.speed * delta
    var track_details := get_node_or_null("Track/TrackDetails")
    if track_details != null and track_details.has_method("sync_scroll"):
        track_details.sync_scroll(_visual_distance)
    if _environment != null and _environment.has_method("sync_run"):
        _environment.sync_run(run, _visual_distance)
    if _hud != null and _hud.has_method("sync_run"):
        _hud.sync_run(run)
    sync_view()

## alpha interpolates between the previous and current simulation ticks.
func sync_view(alpha: float = -1.0) -> void:
    if not _get_state.is_valid() or _tuning == null:
        return
    var run: RunState = _get_state.call()
    if run == null:
        return
    var a := alpha if alpha >= 0.0 else Engine.get_physics_interpolation_fraction()
    var p := run.player
    _player.position = Vector3(
        lerpf(p.prev_x, p.x, a),
        _tuning.footboard_y + lerpf(p.prev_y, p.y, a),
        0.0
    )
    _sync_hazards(run, a)

func _sync_hazards(run: RunState, alpha: float) -> void:
    var visible_ids: Dictionary = {}
    for hazard in run.hazards:
        if hazard.hit:
            continue
        var def := _tuning.hazard_def(hazard.kind)
        if def == null:
            continue
        visible_ids[hazard.id] = true
        var view: Node3D = _hazard_views.get(hazard.id)
        if view == null:
            view = _make_hazard_view(hazard.kind, def)
            view.name = "Hazard_%d" % hazard.id
            _hazard_root.add_child(view)
            _hazard_views[hazard.id] = view
        # Child meshes are authored in world X/Y coordinates from HazardDef;
        # only the track-axis coordinate moves with the interpolated hazard.
        view.position = Vector3(0.0, 0.0, lerpf(hazard.prev_z, hazard.z, alpha))
        view.visible = true

    for hazard_id in _hazard_views.keys():
        if not visible_ids.has(hazard_id):
            var stale: Node3D = _hazard_views[hazard_id]
            stale.visible = false
            stale.queue_free()
            _hazard_views.erase(hazard_id)

func _make_hazard_view(kind: int, def: HazardDef) -> Node3D:
    var root := Node3D.new()
    var size_x := maxf(def.x1 - def.x0, 0.02)
    var size_y := maxf(def.y1 - def.y0, 0.02)
    var size_z := maxf(def.half_width * 2.0, 0.02)
    var centre_y := _tuning.footboard_y + (def.y0 + def.y1) * 0.5
    var centre_x := (def.x0 + def.x1) * 0.5
    var steel := _mat(Color(0.24, 0.29, 0.32), 0.7)
    var concrete := _mat(Color(0.47, 0.48, 0.46), 0.08)
    var warning := _mat(Color(0.96, 0.65, 0.08), 0.08)
    var dark := _mat(Color(0.045, 0.055, 0.06), 0.0)
    var body := _mat(HAZARD_COLORS.get(kind, Color.MAGENTA), 0.18)

    match kind:
        SimTypes.HazardKind.MAST:
            _add_cylinder(root, "MastPole", minf(size_x, size_z) * 0.42, size_y, Vector3(centre_x, centre_y, 0.0), steel)
            _add_box(root, "MastWarningBand", Vector3(size_x * 0.98, 0.20, size_z * 0.98), Vector3(centre_x, _tuning.footboard_y + def.y1 * 0.72, 0.0), warning)
            _add_box(root, "MastCrossArm", Vector3(size_x, 0.11, size_z * 1.8), Vector3(centre_x, _tuning.footboard_y + def.y1 - 0.12, 0.0), steel)
        SimTypes.HazardKind.PILLAR:
            _add_box(root, "ConcretePillar", Vector3(size_x, size_y, size_z), Vector3(centre_x, centre_y, 0.0), concrete)
            _add_box(root, "PillarPaintBand", Vector3(size_x * 1.01, 0.34, size_z * 1.01), Vector3(centre_x, _tuning.footboard_y + def.y1 - 0.42, 0.0), warning)
            _add_box(root, "PillarBase", Vector3(size_x * 1.04, 0.16, size_z * 1.04), Vector3(centre_x, _tuning.footboard_y + def.y0 + 0.08, 0.0), dark)
        SimTypes.HazardKind.LOW:
            _add_box(root, "LowBarrierBeam", Vector3(size_x, size_y, size_z), Vector3(centre_x, centre_y, 0.0), warning)
            for i in range(4):
                var z := -size_z * 0.36 + float(i) * size_z * 0.24
                _add_box(root, "BarrierStripe_%d" % i, Vector3(size_x * 0.96, size_y * 0.92, size_z * 0.13), Vector3(centre_x, centre_y, z), dark)
        SimTypes.HazardKind.PASSING:
            _add_box(root, "PassingCoachBody", Vector3(size_x, size_y, size_z), Vector3(centre_x, centre_y, 0.0), body)
            _add_box(root, "PassingCoachRoof", Vector3(size_x * 0.96, 0.18, size_z * 0.98), Vector3(centre_x, _tuning.footboard_y + def.y1 - 0.09, 0.0), steel)
            _add_box(root, "PassingCoachStripe", Vector3(size_x * 1.01, 0.16, size_z * 0.98), Vector3(centre_x, _tuning.footboard_y + def.y0 + size_y * 0.30, 0.0), warning)
            var window_mat := _mat(Color(0.07, 0.13, 0.17), 0.2)
            for i in range(4):
                var z := -size_z * 0.36 + float(i) * size_z * 0.24
                _add_box(root, "PassingWindow_%d" % i, Vector3(0.035, size_y * 0.38, size_z * 0.12), Vector3(def.x1 - 0.03, centre_y + size_y * 0.12, z), window_mat)
            _add_box(root, "PassingUndercarriage", Vector3(size_x * 0.84, 0.28, size_z * 0.94), Vector3(centre_x, _tuning.footboard_y + def.y0 + 0.14, 0.0), dark)
    return root

func _add_box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = size
    var node := MeshInstance3D.new()
    node.name = node_name
    node.mesh = mesh
    node.position = pos
    node.material_override = material
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(node)
    return node

func _add_cylinder(parent: Node3D, node_name: String, radius: float, height: float, pos: Vector3, material: Material) -> MeshInstance3D:
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 8
    var node := MeshInstance3D.new()
    node.name = node_name
    node.mesh = mesh
    node.position = pos
    node.material_override = material
    node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(node)
    return node

func _mat(color: Color, metallic: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic
    material.roughness = 0.86
    return material

func _apply_world_lighting() -> void:
    var world_environment := get_node_or_null("WorldEnvironment") as WorldEnvironment
    if world_environment != null and world_environment.environment != null:
        var environment := world_environment.environment
        environment.background_color = Color("#8fb8c7")
        environment.ambient_light_color = Color("#879da0")
        environment.ambient_light_energy = 0.76
        environment.fog_enabled = true
        environment.fog_light_color = Color("#bdc9c5")
        environment.fog_density = 0.00125
        environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
    var sun := get_node_or_null("Sun") as DirectionalLight3D
    if sun != null:
        sun.light_energy = 1.22
        sun.light_color = Color("#ffe2c0")
        sun.shadow_enabled = true
        sun.directional_shadow_max_distance = 90.0
