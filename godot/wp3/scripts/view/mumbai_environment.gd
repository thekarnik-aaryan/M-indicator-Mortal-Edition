extends Node3D
## Procedural Mumbai railway environment for the WP3 visual pass.
## It is deliberately view-only and uses repeated low-poly props for mobile budgets.

const STATIONS := ["CHURCHGATE", "MARINE LINES", "CHARNI ROAD", "GRANT ROAD", "MUMBAI CENTRAL", "MAHALAXMI", "LOWER PAREL", "PRABHADEVI", "DADAR"]
const CITY_PERIOD := 120.0

var _city_root: Node3D
var _platform_root: Node3D
var _station_board: Label3D
var _platform_lamps: Array[OmniLight3D] = []
var _last_station := -1

var _concrete: StandardMaterial3D
var _cream: StandardMaterial3D
var _yellow: StandardMaterial3D
var _dark: StandardMaterial3D
var _blue: StandardMaterial3D
var _green: StandardMaterial3D
var _tree_trunk: StandardMaterial3D
var _person_pants: StandardMaterial3D
var _person_hair: StandardMaterial3D
var _person_backpack: StandardMaterial3D

func _ready() -> void:
    _concrete = _mat(Color(0.50, 0.53, 0.52), 0.02, 0.96)
    _cream = _mat(Color(0.88, 0.83, 0.68), 0.0, 0.92)
    _yellow = _mat(Color(1.0, 0.68, 0.09), 0.05, 0.78)
    _dark = _mat(Color(0.065, 0.09, 0.11), 0.0, 0.92)
    _blue = _mat(Color(0.19, 0.37, 0.49), 0.0, 0.88)
    _green = _mat(Color(0.21, 0.39, 0.25), 0.0, 0.96)
    _tree_trunk = _mat(Color(0.31, 0.22, 0.15), 0.0, 1.0)
    _person_pants = _mat(Color(0.10, 0.14, 0.19), 0.0, 0.94)
    _person_hair = _mat(Color(0.07, 0.055, 0.045), 0.0, 0.98)
    _person_backpack = _mat(Color(0.10, 0.15, 0.20), 0.0, 0.9)
    _build_city()
    _build_platform()
    _build_train_crowd()
    _build_trackside_details()

func sync_run(run: RunState, scroll_distance: float) -> void:
    if _city_root != null:
        _city_root.position.z = fposmod(scroll_distance, CITY_PERIOD)
    if _platform_root != null:
        _platform_root.position.z = run.platform_z
        _platform_root.visible = run.platform_visible
    var station_index := clampi(run.seg, 0, STATIONS.size() - 1)
    if station_index != _last_station:
        _last_station = station_index
        if _station_board != null:
            _station_board.text = "\u0926\u093e\u0926\u0930" if station_index == 8 else _station_in_devanagari(station_index)
            _station_board.text += "\n" + STATIONS[station_index]

func _station_in_devanagari(index: int) -> String:
    var names := ["\u091a\u0930\u094d\u091a\u0917\u0947\u091f", "\u092e\u0930\u0940\u0928 \u0932\u093e\u0907\u0928\u094d\u0938", "\u091a\u0930\u094d\u0928\u0940 \u0930\u094b\u0921", "\u0917\u094d\u0930\u093e\u0902\u091f \u0930\u094b\u0921", "\u092e\u0941\u0902\u092c\u0908 \u0938\u0947\u0902\u091f\u094d\u0930\u0932", "\u092e\u0939\u093e\u0932\u0915\u094d\u0937\u094d\u092e\u0940", "\u0932\u094b\u0935\u0930 \u092a\u0930\u0947\u0932", "\u092a\u094d\u0930\u092d\u093e\u0926\u0947\u0935\u0940", "\u0926\u093e\u0926\u0930"]
    return names[clampi(index, 0, names.size() - 1)]

