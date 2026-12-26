extends Node3D
## View-only Western Line environment. Each inter-station segment has its own
## low-poly architectural language; the simulation and collision layer are untouched.

const STATIONS := ["CHURCHGATE", "MARINE LINES", "CHARNI ROAD", "GRANT ROAD", "MUMBAI CENTRAL", "MAHALAXMI", "LOWER PAREL", "PRABHADEVI", "DADAR"]
const CITY_PERIOD := 240.0

# The route is deliberately represented as eight visual districts. These are
# atmosphere references, not exact geospatial recreations of every trackside lot.
const SEGMENT_PROFILES := [
	{"from": "CHURCHGATE", "to": "MARINE LINES", "name": "SOUTH MUMBAI CIVIC CORE", "style": "heritage", "colors": ["#b8ad97", "#d0c4a9", "#8f9a96", "#c5bba8"], "accent": "#9a7650", "canopy": "#657b80", "crowd": 8},
	{"from": "MARINE LINES", "to": "CHARNI ROAD", "name": "THE COASTAL EDGE", "style": "coastal", "colors": ["#d6c6aa", "#aebbb5", "#e1d0b0", "#8b9c9b"], "accent": "#277f91", "canopy": "#6b9aa0", "crowd": 6},
	{"from": "CHARNI ROAD", "to": "GRANT ROAD", "name": "GIRGAON RESIDENTIAL STREETS", "style": "chawl", "colors": ["#b77f59", "#d0ad82", "#9d9a83", "#c9b28c"], "accent": "#a65e3e", "canopy": "#8d6d54", "crowd": 7},
	{"from": "GRANT ROAD", "to": "MUMBAI CENTRAL", "name": "GRANT ROAD MARKET DISTRICT", "style": "market", "colors": ["#b68e62", "#d2b98d", "#a9a28b", "#a96850"], "accent": "#b54f36", "canopy": "#a35a3e", "crowd": 10},
	{"from": "MUMBAI CENTRAL", "to": "MAHALAXMI", "name": "MUMBAI CENTRAL RAIL CORRIDOR", "style": "rail_yard", "colors": ["#9e9e94", "#c0b8a6", "#7e8b8b", "#b4aa96"], "accent": "#536b78", "canopy": "#667780", "crowd": 9},
	{"from": "MAHALAXMI", "to": "LOWER PAREL", "name": "MAHALAXMI GREEN EDGE", "style": "racecourse", "colors": ["#b9b69d", "#8fa18b", "#c5bda6", "#a4a999"], "accent": "#507a4d", "canopy": "#718a70", "crowd": 6},
	{"from": "LOWER PAREL", "to": "PRABHADEVI", "name": "MILL LANDS TO HIGH-RISES", "style": "mills", "colors": ["#a96f57", "#b88a6e", "#8b8982", "#c0a58a"], "accent": "#a64e36", "canopy": "#756c68", "crowd": 8},
	{"from": "PRABHADEVI", "to": "DADAR", "name": "DADAR URBAN JUNCTION", "style": "dense_dadar", "colors": ["#b7a68f", "#9caaa8", "#d0b995", "#8c9691"], "accent": "#a34a39", "canopy": "#657c80", "crowd": 11},
]

const STATION_CROWD_LEVELS := [8, 6, 7, 10, 9, 6, 8, 9, 11]

var _city_root: Node3D
var _segment_root: Node3D
var _active_segment := -1
var _platform_root: Node3D
var _station_board: Label3D
var _platform_canopy_material: StandardMaterial3D
var _station_sign_material: StandardMaterial3D
var _platform_commuters: Array[Node3D] = []
var _platform_lamps: Array[OmniLight3D] = []
var _last_station := -1
var _last_platform_visible := false
var _platform_board_station := 0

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
var _tree_trunk_transforms: Array[Transform3D] = []
var _tree_crown_transforms: Array[Transform3D] = []
var _palm_trunk_transforms: Array[Transform3D] = []
var _palm_frond_transforms: Array[Transform3D] = []


static func profile_for_segment(index: int) -> Dictionary:
	return SEGMENT_PROFILES[clampi(index, 0, SEGMENT_PROFILES.size() - 1)].duplicate(true)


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
	_apply_station_look(0)


func sync_run(run: RunState, scroll_distance: float) -> void:
	if _city_root != null:
		_city_root.position.z = fposmod(scroll_distance, CITY_PERIOD)
	if _platform_root != null:
		_platform_root.position.z = run.platform_z
		_platform_root.visible = run.platform_visible
	var segment_index := clampi(run.seg, 0, SEGMENT_PROFILES.size() - 1)
	if segment_index != _active_segment:
		_set_active_segment(segment_index)

	# At a non-stop Fast Local station, the platform is a moving background feature.
	# Keep its sign fixed to the station being passed until that platform leaves view.
	if run.state == SimTypes.State.DWELL or run.state == SimTypes.State.DEPARTING:
		_platform_board_station = run.seg
	elif run.state == SimTypes.State.ARRIVING:
		_platform_board_station = mini(run.seg + 1, STATIONS.size() - 1)
	elif run.state == SimTypes.State.RUNNING:
		if run.platform_visible and not _last_platform_visible:
			_platform_board_station = mini(run.seg + 1, STATIONS.size() - 1)
		elif not run.platform_visible:
			_platform_board_station = run.seg
	var station_index := clampi(_platform_board_station, 0, STATIONS.size() - 1)
	if station_index != _last_station:
		_last_station = station_index
		if _station_board != null:
			_station_board.text = _station_in_devanagari(station_index) + "\n" + STATIONS[station_index]
		_apply_station_look(station_index)
	_last_platform_visible = run.platform_visible


