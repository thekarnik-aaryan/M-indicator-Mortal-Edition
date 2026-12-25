class_name WorldView
extends Node3D
## View-only representation of the run. It reads RunState through a provider
## callable and never writes simulation state (a lint test enforces this).
##
## Coordinates match the simulation: x outward from the coach wall, y up from the
## track bed, z toward the camera; the player stands at z = 0.

var _get_state: Callable
var _tuning: Tuning
var _hazard_views: Dictionary = {}
var _hazard_root: Node3D

@onready var _player: Node3D = $PlayerAvatar

const HAZARD_COLORS := {
    SimTypes.HazardKind.MAST: Color(0.95, 0.48, 0.12),
    SimTypes.HazardKind.LOW: Color(0.95, 0.78, 0.16),
    SimTypes.HazardKind.PILLAR: Color(0.82, 0.22, 0.20),
    SimTypes.HazardKind.PASSING: Color(0.22, 0.62, 0.88),
}


func bind(state_provider: Callable, tuning: Tuning) -> void:
    _get_state = state_provider
    _tuning = tuning
    if _hazard_root == null:
        _hazard_root = Node3D.new()
        _hazard_root.name = "HazardViews"
        add_child(_hazard_root)


func _process(_delta: float) -> void:
    sync_view()


## Places the view objects for the current state. alpha is the fraction of the way
## from the previous tick to the current one; the default uses the engine's physics
## interpolation fraction (tests pass an explicit value).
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


## Creates simple box visuals directly from the authoritative HazardDef hitboxes.
## These meshes are presentation only; collision remains entirely in Simulation.
func _sync_hazards(run: RunState, alpha: float) -> void:
    var visible_ids: Dictionary = {}
    for hazard in run.hazards:
        if hazard.hit:
            continue
        var def := _tuning.hazard_def(hazard.kind)
        if def == null:
            continue
        visible_ids[hazard.id] = true
        var view: MeshInstance3D = _hazard_views.get(hazard.id)
        if view == null:
            view = _make_hazard_view(hazard.kind, def)
            view.name = "Hazard_%d" % hazard.id
            _hazard_root.add_child(view)
            _hazard_views[hazard.id] = view
        view.position = Vector3(
            (def.x0 + def.x1) * 0.5,
            _tuning.footboard_y + (def.y0 + def.y1) * 0.5,
            lerpf(hazard.prev_z, hazard.z, alpha)
        )
        view.visible = true

    for hazard_id in _hazard_views.keys():
        if not visible_ids.has(hazard_id):
            var stale: MeshInstance3D = _hazard_views[hazard_id]
            stale.visible = false
            # Retired IDs are never reused within a run; remove their visual node.
            stale.queue_free()
            _hazard_views.erase(hazard_id)


func _make_hazard_view(kind: int, def: HazardDef) -> MeshInstance3D:
    var mesh := BoxMesh.new()
    mesh.size = Vector3(
        maxf(def.x1 - def.x0, 0.02),
        maxf(def.y1 - def.y0, 0.02),
        maxf(def.half_width * 2.0, 0.02)
    )
    var material := StandardMaterial3D.new()
    material.albedo_color = HAZARD_COLORS.get(kind, Color.MAGENTA)
    material.roughness = 0.82
    material.cull_mode = BaseMaterial3D.CULL_DISABLED
    var view := MeshInstance3D.new()
    view.mesh = mesh
    view.material_override = material
    view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
    return view
