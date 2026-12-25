class_name CameraRig
extends Node3D
## Landscape gameplay camera: outside the train, behind the player, looking down
## the line (framing taken from the HTML prototype). The central 16:9 action frame
## is always fully visible: vertical FOV is fixed for aspects at or above 16:9 and
## horizontal FOV is fixed below it (spec Sec 6).

const REFERENCE_ASPECT := 16.0 / 9.0

@export var camera_position := Vector3(7.0, 3.4, 11.0)
@export var look_target := Vector3(1.6, 1.9, -9.0)
## Vertical field of view (degrees) at exactly 16:9.
@export var vertical_fov_at_16x9: float = 50.0

@onready var _camera: Camera3D = $Camera3D


func _ready() -> void:
    _camera.look_at_from_position(camera_position, look_target)
    get_viewport().size_changed.connect(_update_projection)
    _update_projection()


func _update_projection() -> void:
    var size := get_viewport().get_visible_rect().size
    if size.y <= 0.0:
        return
    var p := projection_for_aspect(size.x / size.y, vertical_fov_at_16x9)
    _camera.keep_aspect = p["keep_aspect"]
    _camera.fov = p["fov"]


## {keep_aspect, fov} (degrees) for a viewport aspect ratio.
static func projection_for_aspect(aspect: float, vfov_at_16x9: float) -> Dictionary:
    if aspect >= REFERENCE_ASPECT:
        return {"keep_aspect": Camera3D.KEEP_HEIGHT, "fov": vfov_at_16x9}
    var half_v := deg_to_rad(vfov_at_16x9) * 0.5
    var hfov := rad_to_deg(2.0 * atan(tan(half_v) * REFERENCE_ASPECT))
    return {"keep_aspect": Camera3D.KEEP_WIDTH, "fov": hfov}