func _set_active_segment(index: int) -> void:
	var next_segment := clampi(index, 0, SEGMENT_PROFILES.size() - 1)
	if next_segment == _active_segment or _segment_root == null:
		return
	# Keep only the active district in memory. Rebuilds happen at a station stop,
	# not every frame, which avoids carrying eight hidden city sets on mobile.
	for child in _segment_root.get_children():
		child.queue_free()
	_build_segment_theme(_segment_root, next_segment)
	_active_segment = next_segment
	_segment_root.name = "District_%02d_%s" % [next_segment, String(SEGMENT_PROFILES[next_segment]["style"]).to_upper()]


func _apply_station_look(station_index: int) -> void:
	var profile := profile_for_segment(mini(station_index, SEGMENT_PROFILES.size() - 1))
	if _platform_canopy_material != null:
		_platform_canopy_material.albedo_color = Color(String(profile["canopy"]))
	if _station_sign_material != null:
		_station_sign_material.albedo_color = Color(String(profile["accent"]))
	var crowd_count : int = STATION_CROWD_LEVELS[clampi(station_index, 0, STATION_CROWD_LEVELS.size() - 1)]
	for i in range(_platform_commuters.size()):
		_platform_commuters[i].visible = i < crowd_count
	for lamp in _platform_lamps:
		lamp.light_color = Color(String(profile["accent"])).lerp(Color(1.0, 0.78, 0.48), 0.62)


func _station_in_devanagari(index: int) -> String:
	var names := ["चर्चगेट", "मरीन लाइन्स", "चर्नी रोड", "ग्रांट रोड", "मुंबई सेंट्रल", "महालक्ष्मी", "लोअर परेल", "प्रभादेवी", "दादर"]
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
	_platform_canopy_material = _mat(Color(0.19, 0.37, 0.49), 0.0, 0.88)
	_box(_platform_root, "PlatformCanopy", Vector3(4.9, 0.24, 54.0), Vector3(8.2, 5.4, -2.0), _platform_canopy_material)
	for i in range(6):
		var z := -25.0 + float(i) * 9.0
		_box(_platform_root, "CanopyPost_%02d" % i, Vector3(0.16, 5.1, 0.16), Vector3(9.5, 2.9, z), _dark)
		_box(_platform_root, "CanopyBrace_%02d" % i, Vector3(4.3, 0.10, 0.12), Vector3(7.5, 4.8, z), _cream)

	_box(_platform_root, "StationSignBorder", Vector3(0.24, 1.54, 3.42), Vector3(7.06, 4.25, -13.0), _dark)
	_station_sign_material = _mat(Color(0.60, 0.46, 0.31), 0.0, 0.84)
	_box(_platform_root, "StationSignBoard", Vector3(0.20, 1.42, 3.3), Vector3(7.22, 4.25, -13.0), _station_sign_material)
	_station_board = Label3D.new()
	_station_board.name = "StationName"
	_station_board.text = "चर्चगेट\nCHURCHGATE"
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
	platform_label.text = "WESTERN LINE\nCHURCHGATE → DADAR"
	platform_label.font_size = 38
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
		var commuter := _make_person(_platform_root, "Commuter_%02d" % i, Vector3(x, 0.47, z), shirt_materials[i % shirt_materials.size()], skin_materials[i % skin_materials.size()], 0.82 + float(i % 3) * 0.08, i % 2 == 0)
		_platform_commuters.append(commuter)


func _build_benches() -> void:
	var bench_mat := _mat(Color(0.22, 0.27, 0.29), 0.52, 0.58)
	for z in [-23.0, 10.0]:
		_box(_platform_root, "BenchSeat_%s" % str(z), Vector3(0.65, 0.10, 2.8), Vector3(8.7, 0.78, z), bench_mat)
		_box(_platform_root, "BenchBack_%s" % str(z), Vector3(0.10, 0.72, 2.8), Vector3(9.02, 1.12, z), bench_mat)


func _build_city() -> void:
	_city_root = Node3D.new()
	_city_root.name = "ScrollingWesternLineDistricts"
	add_child(_city_root)
	_segment_root = Node3D.new()
	_segment_root.name = "District_00_HERITAGE"
	_city_root.add_child(_segment_root)
	_build_segment_theme(_segment_root, 0)
	_active_segment = 0