func _build_train_crowd() -> void:
    var world := get_parent()
    if world == null:
        return
    var train := world.get_node_or_null("Train") as Node3D
    if train == null:
        return
    var crowd := Node3D.new()
    crowd.name = "PassengersAtWindows"
    train.add_child(crowd)
    var shirts := [Color(0.18, 0.32, 0.52), Color(0.62, 0.24, 0.20), Color(0.25, 0.43, 0.31), Color(0.75, 0.59, 0.28), Color(0.40, 0.31, 0.48)]
    var skins := [Color(0.56, 0.34, 0.24), Color(0.68, 0.45, 0.31), Color(0.43, 0.26, 0.19)]
    var shirt_materials: Array[StandardMaterial3D] = []
    var skin_materials: Array[StandardMaterial3D] = []
    for color in shirts:
        shirt_materials.append(_mat(color, 0.0, 0.93))
    for color in skins:
        skin_materials.append(_mat(color, 0.0, 0.95))
    var hair := _mat(Color(0.06, 0.045, 0.035), 0.0, 1.0)
    for i in range(10):
        var z := -54.0 + float(i) * 12.0
        if absf(z) < 8.0:
            continue
        var shirt: Material = shirt_materials[i % shirt_materials.size()]
        var skin: Material = skin_materials[i % skin_materials.size()]
        _box(crowd, "WindowPassengerTorso_%02d" % i, Vector3(0.20, 0.58, 0.34), Vector3(1.54, 2.23, z), shirt)
        _sphere(crowd, "WindowPassengerHead_%02d" % i, Vector3(1.57, 2.73, z), Vector3(0.15, 0.20, 0.15), skin)
        _sphere(crowd, "WindowPassengerHair_%02d" % i, Vector3(1.57, 2.86, z), Vector3(0.16, 0.09, 0.16), hair)
        _box(crowd, "WindowPassengerArmA_%02d" % i, Vector3(0.15, 0.48, 0.10), Vector3(1.57, 2.18, z - 0.20), shirt)
        _box(crowd, "WindowPassengerArmB_%02d" % i, Vector3(0.15, 0.48, 0.10), Vector3(1.57, 2.18, z + 0.20), shirt)

func _build_platform() -> void:
    _platform_root = Node3D.new()
    _platform_root.name = "StationPlatform"
    add_child(_platform_root)
    _platform_root.position = Vector3(0.0, 0.0, -1.0)

    _box(_platform_root, "PlatformBase", Vector3(3.9, 0.54, 74.0), Vector3(7.9, 0.18, 0.0), _concrete)
    _box(_platform_root, "YellowSafetyEdge", Vector3(0.22, 0.035, 74.0), Vector3(5.98, 0.47, 0.0), _yellow)
    _box(_platform_root, "PlatformTactileStrip", Vector3(0.32, 0.045, 74.0), Vector3(6.20, 0.49, 0.0), _mat(Color(0.84, 0.69, 0.40), 0.0, 0.95))
    _box(_platform_root, "PlatformCanopy", Vector3(4.9, 0.24, 54.0), Vector3(8.2, 5.4, -2.0), _blue)
    for i in range(6):
        var z := -25.0 + float(i) * 9.0
        _box(_platform_root, "CanopyPost_%02d" % i, Vector3(0.16, 5.1, 0.16), Vector3(9.5, 2.9, z), _dark)
        _box(_platform_root, "CanopyBrace_%02d" % i, Vector3(4.3, 0.10, 0.12), Vector3(7.5, 4.8, z), _cream)

    _box(_platform_root, "StationSignBorder", Vector3(0.24, 1.54, 3.42), Vector3(7.06, 4.25, -13.0), _dark)
    _box(_platform_root, "StationSignBoard", Vector3(0.20, 1.42, 3.3), Vector3(7.22, 4.25, -13.0), _yellow)
    _station_board = Label3D.new()
    _station_board.name = "StationName"
    _station_board.text = "\u091a\u0930\u094d\u091a\u0917\u0947\u091f\nCHURCHGATE"
    _station_board.font_size = 72
    _station_board.pixel_size = 0.006
    _station_board.modulate = Color(0.10, 0.12, 0.13)
    _station_board.position = Vector3(7.36, 4.1, -13.0)
    _station_board.rotation.y = -PI * 0.5
    _station_board.outline_size = 8
    _station_board.outline_modulate = Color(1.0, 0.78, 0.22)
    _platform_root.add_child(_station_board)

    _box(_platform_root, "PlatformNumberBoard", Vector3(0.18, 0.72, 2.55), Vector3(8.95, 4.65, 3.2), _blue)
    var platform_label := Label3D.new()
    platform_label.name = "PlatformNumberText"
    platform_label.text = "PLATFORM 1\nSLOW  /  FAST"
    platform_label.font_size = 42
    platform_label.pixel_size = 0.005
    platform_label.modulate = Color(0.97, 0.94, 0.82)
    platform_label.position = Vector3(8.82, 4.48, 3.2)
    platform_label.rotation.y = -PI * 0.5
    platform_label.outline_size = 6
    platform_label.outline_modulate = Color(0.04, 0.08, 0.11)
    _platform_root.add_child(platform_label)

    _build_platform_crowd()
    _build_benches()
    for z in [-20.0, 4.0, 27.0]:
        var lamp := OmniLight3D.new()
        lamp.name = "PlatformLamp_%s" % str(z)
        lamp.position = Vector3(8.0, 5.15, z)
        lamp.light_color = Color(1.0, 0.78, 0.48)
        lamp.light_energy = 0.32
        lamp.omni_range = 7.5
        _platform_root.add_child(lamp)
        _platform_lamps.append(lamp)

