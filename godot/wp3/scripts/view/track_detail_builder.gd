extends Node3D
## Low-poly railway detail. Meshes are instanced to keep draw calls modest.
## Scrolling is visual-only; the simulation remains authoritative for hazards.

const SLEEPER_STEP := 2.4
const CATENARY_STEP := 36.0

var _sleepers_root: Node3D
var _catenary_root: Node3D

func _ready() -> void:
    _sleepers_root = Node3D.new()
    _sleepers_root.name = "ScrollingSleepers"
    add_child(_sleepers_root)
    _catenary_root = Node3D.new()
    _catenary_root.name = "ScrollingElectrification"
    add_child(_catenary_root)
    _build_sleepers()
    _build_electrification()

func sync_scroll(distance_m: float) -> void:
    # Repeating intervals make the reset visually seamless.
    _sleepers_root.position.z = fposmod(distance_m, SLEEPER_STEP)
    _catenary_root.position.z = fposmod(distance_m, CATENARY_STEP)

func _build_sleepers() -> void:
    var sleeper_mesh := BoxMesh.new()
    sleeper_mesh.size = Vector3(7.8, 0.14, 0.34)
    var sleeper_mat := _mat(Color(0.24, 0.20, 0.16), 0.02, 0.98)
    var transforms: Array[Transform3D] = []
    for i in range(150):
        var z := -360.0 + float(i) * SLEEPER_STEP
        transforms.append(Transform3D(Basis.IDENTITY, Vector3(2.35, 0.015, z)))
    _add_multimesh(_sleepers_root, sleeper_mesh, transforms, sleeper_mat, "ConcreteSleepers")

    var seat_mesh := BoxMesh.new()
    seat_mesh.size = Vector3(0.34, 0.055, 0.42)
    var seat_mat := _mat(Color(0.20, 0.25, 0.27), 0.65, 0.55)
    var seat_transforms: Array[Transform3D] = []
    for i in range(150):
        var z := -360.0 + float(i) * SLEEPER_STEP
        for x in [-0.72, 0.72, 3.98, 5.42]:
            seat_transforms.append(Transform3D(Basis.IDENTITY, Vector3(x, 0.115, z)))
    _add_multimesh(_sleepers_root, seat_mesh, seat_transforms, seat_mat, "RailSeats")

    var ballast := _box(self, "BallastBed", Vector3(8.6, 0.18, 380.0), Vector3(2.35, -0.08, -170.0), _mat(Color(0.36, 0.34, 0.31), 0.0, 1.0))
    ballast.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _build_electrification() -> void:
    var pole_mesh := BoxMesh.new()
    pole_mesh.size = Vector3(0.19, 7.5, 0.24)
    var pole_mat := _mat(Color(0.33, 0.38, 0.39), 0.62, 0.5)
    var pole_transforms: Array[Transform3D] = []
    for i in range(14):
        var z := -432.0 + float(i) * CATENARY_STEP
        pole_transforms.append(Transform3D(Basis.IDENTITY, Vector3(6.8, 3.72, z)))
    _add_multimesh(_catenary_root, pole_mesh, pole_transforms, pole_mat, "CatenaryPoles")

    var arm_mesh := BoxMesh.new()
    arm_mesh.size = Vector3(2.7, 0.12, 0.16)
    var arm_transforms: Array[Transform3D] = []
    for i in range(14):
        var z := -432.0 + float(i) * CATENARY_STEP
        arm_transforms.append(Transform3D(Basis.IDENTITY, Vector3(5.55, 7.18, z)))
    _add_multimesh(_catenary_root, arm_mesh, arm_transforms, pole_mat, "CatenaryArms")

    var insulator_mesh := CylinderMesh.new()
    insulator_mesh.top_radius = 0.09
    insulator_mesh.bottom_radius = 0.13
    insulator_mesh.height = 0.24
    insulator_mesh.radial_segments = 6
    var insulator_transforms: Array[Transform3D] = []
    for i in range(14):
        var z := -432.0 + float(i) * CATENARY_STEP
        insulator_transforms.append(Transform3D(Basis.IDENTITY, Vector3(4.2, 7.02, z)))
    _add_multimesh(_catenary_root, insulator_mesh, insulator_transforms, _mat(Color(0.78, 0.77, 0.68), 0.08, 0.65), "Insulators")

    _box(_catenary_root, "ContactWire", Vector3(0.045, 0.045, 520.0), Vector3(4.2, 6.86, -180.0), _mat(Color(0.13, 0.15, 0.16), 0.72, 0.42))
    _box(_catenary_root, "MessengerWire", Vector3(0.035, 0.035, 520.0), Vector3(4.2, 7.52, -180.0), _mat(Color(0.17, 0.18, 0.19), 0.72, 0.42))

func _add_multimesh(parent: Node3D, mesh: Mesh, transforms: Array[Transform3D], material: Material, node_name: String) -> void:
    var multi := MultiMesh.new()
    multi.transform_format = MultiMesh.TRANSFORM_3D
    multi.mesh = mesh
    multi.instance_count = transforms.size()
    for i in range(transforms.size()):
        multi.set_instance_transform(i, transforms[i])
    var instance := MultiMeshInstance3D.new()
    instance.name = node_name
    instance.multimesh = multi
    instance.material_override = material
    instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    parent.add_child(instance)

func _box(parent: Node3D, node_name: String, size: Vector3, pos: Vector3, material: Material) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.name = node_name
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    node.position = pos
    node.material_override = material
    parent.add_child(node)
    return node

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic
    material.roughness = roughness
    return material