func _build_segment_theme(parent: Node3D, segment_index: int) -> void:
	_tree_trunk_transforms.clear()
	_tree_crown_transforms.clear()
	_palm_trunk_transforms.clear()
	_palm_frond_transforms.clear()
	var profile := profile_for_segment(segment_index)
	var style := String(profile["style"])
	var building_materials: Array[StandardMaterial3D] = []
	for hex_color in profile["colors"]:
		building_materials.append(_mat(Color(String(hex_color)), 0.0, 0.96))

	var window_mat := _mat(Color("#243a42"), 0.18, 0.38)
	var lit_window_mat := _mat(Color("#e3bd79"), 0.04, 0.5)
	lit_window_mat.emission_enabled = true
	lit_window_mat.emission = Color("#e3a85b")
	lit_window_mat.emission_energy_multiplier = 0.28
	var frame_mat := _mat(Color("#d0c6b2"), 0.18, 0.7)
	var dark_frame_mat := _mat(Color("#394347"), 0.45, 0.6)
	var balcony_mat := _mat(Color("#59696a"), 0.52, 0.58)
	var awning_mat := _mat(Color(String(profile["accent"])), 0.0, 0.88)
	var rooftop_mat := _mat(Color("#4a5555"), 0.34, 0.76)
	var sill_mat := _mat(Color("#d5c9b3"), 0.0, 0.9)
	var shop_colors: Array[StandardMaterial3D] = [
		_mat(Color("#a84f37"), 0.0, 0.9),
		_mat(Color("#d19a42"), 0.0, 0.9),
		_mat(Color("#477b78"), 0.0, 0.9),
		_mat(Color("#6d6b91"), 0.0, 0.9)
	]

	var dark_windows: Array[Transform3D] = []
	var warm_windows: Array[Transform3D] = []
	var window_vertical_frames: Array[Transform3D] = []
	var window_horizontal_frames: Array[Transform3D] = []
	var window_sills: Array[Transform3D] = []
	var floor_bands: Array[Transform3D] = []
	var balcony_decks: Array[Transform3D] = []
	var balcony_front_rails: Array[Transform3D] = []
	var balcony_vertical_rails: Array[Transform3D] = []
	var ac_units: Array[Transform3D] = []
	var shopfronts: Array[Transform3D] = []

	# Eight separated building groups run through a 240 m visual cycle. Setbacks,
	# height changes and gaps stop the old continuous-wall silhouette.
	for repeat in range(-1, 3):
		for i in range(6):
			var z := -200.0 + float(i) * 40.0 + float(repeat) * CITY_PERIOD
			var width := 3.6 + float((i + segment_index) % 3) * 0.85
			var height := _building_height(style, i, segment_index)
			var depth := 7.0 + float((i * 2 + segment_index) % 3) * 1.7
			var x := _building_x(style, i, segment_index)
			var material := building_materials[posmod(i + repeat + 16, building_materials.size())]
			var building := _box(parent, "Block_%02d_%02d_%02d" % [segment_index, repeat, i], Vector3(width, height, depth), Vector3(x, height * 0.5, z), material)
			building.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON

			var face_x := x - width * 0.5 - 0.045
			# A contrasting plinth separates the structure from the ground plane.
			_box(parent, "BuildingPlinth_%02d_%02d" % [repeat, i], Vector3(width + 0.24, 0.28, depth + 0.20), Vector3(x, 0.14, z), rooftop_mat)
			_box(parent, "RoofParapet_%02d_%02d" % [repeat, i], Vector3(width + 0.12, 0.28, depth + 0.12), Vector3(x, height + 0.10, z), frame_mat)

			# Floor ledges, window glass, frames and projecting sills are grouped
			# into MultiMeshes below to keep the mobile draw-call count controlled.
			var floors := clampi(int((height - 1.2) / 2.15), 2, 8)
			var window_columns := 2 if depth < 9.0 else 3
			for floor_index in range(floors):
				var window_y := 1.55 + float(floor_index) * 2.10
				if window_y > height - 0.75:
					continue
				floor_bands.append(Transform3D(Basis.IDENTITY, Vector3(face_x - 0.025, window_y + 0.68, z)))
				for column in range(window_columns):
					var fraction := float(column + 1) / float(window_columns + 1)
					var window_z := z - depth * 0.5 + depth * fraction
					var pane_transform := Transform3D(Basis.IDENTITY, Vector3(face_x - 0.055, window_y, window_z))
					if posmod(i + floor_index * 3 + column + repeat, 6) == 0:
						warm_windows.append(pane_transform)
					else:
						dark_windows.append(pane_transform)
					window_vertical_frames.append(Transform3D(Basis.IDENTITY, Vector3(face_x - 0.095, window_y, window_z - 0.57)))
					window_vertical_frames.append(Transform3D(Basis.IDENTITY, Vector3(face_x - 0.095, window_y, window_z + 0.57)))
					window_horizontal_frames.append(Transform3D(Basis.IDENTITY, Vector3(face_x - 0.095, window_y - 0.52, window_z)))
					window_horizontal_frames.append(Transform3D(Basis.IDENTITY, Vector3(face_x - 0.095, window_y + 0.52, window_z)))
					window_sills.append(Transform3D(Basis.IDENTITY, Vector3(face_x - 0.15, window_y - 0.62, window_z)))

					if style in ["chawl", "market", "dense_dadar"] and floor_index > 0 and (column == 0 or window_columns == 2):
						balcony_decks.append(Transform3D(Basis.IDENTITY, Vector3(face_x - 0.28, window_y - 0.66, window_z)))
						balcony_front_rails.append(Transform3D(Basis.IDENTITY, Vector3(face_x - 0.64, window_y - 0.27, window_z)))
						for rail_index in range(5):
							var rail_z := window_z - 0.72 + float(rail_index) * 0.36
							balcony_vertical_rails.append(Transform3D(Basis.IDENTITY, Vector3(face_x - 0.64, window_y - 0.48, rail_z)))
					elif style in ["heritage", "rail_yard", "mills"] and posmod(floor_index + column + i, 4) == 0:
						ac_units.append(Transform3D(Basis.IDENTITY, Vector3(face_x - 0.23, window_y - 0.48, window_z)))

			# District-specific ground-floor shop fronts.
			if style in ["market", "chawl", "dense_dadar"]:
				shopfronts.append(Transform3D(Basis.IDENTITY, Vector3(face_x - 0.07, 1.35, z)))
				if i % 2 == 0:
					_box(parent, "ShopAwning_%02d_%02d" % [repeat, i], Vector3(0.95, 0.14, depth * 0.78), Vector3(face_x - 0.36, 2.75, z), awning_mat)
					_add_shop_sign(parent, face_x - 0.22, 3.42, z, i + segment_index)

			# Architectural silhouette changes by district, not only by colour.
			if style == "heritage":
				_box(parent, "HeritageCornice_%02d_%02d" % [repeat, i], Vector3(width + 0.55, 0.34, depth + 0.35), Vector3(x, height - 0.10, z), sill_mat)
				for pilaster_z in [-depth * 0.42, depth * 0.42]:
					_box(parent, "HeritagePilaster_%02d_%02d_%s" % [repeat, i, str(pilaster_z)], Vector3(0.20, height - 0.9, 0.22), Vector3(face_x - 0.12, height * 0.5, z + pilaster_z), frame_mat)
			elif style == "mills":
				_box(parent, "MillSawtoothRoof_%02d_%02d" % [repeat, i], Vector3(width + 0.35, 0.55, depth + 0.3), Vector3(x, height + 0.34, z), rooftop_mat)
			elif style == "rail_yard":
				_box(parent, "RailShedRoof_%02d_%02d" % [repeat, i], Vector3(width + 0.55, 0.42, depth + 0.4), Vector3(x, height + 0.22, z), rooftop_mat)
			elif style == "coastal":
				_box(parent, "CoastalBalconyBand_%02d_%02d" % [repeat, i], Vector3(0.40, 0.12, depth + 0.35), Vector3(face_x - 0.28, 3.3, z), balcony_mat)

			if posmod(i + segment_index, 3) == 0 or (style in ["chawl", "mills", "dense_dadar"] and i % 2 == 0):
				_make_rooftop_details(parent, x, height, z, i + segment_index, rooftop_mat)

		# Landmark groups are distributed along the entire cycle, and all ground
		# patches sit just above the large base ground plane so they remain visible.
		_build_district_landmarks(parent, style, repeat, segment_index, awning_mat)
		_add_district_board(parent, String(profile["name"]), repeat, awning_mat)

	var tree_trunk_mesh := CylinderMesh.new()
	tree_trunk_mesh.top_radius = 0.13
	tree_trunk_mesh.bottom_radius = 0.21
	tree_trunk_mesh.height = 2.4
	tree_trunk_mesh.radial_segments = 7
	_add_multimesh(parent, tree_trunk_mesh, _tree_trunk_transforms, _tree_trunk, "DistrictTreeTrunks")
	var tree_crown_mesh := SphereMesh.new()
	tree_crown_mesh.radius = 0.72
	tree_crown_mesh.height = 1.44
	tree_crown_mesh.radial_segments = 7
	tree_crown_mesh.rings = 4
	_add_multimesh(parent, tree_crown_mesh, _tree_crown_transforms, _green, "DistrictTreeCanopies")
	var palm_trunk_mesh := CylinderMesh.new()
	palm_trunk_mesh.top_radius = 0.10
	palm_trunk_mesh.bottom_radius = 0.20
	palm_trunk_mesh.height = 5.1
	palm_trunk_mesh.radial_segments = 7
	_add_multimesh(parent, palm_trunk_mesh, _palm_trunk_transforms, _tree_trunk, "DistrictPalmTrunks")
	var palm_frond_mesh := BoxMesh.new()
	palm_frond_mesh.size = Vector3(0.18, 0.10, 3.6)
	var palm_leaf_mat := _mat(Color("#3c7047"), 0.0, 0.98)
	_add_multimesh(parent, palm_frond_mesh, _palm_frond_transforms, palm_leaf_mat, "DistrictPalmFronds")

	var glass_mesh := BoxMesh.new()
	glass_mesh.size = Vector3(0.07, 0.94, 1.02)
	_add_multimesh(parent, glass_mesh, dark_windows, window_mat, "FacadeWindowGlass")
	_add_multimesh(parent, glass_mesh, warm_windows, lit_window_mat, "FacadeWindowLights")
	var vertical_frame_mesh := BoxMesh.new()
	vertical_frame_mesh.size = Vector3(0.09, 1.12, 0.08)
	_add_multimesh(parent, vertical_frame_mesh, window_vertical_frames, dark_frame_mat, "WindowVerticalFrames")
	var horizontal_frame_mesh := BoxMesh.new()
	horizontal_frame_mesh.size = Vector3(0.09, 0.08, 1.18)
	_add_multimesh(parent, horizontal_frame_mesh, window_horizontal_frames, dark_frame_mat, "WindowHorizontalFrames")
	var sill_mesh := BoxMesh.new()
	sill_mesh.size = Vector3(0.22, 0.11, 1.28)
	_add_multimesh(parent, sill_mesh, window_sills, sill_mat, "WindowSills")
	var band_mesh := BoxMesh.new()
	band_mesh.size = Vector3(0.12, 0.07, 10.0)
	_add_multimesh(parent, band_mesh, floor_bands, frame_mat, "FacadeFloorBands")
	var balcony_deck_mesh := BoxMesh.new()
	balcony_deck_mesh.size = Vector3(0.78, 0.12, 1.9)
	_add_multimesh(parent, balcony_deck_mesh, balcony_decks, balcony_mat, "BalconyDecks")
	var balcony_rail_mesh := BoxMesh.new()
	balcony_rail_mesh.size = Vector3(0.07, 0.62, 1.9)
	_add_multimesh(parent, balcony_rail_mesh, balcony_front_rails, dark_frame_mat, "BalconyFrontRails")
	var balcony_vertical_mesh := BoxMesh.new()
	balcony_vertical_mesh.size = Vector3(0.07, 0.62, 0.06)
	_add_multimesh(parent, balcony_vertical_mesh, balcony_vertical_rails, dark_frame_mat, "BalconyVerticalRails")
	var ac_mesh := BoxMesh.new()
	ac_mesh.size = Vector3(0.48, 0.34, 0.52)
	_add_multimesh(parent, ac_mesh, ac_units, rooftop_mat, "FacadeAirConditioners")
	var shopfront_mesh := BoxMesh.new()
	shopfront_mesh.size = Vector3(0.08, 1.55, 4.0)
	_add_multimesh(parent, shopfront_mesh, shopfronts, shop_colors[0], "ShopfrontPanels")