func _build_platform_crowd() -> void:
    var shirts := [Color(0.15, 0.32, 0.58), Color(0.55, 0.22, 0.20), Color(0.20, 0.42, 0.31), Color(0.78, 0.57, 0.23), Color(0.43, 0.31, 0.50), Color(0.74, 0.72, 0.65)]
    var skins := [Color(0.56, 0.34, 0.24), Color(0.68, 0.45, 0.31), Color(0.43, 0.26, 0.19)]
    var shirt_materials: Array[StandardMaterial3D] = []
    var skin_materials: Array[StandardMaterial3D] = []
    for color in shirts:
        shirt_materials.append(_mat(color, 0.0, 0.9))
    for color in skins:
        skin_materials.append(_mat(color, 0.0, 0.95))
    for i in range(11):
        var z := -25.0 + float(i) * 4.9
        var x := 6.8 + float(i % 3) * 0.78
        _make_person(_platform_root, "Commuter_%02d" % i, Vector3(x, 0.47, z), shirt_materials[i % shirt_materials.size()], skin_materials[i % skin_materials.size()], 0.82 + float(i % 3) * 0.08, i % 2 == 0)

func _build_benches() -> void:
    var bench_mat := _mat(Color(0.22, 0.27, 0.29), 0.52, 0.58)
    for z in [-23.0, 10.0]:
        _box(_platform_root, "BenchSeat_%s" % str(z), Vector3(0.65, 0.10, 2.8), Vector3(8.7, 0.78, z), bench_mat)
        _box(_platform_root, "BenchBack_%s" % str(z), Vector3(0.10, 0.72, 2.8), Vector3(9.02, 1.12, z), bench_mat)

