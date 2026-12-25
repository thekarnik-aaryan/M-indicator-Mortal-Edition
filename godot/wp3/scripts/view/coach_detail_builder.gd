extends Node3D
## Adds low-cost authored detail to the greybox coach. Presentation only.

const BODY_X := 1.555
const WINDOW_Y := 2.72
const DOOR_Y := 2.2
const DOOR_ZS := [-60.0, -48.0, -36.0, -24.0, -12.0, 0.0, 12.0, 24.0, 36.0, 48.0, 60.0]
const WINDOW_ZS := [-54.0, -42.0, -30.0, -18.0, -6.0, 6.0, 18.0, 30.0, 42.0, 54.0]

var _white: StandardMaterial3D
var _steel: StandardMaterial3D
var _dark: StandardMaterial3D
var _yellow: StandardMaterial3D
var _rubber: StandardMaterial3D

func _ready() -> void:
    _white = _mat(Color(0.92, 0.93, 0.9), 0.55, 0.35)
    _steel = _mat(Color(0.32, 0.38, 0.42), 0.72, 0.32)
    _dark = _mat(Color(0.045, 0.065, 0.085), 0.2, 0.25)
    _yellow = _mat(Color(0.95, 0.68, 0.12), 0.35, 0.4)
    _rubber = _mat(Color(0.035, 0.04, 0.045), 0.0, 0.95)
    _add_window_frames()
    _add_window_grilles()
    _add_door_details()
    _add_roof_details()
    _add_bogies_and_wheels()
    _add_coach_markings()

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.metallic = metallic
    m.roughness = roughness
    return m

func _box(parent: Node3D, name: String, size: Vector3, pos: Vector3, mat: Material) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.name = name
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    node.position = pos
    node.material_override = mat
    parent.add_child(node)
    return node

func _cylinder(parent: Node3D, name: String, radius: float, height: float, pos: Vector3, mat: Material, axis_x := false) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.name = name
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = height
    mesh.radial_segments = 12
    node.mesh = mesh
    node.position = pos
    if axis_x:
        node.rotation.z = PI * 0.5
    node.material_override = mat
    parent.add_child(node)
    return node

func _add_window_frames() -> void:
    for i in range(WINDOW_ZS.size()):
        var z: float = WINDOW_ZS[i]
        var half_z := 1.78
        var half_y := 0.61
        var x := BODY_X + 0.035
        _box(self, "WindowFrameTop_%02d" % i, Vector3(0.075, 0.075, half_z * 2.0 + 0.12), Vector3(x, WINDOW_Y + half_y, z), _steel)
        _box(self, "WindowFrameBottom_%02d" % i, Vector3(0.075, 0.065, half_z * 2.0 + 0.12), Vector3(x, WINDOW_Y - half_y, z), _steel)
        _box(self, "WindowFrameFront_%02d" % i, Vector3(0.075, half_y * 2.0, 0.065), Vector3(x, WINDOW_Y, z - half_z), _steel)
        _box(self, "WindowFrameBack_%02d" % i, Vector3(0.075, half_y * 2.0, 0.065), Vector3(x, WINDOW_Y, z + half_z), _steel)
        _box(self, "WindowDivider_%02d" % i, Vector3(0.085, half_y * 2.0, 0.045), Vector3(x + 0.008, WINDOW_Y, z), _steel)


func _add_window_grilles() -> void:
    # Open-window safety bars are a recognisable feature of Mumbai suburban stock.
    # They sit slightly proud of the tinted window plane and do not affect collision.
    for i in range(WINDOW_ZS.size()):
        var z: float = WINDOW_ZS[i]
        var x := BODY_X + 0.105
        for bar_index in range(4):
            var bar_z := z - 1.20 + float(bar_index) * 0.80
            _cylinder(self, "WindowVerticalBar_%02d_%02d" % [i, bar_index], 0.025, 1.12, Vector3(x, WINDOW_Y, bar_z), _steel)
        for bar_index in range(2):
            var bar_y := WINDOW_Y - 0.25 + float(bar_index) * 0.48
            _box(self, "WindowHorizontalBar_%02d_%02d" % [i, bar_index], Vector3(0.045, 0.045, 3.25), Vector3(x, bar_y, z), _steel)