func _building_height(style: String, building_index: int, segment_index: int) -> float:
	var heritage := [14.0, 19.0, 12.0, 22.0, 16.0, 13.0, 20.0, 15.0]
	var coastal := [8.0, 12.0, 15.0, 10.0, 14.0, 9.0, 13.0, 11.0]
	var chawl := [9.0, 13.0, 11.0, 15.0, 10.0, 14.0, 12.0, 16.0]
	var market := [7.0, 10.0, 12.0, 8.0, 14.0, 9.0, 11.0, 13.0]
	var rail_yard := [8.0, 12.0, 16.0, 10.0, 14.0, 9.0, 13.0, 11.0]
	var racecourse := [7.0, 10.0, 13.0, 8.0, 12.0, 9.0, 11.0, 14.0]
	var mills := [11.0, 16.0, 13.0, 19.0, 14.0, 17.0, 12.0, 20.0]
	var dense_dadar := [14.0, 20.0, 16.0, 24.0, 18.0, 22.0, 15.0, 26.0]
	var index := posmod(building_index + segment_index, 8)
	match style:
		"heritage": return heritage[index]
		"coastal": return coastal[index]
		"chawl": return chawl[index]
		"market": return market[index]
		"rail_yard": return rail_yard[index]
		"racecourse": return racecourse[index]
		"mills": return mills[index]
		"dense_dadar": return dense_dadar[index]
		"modern": return [25.0, 34.0, 22.0, 39.0, 29.0, 32.0, 26.0, 36.0][index]
	return 12.0 + float(index % 4) * 2.0