func _build_city() -> void:
    _city_root = Node3D.new()
    _city_root.name = "ScrollingMumbaiBackdrop"
    add_child(_city_root)
    var building_materials := [
        _mat(Color(0.70, 0.60, 0.48), 0.0, 0.98),
        _mat(Color(0.62, 0.66, 0.66), 0.0, 0.98),
        _mat(Color(0.73, 0.69, 0.57), 0.0, 0.98),
        _mat(Color(0.52, 0.59, 0.61), 0.0, 0.98),
    ]
    var window_mat := _mat(Color(0.13, 0.23, 0.28), 0.08, 0.42)
    var balcony_mat := _mat(Color(0.40, 0.43, 0.42), 0.28, 0.78)
    var window_transforms: Array[Transform3D] = []
    var balcony_transforms: Array[Transform3D] = []
    for repeat in range(-1, 3):
        for i in range(6):
            var z := -104.0 + float(i) * 22.0 + float(repeat) * CITY_PERIOD
            var x := 12.0 + float(i % 3) * 4.4
            var width := 3.1 + float(i % 2) * 1.2
            var height := 9.0 + float((i * 7) % 5) * 2.7
            var building := _box(_city_root, "MumbaiBlock_%d_%d" % [repeat, i], Vector3(width, height, 8.0), Vector3(x, height * 0.5 - 0.1, z), building_materials[i % building_materials.size()])
            building.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            for floor in range(1, mini(int(height / 2.4), 5)):
                for pane in range(2):
                    var window_z := z - 2.2 + float(pane) * 4.3
                    window_transforms.append(Transform3D(Basis.IDENTITY, Vector3(x - width * 0.5 - 0.04, float(floor) * 2.35, window_z)))
                balcony_transforms.append(Transform3D(Basis.IDENTITY, Vector3(x - width * 0.5 - 0.10, float(floor) * 2.35 - 0.30, z)))
            if i % 2 == 0:
                _box(_city_root, "WaterTank_%d_%d" % [repeat, i], Vector3(1.3, 0.9, 1.5), Vector3(x, height + 0.4, z), _dark)
        for i in range(5):
            var z := -94.0 + float(i) * 27.0 + float(repeat) * CITY_PERIOD
            _make_tree(_city_root, Vector3(9.8, 0.0, z), float(i % 3) * 0.12)
    var window_mesh := BoxMesh.new()
    window_mesh.size = Vector3(0.06, 0.82, 1.05)
    _add_multimesh(_city_root, window_mesh, window_transforms, window_mat, "CityWindows")
    var balcony_mesh := BoxMesh.new()
    balcony_mesh.size = Vector3(0.18, 0.10, 2.8)
    _add_multimesh(_city_root, balcony_mesh, balcony_transforms, balcony_mat, "CityBalconies")
    _build_footbridge_city()


func _build_trackside_details() -> void:
    var signal_post_mat := _mat(Color(0.22, 0.27, 0.28), 0.55, 0.58)
    var signal_red := _mat(Color(0.75, 0.08, 0.06), 0.08, 0.32)
    var signal_green := _mat(Color(0.08, 0.55, 0.23), 0.08, 0.32)
    var marker_mat := _mat(Color(0.94, 0.90, 0.75), 0.0, 0.88)
    for repeat in range(-1, 3):
        var z := -54.0 + float(repeat) * CITY_PERIOD
        _box(_city_root, "SignalPost_%d" % repeat, Vector3(0.16, 4.4, 0.16), Vector3(5.95, 2.2, z), signal_post_mat)
        _box(_city_root, "SignalHead_%d" % repeat, Vector3(0.42, 0.88, 0.36), Vector3(5.95, 4.25, z), _dark)
        _sphere(_city_root, "SignalRed_%d" % repeat, Vector3(5.95, 4.48, z + 0.19), Vector3(0.13, 0.13, 0.07), signal_red)
        _sphere(_city_root, "SignalGreen_%d" % repeat, Vector3(5.95, 4.08, z + 0.19), Vector3(0.13, 0.13, 0.07), signal_green)
        var marker := Label3D.new()
        marker.name = "TrackMarker_%d" % repeat
        marker.text = "MUMBAI  /  WR"
        marker.font_size = 28
        marker.pixel_size = 0.004
        marker.modulate = Color(0.15, 0.16, 0.14)
        marker.position = Vector3(9.95, 2.4, z - 16.0)
        marker.rotation.y = -PI * 0.5
        _city_root.add_child(marker)
        _box(_city_root, "TrackMarkerBoard_%d" % repeat, Vector3(0.12, 0.75, 2.0), Vector3(10.0, 2.4, z - 16.0), marker_mat)

func _build_footbridge_city() -> void:
    var bridge_mat := _mat(Color(0.66, 0.65, 0.58), 0.0, 0.95)
    var rail_mat := _mat(Color(0.28, 0.33, 0.34), 0.48, 0.65)
    for repeat in range(-1, 3):
        var z := -72.0 + float(repeat) * CITY_PERIOD
        _box(_city_root, "FootbridgeDeck_%d" % repeat, Vector3(15.0, 0.68, 3.5), Vector3(5.5, 8.3, z), bridge_mat)
        _box(_city_root, "FootbridgeRail_%d_A" % repeat, Vector3(15.0, 0.85, 0.12), Vector3(5.5, 8.98, z - 1.55), rail_mat)
        _box(_city_root, "FootbridgeRail_%d_B" % repeat, Vector3(15.0, 0.85, 0.12), Vector3(5.5, 8.98, z + 1.55), rail_mat)
        for x in [-2.5, 12.8]:
            _box(_city_root, "FootbridgeColumn_%d_%s" % [repeat, str(x)], Vector3(0.55, 8.2, 0.65), Vector3(x, 4.1, z), bridge_mat)

