class_name WorldView
extends Node3D
## View-only representation of the run. It reads RunState through a provider
## callable and never writes simulation state (a lint test enforces this).
##
## Coordinates match the simulation: x outward from the coach wall, y up from the
## track bed, z toward the camera; the player stands at z = 0.

var _get_state: Callable
var _tuning: Tuning

@onready var _player: Node3D = $PlayerAvatar


func bind(state_provider: Callable, tuning: Tuning) -> void:
    _get_state = state_provider
    _tuning = tuning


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