func _building_x(style: String, building_index: int, segment_index: int) -> float:
	var offset := float((building_index + segment_index) % 3) * 3.8
	match style:
		"heritage": return 15.5 + offset
		"coastal": return 22.0 + offset
		"chawl": return 15.0 + offset
		"market": return 14.5 + offset
		"rail_yard": return 18.5 + offset
		"racecourse": return 27.0 + offset
		"mills": return 17.0 + offset
		"modern": return 23.0 + offset
		"dense_dadar": return 16.0 + offset
	return 17.0 + offset


func _make_rooftop_details(parent: Node3D, x: float, height: float, z: float, seed_value: int, material: Material) -> void:
	var tank_mesh := CylinderMesh.new()
	tank_mesh.top_radius = 0.52
	tank_mesh.bottom_radius = 0.58
	tank_mesh.height = 0.92
	tank_mesh.radial_segments = 8
	var tank_x := x + (0.45 if seed_value % 2 == 0 else -0.45)
	_mesh(parent, "RooftopWaterTank_%d" % seed_value, tank_mesh, Vector3(tank_x, height + 0.72, z + 1.3), _blue)
	var tank_cap := CylinderMesh.new()
	tank_cap.top_radius = 0.52
	tank_cap.bottom_radius = 0.52
	tank_cap.height = 0.10
	tank_cap.radial_segments = 8
	_mesh(parent, "RooftopTankLid_%d" % seed_value, tank_cap, Vector3(tank_x, height + 1.22, z + 1.3), material)
	var antenna_mesh := CylinderMesh.new()
	antenna_mesh.top_radius = 0.025
	antenna_mesh.bottom_radius = 0.04
	antenna_mesh.height = 2.0
	antenna_mesh.radial_segments = 6
	_mesh(parent, "RooftopAntenna_%d" % seed_value, antenna_mesh, Vector3(x - 0.9, height + 1.0, z - 1.7), _dark)