func _make_tree(parent: Node3D, pos: Vector3, height_extra: float) -> void:
    var trunk := CylinderMesh.new()
    trunk.top_radius = 0.13
    trunk.bottom_radius = 0.20
    trunk.height = 2.1 + height_extra
    trunk.radial_segments = 7
    _mesh(parent, "TreeTrunk", trunk, pos + Vector3(0.0, 1.05, 0.0), _tree_trunk)
    var crown := SphereMesh.new()
    crown.radial_segments = 8
    crown.rings = 5
    var crown_node := _mesh(parent, "TreeCrown", crown, pos + Vector3(0.0, 2.45 + height_extra, 0.0), _green)
    crown_node.scale = Vector3(1.4, 1.05, 1.2)

func _make_person(parent: Node3D, node_name: String, pos: Vector3, shirt: Material, skin: Material, scale_value: float, with_bag: bool) -> void:
    var person := Node3D.new()
    person.name = node_name
    person.position = pos
    person.scale = Vector3.ONE * scale_value
    parent.add_child(person)
    _box(person, "Torso", Vector3(0.38, 0.74, 0.32), Vector3(0.0, 1.13, 0.0), shirt)
    _box(person, "Hip", Vector3(0.34, 0.22, 0.30), Vector3(0.0, 0.66, 0.0), _person_pants)
    _box(person, "LeftLeg", Vector3(0.13, 0.68, 0.14), Vector3(-0.105, 0.34, 0.02), _person_pants)
    _box(person, "RightLeg", Vector3(0.13, 0.68, 0.14), Vector3(0.105, 0.34, -0.02), _person_pants)
    _sphere(person, "Head", Vector3(0.0, 1.70, 0.0), Vector3(0.22, 0.26, 0.21), skin)
    _sphere(person, "Hair", Vector3(0.0, 1.87, 0.0), Vector3(0.23, 0.12, 0.22), _person_hair)
    _box(person, "LeftArm", Vector3(0.12, 0.61, 0.13), Vector3(-0.25, 1.16, 0.0), shirt)
    _box(person, "RightArm", Vector3(0.12, 0.61, 0.13), Vector3(0.25, 1.16, 0.0), shirt)
    _sphere(person, "LeftHand", Vector3(-0.25, 0.82, 0.0), Vector3(0.075, 0.09, 0.075), skin)
    _sphere(person, "RightHand", Vector3(0.25, 0.82, 0.0), Vector3(0.075, 0.09, 0.075), skin)
    if with_bag:
        _box(person, "Backpack", Vector3(0.38, 0.48, 0.18), Vector3(0.0, 1.16, -0.21), _person_backpack)


func _add_multimesh(parent: Node3D, mesh: Mesh, transforms: Array[Transform3D], material: Material, node_name: String) -> void:
    if transforms.is_empty():
        return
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
    var mesh := BoxMesh.new()
    mesh.size = size
    return _mesh(parent, node_name, mesh, pos, material)

func _mesh(parent: Node3D, node_name: String, mesh: Mesh, pos: Vector3, material: Material) -> MeshInstance3D:
    var node := MeshInstance3D.new()
    node.name = node_name
    node.mesh = mesh
    node.position = pos
    node.material_override = material
    parent.add_child(node)
    return node

func _sphere(parent: Node3D, node_name: String, pos: Vector3, scale_value: Vector3, material: Material) -> MeshInstance3D:
    var sphere := SphereMesh.new()
    sphere.radial_segments = 8
    sphere.rings = 5
    var node := _mesh(parent, node_name, sphere, pos, material)
    node.scale = scale_value
    return node

func _mat(color: Color, metallic: float, roughness: float) -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = color
    material.metallic = metallic
    material.roughness = roughness
    return material
