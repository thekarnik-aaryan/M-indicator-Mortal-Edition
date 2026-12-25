extends Node3D
## Small silhouette and clothing details for the hanging player. No gameplay state.

func _ready() -> void:
    var skin := _material(Color(0.58, 0.34, 0.22), 0.88)
    var hair := _material(Color(0.055, 0.045, 0.04), 0.95)
    var shirt := _material(Color(0.08, 0.24, 0.52), 0.82)
    var seam := _material(Color(0.035, 0.11, 0.28), 0.85)
    var shoe := _material(Color(0.025, 0.03, 0.04), 0.9)
    var sole := _material(Color(0.48, 0.49, 0.5), 0.75)
    _sphere("Neck", Vector3(0.0, 1.53, 0.0), Vector3(0.105, 0.15, 0.105), skin)
    _sphere("HairCap", Vector3(0.015, 1.82, 0.0), Vector3(0.195, 0.105, 0.195), hair)
    _box("HairBack", Vector3(0.17, 0.22, 0.27), Vector3(0.08, 1.72, 0.0), hair)
    # Face reads from the outside-facing camera (+X).
    var eye := _material(Color(0.035, 0.03, 0.028), 0.92)
    _sphere("EyeNear", Vector3(0.176, 1.765, -0.060), Vector3(0.026, 0.022, 0.022), eye)
    _sphere("EyeFar", Vector3(0.176, 1.765, 0.060), Vector3(0.026, 0.022, 0.022), eye)
    _box("Nose", Vector3(0.055, 0.075, 0.07), Vector3(0.205, 1.715, 0.0), skin)
    # A compact commuter backpack gives the silhouette more personality.
    var bag := _material(Color(0.075, 0.12, 0.18), 0.0)
    _box("Backpack", Vector3(0.25, 0.48, 0.30), Vector3(0.12, 1.08, 0.16), bag)
    _box("BackpackTop", Vector3(0.24, 0.10, 0.28), Vector3(0.12, 1.36, 0.16), seam)
    _box("BackpackPocket", Vector3(0.26, 0.17, 0.06), Vector3(0.255, 0.99, 0.16), bag)
    _box("ShirtHem", Vector3(0.38, 0.075, 0.34), Vector3(0.0, 0.49, 0.0), seam)
    _box("ShirtSideSeam", Vector3(0.025, 0.62, 0.29), Vector3(0.205, 1.02, 0.0), seam)
    _box("Belt", Vector3(0.34, 0.07, 0.29), Vector3(0.0, 0.51, 0.0), shoe)
    for side in [-1.0, 1.0]:
        _box("ShoeSole_%s" % str(side), Vector3(0.19, 0.045, 0.28), Vector3(side * 0.12, 0.025, side * 0.1), sole)
        _box("ShoeUpper_%s" % str(side), Vector3(0.18, 0.095, 0.25), Vector3(side * 0.12, 0.085, side * 0.1), shoe)
        _sphere("Wrist_%s" % str(side), Vector3(-0.59, 1.43, side * 0.035), Vector3(0.075, 0.09, 0.075), skin)
        _box("SleeveCuff_%s" % str(side), Vector3(0.12, 0.09, 0.13), Vector3(-0.43, 1.3, side * 0.035), shirt)

func _material(color: Color, rough: float) -> StandardMaterial3D:
    var m := StandardMaterial3D.new()
    m.albedo_color = color
    m.roughness = rough
    return m

func _box(name: String, size: Vector3, pos: Vector3, mat: Material) -> void:
    var node := MeshInstance3D.new()
    node.name = name
    var mesh := BoxMesh.new()
    mesh.size = size
    node.mesh = mesh
    node.position = pos
    node.material_override = mat
    add_child(node)

func _sphere(name: String, pos: Vector3, scale_value: Vector3, mat: Material) -> void:
    var node := MeshInstance3D.new()
    node.name = name
    var mesh := SphereMesh.new()
    mesh.radial_segments = 12
    mesh.rings = 8
    node.mesh = mesh
    node.position = pos
    node.scale = scale_value
    node.material_override = mat
    add_child(node)