func _build_district_landmarks(parent: Node3D, style: String, repeat: int, segment_index: int, accent: Material) -> void:
	var z := -120.0 + float(repeat) * CITY_PERIOD
	match style:
		"heritage":
			var maidan_mat := _mat(Color("#577d50"), 0.0, 1.0)
			_box(parent, "OvalMaidanEdge_%d" % repeat, Vector3(13.0, 0.18, 116.0), Vector3(31.0, 0.08, z), maidan_mat)
			_box(parent, "MaidanFootpath_%d" % repeat, Vector3(1.35, 0.12, 116.0), Vector3(23.6, 0.18, z), _cream)
			_box(parent, "HeritageClockTowerBase_%d" % repeat, Vector3(2.7, 15.0, 3.3), Vector3(22.0, 7.5, z - 23.0), _cream)
			_box(parent, "HeritageClockTowerCap_%d" % repeat, Vector3(3.1, 1.4, 3.7), Vector3(22.0, 15.2, z - 23.0), accent)
			_box(parent, "HeritageClockTowerRoof_%d" % repeat, Vector3(2.2, 1.3, 2.8), Vector3(22.0, 16.5, z - 23.0), _dark)
			for tree_index in range(5):
				_make_tree(parent, Vector3(25.0 + float(tree_index % 2) * 2.0, 0.0, z - 48.0 + float(tree_index) * 15.0), 0.35)
		"coastal":
			var water := _mat(Color("#347f91"), 0.10, 0.34)
			var water_highlight := _mat(Color("#76b2b5"), 0.04, 0.45)
			var promenade := _mat(Color("#c6b99c"), 0.0, 0.94)
			_box(parent, "ArabianSeaSurface_%d" % repeat, Vector3(38.0, 0.18, 240.0), Vector3(39.0, 0.08, z), water)
			for wave_index in range(7):
				var wave_z := z - 108.0 + float(wave_index) * 31.0
				_box(parent, "SeaGlint_%d_%d" % [repeat, wave_index], Vector3(17.0, 0.035, 0.18), Vector3(39.0, 0.19, wave_z), water_highlight)
			_box(parent, "MarinePromenade_%d" % repeat, Vector3(8.0, 0.20, 240.0), Vector3(20.5, 0.12, z), promenade)
			_box(parent, "MarineSeawall_%d" % repeat, Vector3(0.38, 1.25, 240.0), Vector3(16.0, 0.60, z), _concrete)
			_box(parent, "PromenadeRail_%d" % repeat, Vector3(0.10, 0.9, 240.0), Vector3(18.0, 0.62, z), _dark)
			for palm_index in range(5):
				_make_palm(parent, Vector3(21.0, 0.0, z - 104.0 + float(palm_index) * 26.0))
		"chawl":
			_make_chawl_clothesline(parent, z - 28.0, accent)
			for tree_index in range(3):
				_make_tree(parent, Vector3(13.0, 0.0, z - 75.0 + float(tree_index) * 47.0), 0.0)
		"market":
			var canopy_mat := _mat(Color(String(profile_for_segment(segment_index)["accent"])), 0.0, 0.86)
			_box(parent, "MarketStreetCanopy_%d" % repeat, Vector3(3.6, 0.22, 152.0), Vector3(17.0, 5.0, z), canopy_mat)
			for awning_index in range(4):
				var awning_z := z - 105.0 + float(awning_index) * 30.0
				_box(parent, "MarketShopAwning_%d_%d" % [repeat, awning_index], Vector3(1.0, 0.15, 5.2), Vector3(14.0, 3.45, awning_z), canopy_mat)
				_add_shop_sign(parent, 13.6, 4.0, awning_z, awning_index + segment_index)
			var cable_mat := _mat(Color("#30383b"), 0.55, 0.55)
			for cable_index in range(3):
				_box(parent, "MarketCable_%d_%d" % [repeat, cable_index], Vector3(0.035, 0.035, 240.0), Vector3(13.2 + float(cable_index) * 0.7, 7.0 + float(cable_index % 2) * 0.25, z), cable_mat)
		"rail_yard":
			var shed_mat := _mat(Color("#9b9b8c"), 0.0, 0.96)
			_box(parent, "MumbaiCentralRailShed_%d" % repeat, Vector3(11.0, 7.0, 62.0), Vector3(28.0, 3.5, z - 23.0), shed_mat)
			_box(parent, "RailShedRoof_%d" % repeat, Vector3(12.0, 0.75, 64.0), Vector3(28.0, 7.25, z - 23.0), _dark)
			for support in range(3):
				var support_z := z - 100.0 + float(support) * 72.0
				_box(parent, "RailYardPortalLeft_%d_%d" % [repeat, support], Vector3(0.22, 9.0, 0.22), Vector3(19.0, 4.5, support_z), _dark)
				_box(parent, "RailYardPortalRight_%d_%d" % [repeat, support], Vector3(0.22, 9.0, 0.22), Vector3(35.0, 4.5, support_z), _dark)
				_box(parent, "RailYardPortalBeam_%d_%d" % [repeat, support], Vector3(16.2, 0.18, 0.20), Vector3(27.0, 8.7, support_z), _dark)
		"racecourse":
			var turf := _mat(Color("#5b8b55"), 0.0, 1.0)
			var turf_band := _mat(Color("#76a36a"), 0.0, 1.0)
			var track := _mat(Color("#ad8063"), 0.0, 0.98)
			_box(parent, "MahalaxmiRacecourseInfield_%d" % repeat, Vector3(36.0, 0.18, 240.0), Vector3(37.0, 0.09, z), turf)
			_box(parent, "RacecourseRunningTrack_%d" % repeat, Vector3(4.5, 0.10, 240.0), Vector3(19.0, 0.22, z), track)
			_box(parent, "RacecourseInnerGrass_%d" % repeat, Vector3(1.8, 0.08, 240.0), Vector3(15.8, 0.24, z), turf_band)
			_box(parent, "RacecourseFence_%d" % repeat, Vector3(0.12, 1.1, 240.0), Vector3(13.9, 0.62, z), _dark)
			for tree_index in range(5):
				_make_tree(parent, Vector3(16.0 + float(tree_index % 2) * 2.3, 0.0, z - 106.0 + float(tree_index) * 30.0), 0.2)
		"mills":
			var brick := _mat(Color("#98583e"), 0.0, 0.98)
			var soot := _mat(Color("#51504a"), 0.05, 0.96)
			for chimney_index in range(3):
				var chimney_x := 21.0 + float(chimney_index) * 5.5
				_make_chimney(parent, chimney_x, z - 53.0 + float(chimney_index) * 50.0, 13.0 + float(chimney_index % 2) * 4.0, brick)
			_box(parent, "LowerParelMillWarehouse_%d" % repeat, Vector3(12.0, 7.5, 70.0), Vector3(22.0, 3.75, z + 18.0), brick)
			_box(parent, "MillWarehouseRoof_%d" % repeat, Vector3(12.8, 0.48, 71.0), Vector3(22.0, 7.7, z + 18.0), soot)
			for window_index in range(6):
				_box(parent, "MillClerestory_%d_%d" % [repeat, window_index], Vector3(0.09, 1.0, 5.0), Vector3(15.88, 5.2, z - 8.0 + float(window_index) * 10.0), _blue)
			_box(parent, "MillDistrictTower_%d" % repeat, Vector3(6.0, 31.0, 8.0), Vector3(34.0, 15.5, z - 70.0), _blue)
			_build_construction_crane(parent, z, accent, repeat)
		"dense_dadar":
			_build_footbridge_segment(parent, z, repeat)
			for shop_index in range(4):
				var shop_z := z - 105.0 + float(shop_index) * 60.0
				_box(parent, "DadarStreetShop_%d_%d" % [repeat, shop_index], Vector3(0.34, 1.25, 4.8), Vector3(13.5, 1.9, shop_z), accent)
				_add_shop_sign(parent, 13.25, 3.1, shop_z, shop_index + 1)
			for tree_index in range(3):
				_make_tree(parent, Vector3(15.0, 0.0, z - 85.0 + float(tree_index) * 72.0), 0.1)