func _add_door_details() -> void:
    for i in range(DOOR_ZS.size()):
        var z: float = DOOR_ZS[i]
        var x := 1.635
        for side in [-1.0, 1.0]:
            _box(self, "DoorJamb_%02d_%s" % [i, str(side)], Vector3(0.09, 2.25, 0.085), Vector3(x, DOOR_Y, z + side * 0.79), _steel)
            _cylinder(self, "GrabRail_%02d_%s" % [i, str(side)], 0.035, 1.75, Vector3(x + 0.045, 2.2, z + side * 0.63), _yellow)
        _box(self, "DoorThreshold_%02d" % i, Vector3(0.2, 0.075, 1.55), Vector3(1.66, 1.08, z), _steel)
        _box(self, "DoorWarning_%02d" % i, Vector3(0.035, 0.28, 0.055), Vector3(1.69, 3.05, z), _yellow)

func _add_roof_details() -> void:
    for i in range(22):
        var z := -63.0 + float(i) * 6.0
        _box(self, "RoofRib_%02d" % i, Vector3(3.0, 0.055, 0.12), Vector3(0.0, 4.23, z), _steel)
    for z in [-48.0, -24.0, 0.0, 24.0, 48.0]:
        _box(self, "RoofVent_%s" % str(z), Vector3(1.15, 0.16, 2.0), Vector3(0.0, 4.3, z), _steel)
        for j in range(5):
            _box(self, "VentSlot_%s_%02d" % [str(z), j], Vector3(0.9, 0.018, 0.055), Vector3(0.0, 4.39, z - 0.7 + j * 0.35), _dark)

func _add_bogies_and_wheels() -> void:
    for z in [-46.0, 46.0]:
        _box(self, "BogieFrame_%s" % str(z), Vector3(2.15, 0.38, 5.2), Vector3(0.0, 0.48, z), _dark)
        for side in [-1.0, 1.0]:
            for offset in [-1.65, 1.65]:
                _cylinder(self, "Wheel_%s_%s_%s" % [str(z), str(side), str(offset)], 0.48, 0.22, Vector3(side * 1.05, 0.48, z + offset), _rubber, true)
                _cylinder(self, "WheelHub_%s_%s_%s" % [str(z), str(side), str(offset)], 0.19, 0.24, Vector3(side * 1.05, 0.48, z + offset), _steel, true)

func _add_coach_markings() -> void:
    var sign := Label3D.new()
    sign.name = "CoachNumber"
    sign.text = "WESTERN RAILWAY  •  2nd CLASS"
    sign.font_size = 30
    sign.pixel_size = 0.006
    sign.modulate = Color(0.12, 0.16, 0.2)
    sign.position = Vector3(1.61, 3.62, -2.0)
    sign.rotation.y = PI * 0.5
    add_child(sign)
    var route := Label3D.new()
    route.name = "WesternRouteMarking"
    route.text = "पश्चिम रेल्वे  /  WESTERN RAILWAY"
    route.font_size = 22
    route.pixel_size = 0.005
    route.modulate = Color(0.18, 0.20, 0.21)
    route.position = Vector3(1.62, 1.55, 18.0)
    route.rotation.y = PI * 0.5
    add_child(route)
    var destination := Label3D.new()
    destination.name = "DestinationBoard"
    destination.text = "CHURCHGATE  -  DADAR"
    destination.font_size = 28
    destination.pixel_size = 0.005
    destination.modulate = Color(0.96, 0.79, 0.25)
    destination.position = Vector3(1.63, 3.85, -38.0)
    destination.rotation.y = PI * 0.5
    destination.outline_size = 5
    destination.outline_modulate = Color(0.05, 0.07, 0.09)
    add_child(destination)
    for z in [-58.0, -34.0, -10.0, 14.0, 38.0, 58.0]:
        _box(self, "BodySeam_%s" % str(z), Vector3(0.035, 2.65, 0.035), Vector3(1.56, 2.45, z), _white)
        _box(self, "DoorStepGrip_%s" % str(z), Vector3(0.10, 0.055, 1.15), Vector3(1.77, 0.91, z), _yellow)
