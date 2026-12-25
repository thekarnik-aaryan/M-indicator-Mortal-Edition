extends Node3D
## Lightweight trackside detail: sleepers and overhead electrification.

func _ready() -> void:
    var sleeper_mat := _mat(Color(0.22, 0.19, 0.16), 0.05, 0.96)
    var steel_mat := _mat(Color(0.24, 0.29, 0.32), 0.78, 0.34)
    var wire_mat := _mat(Color(0.11, 0.12, 0.13), 0.55, 0.45)
    var concrete_mat := _mat(Color(0.42, 0.42, 0.4), 0.05, 0.95)
    for i in range(55):
        var z := -132.0 + float(i) * 2.4
        _box("Sleeper_%02d" % i, Vector3(7.4, 0.13, 0.34), Vector3(2.35, 0.02, z), sleeper_mat)
        for x in [-0.72, 0.72, 3.98, 5.42]:
            _box("RailSeat_%02d_%s" % [i, str(x)], Vector3(0.3, 0.045, 0.42), Vector3(x, 0.11, z), steel_mat)
    for i in range(7):
        var z := -108.0 + float(i) * 36.0
        _box("CatenaryPole_%02d" % i, Vector3(0.16, 7.4, 0.2), Vector3(6.5, 3.65, z), concrete_mat)
        _box("CatenaryArm_%02d" % i, Vector3(2.6, 0.13, 0.16), Vector3(5.3, 7.15, z), steel_mat)
        _box("Insulator_%02d" % i, Vector3(0.18, 0.28, 0.18), Vector3(4.15, 7.0, z), concrete_mat)
    _box("OverheadContactWire", Vector3(0.035, 0.035, 250.0), Vector3(4.15, 6.86, -10.0), wire_mat)
    _box("MessengerWire", Vector3(0.035, 0.035, 250.0), Vector3(4.15, 7.5, -10.0), wire_mat)

func _box(name: String, size: Vector3, pos: Vector3, mat: Material) -> void:
    var node := MeshInstance3D.new()
    node.name = name
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    node.position = pos
    node.material_override = mat
    add_child(node)

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.metallic = metallic
    m.roughness = roughness
    return m