func _make_rooftop_sign(parent: Node3D, x: float, height: float, z: float, text_value: String, material: Material) -> void:
	var board := _box(parent, "RooftopSign_%s" % str(z), Vector3(0.15, 0.9, 4.2), Vector3(x, height + 0.6, z), material)
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var label := Label3D.new()
	label.text = text_value
	label.font_size = 24
	label.pixel_size = 0.006
	label.modulate = Color("#fff1d6")
	label.position = Vector3(x - 0.10, height + 0.52, z)
	label.rotation.y = -PI * 0.5
	label.outline_size = 4
	label.outline_modulate = Color("#222b2d")
	parent.add_child(label)

func _add_district_board(parent: Node3D, title: String, repeat: int, accent: Material) -> void:
	var z := -225.0 + float(repeat) * CITY_PERIOD
	_box(parent, "DistrictBoardPostA_%d" % repeat, Vector3(0.16, 3.1, 0.16), Vector3(12.4, 2.0, z - 1.9), _dark)
	_box(parent, "DistrictBoardPostB_%d" % repeat, Vector3(0.16, 3.1, 0.16), Vector3(12.4, 2.0, z + 1.9), _dark)
	_box(parent, "DistrictBoard_%d" % repeat, Vector3(0.18, 1.0, 4.6), Vector3(12.4, 4.1, z), _dark)
	_box(parent, "DistrictBoardFace_%d" % repeat, Vector3(0.08, 0.83, 4.42), Vector3(12.52, 4.1, z), accent)
	var label := Label3D.new()
	label.name = "DistrictLabel_%d" % repeat
	label.text = title
	label.font_size = 22
	label.pixel_size = 0.006
	label.modulate = Color(0.97, 0.95, 0.87)
	label.position = Vector3(12.60, 4.0, z)
	label.rotation.y = -PI * 0.5
	label.outline_size = 5
	label.outline_modulate = Color(0.05, 0.07, 0.08)
	parent.add_child(label)

func _add_shop_sign(parent: Node3D, x: float, y: float, z: float, variant: int) -> void:
	var sign_material := _mat([Color("#a94d38"), Color("#bd8733"), Color("#3f7772"), Color("#5c5b86")][posmod(variant, 4)], 0.0, 0.88)
	_box(parent, "StreetShopSignPanel_%d_%d" % [variant, int(z)], Vector3(0.16, 0.62, 2.7), Vector3(x, y, z), sign_material)
	var sign := Label3D.new()
	sign.name = "StreetShopSign_%d_%d" % [variant, int(z)]
	sign.text = ["चहा  /  TEA", "GENERAL", "FLOWERS", "SNACKS"][posmod(variant, 4)]
	sign.font_size = 22
	sign.pixel_size = 0.006
	sign.modulate = Color(0.98, 0.94, 0.82)
	sign.position = Vector3(x - 0.10, y - 0.10, z)
	sign.rotation.y = -PI * 0.5
	sign.outline_size = 4
	sign.outline_modulate = Color(0.12, 0.08, 0.06)
	parent.add_child(sign)

func _make_chawl_clothesline(parent: Node3D, z: float, accent: Material) -> void:
	var line_mat := _mat(Color(0.12, 0.14, 0.15), 0.35, 0.72)
	_box(parent, "ChawlClothesline_%d" % int(z), Vector3(0.05, 0.04, 11.0), Vector3(13.2, 5.0, z), line_mat)
	var cloth_colors := [_mat(Color("#d6ad73"), 0.0, 0.98), _mat(Color("#7c9a9a"), 0.0, 0.98), _mat(Color("#a64d42"), 0.0, 0.98)]
	for i in range(4):
		_box(parent, "Laundry_%d_%d" % [int(z), i], Vector3(0.08, 0.62, 0.46), Vector3(13.18, 4.68, z - 4.0 + float(i) * 1.9), cloth_colors[i % cloth_colors.size()])


func _make_palm(_parent: Node3D, pos: Vector3) -> void:
	_palm_trunk_transforms.append(Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 2.55, 0.0)))
	for frond in range(6):
		var angle := deg_to_rad(float(frond) * 60.0)
		var basis := Basis(Vector3.UP, angle)
		var leaf_position := pos + Vector3(cos(angle) * 0.8, 4.8, sin(angle) * 0.8)
		_palm_frond_transforms.append(Transform3D(basis, leaf_position))

func _make_chimney(parent: Node3D, x: float, z: float, height: float, material: Material) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.48
	mesh.bottom_radius = 0.78
	mesh.height = height
	mesh.radial_segments = 9
	_mesh(parent, "MillChimney", mesh, Vector3(x, height * 0.5 - 0.1, z), material)
	var rim := CylinderMesh.new()
	rim.top_radius = 0.58
	rim.bottom_radius = 0.58
	rim.height = 0.28
	rim.radial_segments = 9
	_mesh(parent, "MillChimneyRim", rim, Vector3(x, height - 0.05, z), _dark)


func _build_construction_crane(parent: Node3D, z: float, accent: Material, repeat: int) -> void:
	var steel := _mat(Color(0.34, 0.40, 0.42), 0.64, 0.55)
	_box(parent, "CraneMast_%d" % repeat, Vector3(0.28, 18.0, 0.28), Vector3(19.0, 9.0, z - 20.0), steel)
	_box(parent, "CraneJib_%d" % repeat, Vector3(11.0, 0.24, 0.24), Vector3(23.0, 18.0, z - 20.0), accent)
	_box(parent, "CraneCounterJib_%d" % repeat, Vector3(3.5, 0.24, 0.24), Vector3(12.0, 18.0, z - 20.0), steel)
	_box(parent, "CraneDrop_%d" % repeat, Vector3(0.08, 4.0, 0.08), Vector3(27.0, 16.0, z - 20.0), steel)


func _build_footbridge_segment(parent: Node3D, z: float, repeat: int) -> void:
	var bridge_mat := _mat(Color(0.67, 0.65, 0.58), 0.0, 0.95)
	var rail_mat := _mat(Color(0.26, 0.32, 0.34), 0.48, 0.65)
	_box(parent, "DadarFootbridgeDeck_%d" % repeat, Vector3(15.0, 0.62, 3.4), Vector3(5.5, 8.0, z), bridge_mat)
	_box(parent, "DadarFootbridgeRailA_%d" % repeat, Vector3(15.0, 0.78, 0.12), Vector3(5.5, 8.68, z - 1.55), rail_mat)
	_box(parent, "DadarFootbridgeRailB_%d" % repeat, Vector3(15.0, 0.78, 0.12), Vector3(5.5, 8.68, z + 1.55), rail_mat)
	for x in [-2.0, 12.8]:
		_box(parent, "DadarFootbridgeColumn_%d_%s" % [repeat, str(x)], Vector3(0.52, 8.0, 0.62), Vector3(x, 4.0, z), bridge_mat)
	_box(parent, "FootbridgeStairBlock_%d" % repeat, Vector3(2.2, 4.0, 5.8), Vector3(12.8, 2.0, z + 4.2), bridge_mat)


func _build_trackside_details() -> void:
	var signal_post_mat := _mat(Color("#303b3e"), 0.58, 0.54)
	var signal_red := _mat(Color("#b02c27"), 0.06, 0.28)
	var signal_green := _mat(Color("#3c9b58"), 0.06, 0.28)
	var marker_mat := _mat(Color("#eee5cd"), 0.0, 0.9)
	for repeat in range(-1, 3):
		for signal_index in range(4):
			var z := -210.0 + float(signal_index) * 60.0 + float(repeat) * CITY_PERIOD
			_box(_city_root, "SignalPost_%d_%d" % [repeat, signal_index], Vector3(0.16, 4.4, 0.16), Vector3(5.95, 2.2, z), signal_post_mat)
			_box(_city_root, "SignalHead_%d_%d" % [repeat, signal_index], Vector3(0.50, 0.96, 0.42), Vector3(5.95, 4.35, z), _dark)
			_sphere(_city_root, "SignalRed_%d_%d" % [repeat, signal_index], Vector3(5.95, 4.60, z + 0.22), Vector3(0.15, 0.15, 0.08), signal_red)
			_sphere(_city_root, "SignalGreen_%d_%d" % [repeat, signal_index], Vector3(5.95, 4.12, z + 0.22), Vector3(0.15, 0.15, 0.08), signal_green)
			var marker := Label3D.new()
			marker.name = "TrackMarker_%d_%d" % [repeat, signal_index]
			marker.text = "WESTERN RAILWAY  /  WR"
			marker.font_size = 26
			marker.pixel_size = 0.004
			marker.modulate = Color(0.15, 0.16, 0.14)
			marker.position = Vector3(10.5, 2.45, z - 13.0)
			marker.rotation.y = -PI * 0.5
			_city_root.add_child(marker)
			_box(_city_root, "TrackMarkerBoard_%d_%d" % [repeat, signal_index], Vector3(0.12, 0.78, 2.2), Vector3(10.55, 2.45, z - 13.0), marker_mat)

func _make_tree(_parent: Node3D, pos: Vector3, height_extra: float) -> void:
	var trunk_scale := 1.0 + height_extra / 2.4
	var trunk_basis := Basis.IDENTITY.scaled(Vector3(1.0, trunk_scale, 1.0))
	_tree_trunk_transforms.append(Transform3D(trunk_basis, pos + Vector3(0.0, 1.2 + height_extra * 0.5, 0.0)))
	for cluster in range(4):
		var x_offset := float((cluster % 3) - 1) * 0.48
		var z_offset := float((int(cluster / 2)) - 1) * 0.42
		var crown_scale := Vector3(1.0, 0.86, 0.96)
		var crown_basis := Basis.IDENTITY.scaled(crown_scale)
		var crown_position := pos + Vector3(x_offset, 2.55 + float(cluster % 2) * 0.24 + height_extra, z_offset)
		_tree_crown_transforms.append(Transform3D(crown_basis, crown_position))

func _make_person(parent: Node3D, node_name: String, pos: Vector3, shirt: Material, skin: Material, scale_value: float, with_bag: bool) -> Node3D:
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
	return person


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
