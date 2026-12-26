extends CanvasLayer
## Compact run HUD, pause overlay and result panel. Reads simulation state only.

const STATIONS := ["Churchgate", "Marine Lines", "Charni Road", "Grant Road", "Mumbai Central", "Mahalaxmi", "Lower Parel", "Prabhadevi", "Dadar"]

var _get_state: Callable
var _top_label: Label
var _score_label: Label
var _state_label: Label
var _controls_label: Label
var _pause_panel: PanelContainer
var _result_panel: PanelContainer
var _result_title: Label
var _pause_open := false
var _finished := false

func _ready() -> void:
    process_mode = Node.PROCESS_MODE_ALWAYS
    layer = 8
    _build_hud()

func bind(state_provider: Callable) -> void:
    _get_state = state_provider

func sync_run(run: RunState) -> void:
    if run == null:
        return
    var current: int = clampi(run.seg, 0, STATIONS.size() - 1)
    var next: int = mini(current + 1, STATIONS.size() - 1)
    var service_name := "FAST LOCAL" if run.service == SimTypes.Service.FAST_LOCAL else "SLOW LOCAL"
    var state_text: String = "AT " + STATIONS[current].to_upper() if run.state == SimTypes.State.DWELL else "NEXT: " + STATIONS[next].to_upper()
    if run.state == SimTypes.State.RUNNING and run.service == SimTypes.Service.FAST_LOCAL:
        state_text = "NEXT STOP: " + STATIONS[next].to_upper() if Timeline.station_is_stop(run.service, next) else "PASSING: " + STATIONS[next].to_upper()
    if run.state == SimTypes.State.ENDED:
        state_text = "JOURNEY COMPLETE" if run.result == SimTypes.Result.WON else "RUN ENDED"
    _top_label.text = "WESTERN LINE  /  " + service_name + "  /  " + state_text
    _score_label.text = "%05d  •  %05.0f m" % [roundi(run.score), run.run_distance]
    match run.state:
        SimTypes.State.DWELL: _state_label.text = "STATION STOP  •  BOARDING"
        SimTypes.State.DEPARTING: _state_label.text = "DOORS CLOSING  •  DEPARTING"
        SimTypes.State.RUNNING:
            if run.service == SimTypes.Service.FAST_LOCAL and not Timeline.station_is_stop(run.service, next):
                _state_label.text = "PASSING " + STATIONS[next].to_upper()
            else:
                _state_label.text = "SURVIVE THE JOURNEY"
        SimTypes.State.ARRIVING: _state_label.text = "APPROACHING " + STATIONS[next].to_upper()
        SimTypes.State.DYING: _state_label.text = "HOLD ON"
        SimTypes.State.ENDED: _state_label.text = ""
    _state_label.visible = not _state_label.text.is_empty() and not _finished
    if run.state == SimTypes.State.ENDED and not _finished:
        _finished = true
        _state_label.visible = false
        _show_result(run.result)

func _unhandled_input(event: InputEvent) -> void:
    if not (event is InputEventKey) or not event.pressed or event.echo:
        return
    if event.keycode == KEY_ESCAPE and not _finished:
        _pause_open = not _pause_open
        _pause_panel.visible = _pause_open
        get_tree().paused = _pause_open
        get_viewport().set_input_as_handled()

func _build_hud() -> void:
    # Keep the gameplay view open: use outlined text instead of large opaque bars.
    _top_label = _label("WESTERN LINE  /  CHURCHGATE", 16, Color(0.97, 0.96, 0.91))
    _top_label.anchor_left = 0.025
    _top_label.anchor_top = 0.025
    _top_label.anchor_right = 0.66
    _top_label.anchor_bottom = 0.105
    _top_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    add_child(_top_label)

    _score_label = _label("00000  •  000 m", 17, Color(1.0, 0.76, 0.30))
    _score_label.anchor_left = 0.70
    _score_label.anchor_top = 0.025
    _score_label.anchor_right = 0.975
    _score_label.anchor_bottom = 0.105
    _score_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _score_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _score_label.autowrap_mode = TextServer.AUTOWRAP_OFF
    add_child(_score_label)

    _controls_label = _label("A / D  Move     SPACE  Jump + Catch     S / ↓  Thrust\nX / E  Shove     ESC  Pause", 12, Color(0.94, 0.95, 0.92))
    _controls_label.anchor_left = 0.025
    _controls_label.anchor_top = 0.885
    _controls_label.anchor_right = 0.53
    _controls_label.anchor_bottom = 0.985
    _controls_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    _controls_label.add_theme_color_override("font_shadow_color", Color(0.015, 0.02, 0.025, 0.95))
    add_child(_controls_label)

    _state_label = _label("SURVIVE THE JOURNEY", 14, Color(1.0, 0.84, 0.48))
    _state_label.anchor_left = 0.54
    _state_label.anchor_top = 0.90
    _state_label.anchor_right = 0.975
    _state_label.anchor_bottom = 0.975
    _state_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    _state_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    add_child(_state_label)

    _pause_panel = _make_center_panel("PAUSED", "Your run is paused.")
    _pause_panel.visible = false
    var pause_content := _pause_panel.get_child(0) as VBoxContainer
    pause_content.add_child(_make_button("RESUME", _resume))
    pause_content.add_child(_make_button("RESTART", _restart))
    pause_content.add_child(_make_button("MAIN MENU", _menu))
    add_child(_pause_panel)

    _result_panel = _make_center_panel("RUN ENDED", "The line keeps moving.")
    _result_panel.visible = false
    var result_content := _result_panel.get_child(0) as VBoxContainer
    _result_title = result_content.get_child(0) as Label
    result_content.add_child(_make_button("TRY AGAIN", _restart))
    result_content.add_child(_make_button("MAIN MENU", _menu))
    add_child(_result_panel)

func _show_result(result: int) -> void:
    get_tree().paused = false
    _result_panel.visible = true
    _result_title.text = "DADAR REACHED" if result == SimTypes.Result.WON else "YOU FELL FROM THE TRAIN"

func _make_center_panel(heading: String, detail: String) -> PanelContainer:
    var panel := PanelContainer.new()
    panel.anchor_left = 0.5
    panel.anchor_top = 0.5
    panel.anchor_right = 0.5
    panel.anchor_bottom = 0.5
    panel.offset_left = -156
    panel.offset_top = -104
    panel.offset_right = 156
    panel.offset_bottom = 104
    panel.add_theme_stylebox_override("panel", _panel_style(Color(0.025, 0.04, 0.055, 0.92), 10))
    var col := VBoxContainer.new()
    col.add_theme_constant_override("separation", 8)
    panel.add_child(col)
    var title := _label(heading, 23, Color(0.98, 0.95, 0.88))
    title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(title)
    var detail_label := _label(detail, 13, Color(0.78, 0.82, 0.82))
    detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    col.add_child(detail_label)
    return panel

func _make_button(text_value: String, action: Callable) -> Button:
    var button := Button.new()
    button.text = text_value
    button.custom_minimum_size = Vector2(0, 34)
    button.add_theme_font_size_override("font_size", 14)
    button.pressed.connect(action)
    return button

func _panel_style(color: Color, radius: int) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = color
    style.corner_radius_top_left = radius
    style.corner_radius_top_right = radius
    style.corner_radius_bottom_left = radius
    style.corner_radius_bottom_right = radius
    style.content_margin_left = 14.0
    style.content_margin_right = 14.0
    style.content_margin_top = 10.0
    style.content_margin_bottom = 10.0
    style.border_width_left = 1
    style.border_width_right = 1
    style.border_width_top = 1
    style.border_width_bottom = 1
    style.border_color = Color(0.54, 0.64, 0.66, 0.38)
    return style

func _label(text_value: String, font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = text_value
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.add_theme_color_override("font_shadow_color", Color(0.01, 0.015, 0.02, 0.95))
    label.add_theme_constant_override("shadow_offset_x", 1)
    label.add_theme_constant_override("shadow_offset_y", 2)
    label.add_theme_constant_override("outline_size", 2)
    label.add_theme_color_override("font_outline_color", Color(0.01, 0.015, 0.02, 0.75))
    label.autowrap_mode = TextServer.AUTOWRAP_OFF
    return label

func _resume() -> void:
    _pause_open = false
    _pause_panel.visible = false
    get_tree().paused = false

func _restart() -> void:
    get_tree().paused = false
    var scene_path := "res://scenes/run.tscn"
    if _get_state.is_valid():
        var run: RunState = _get_state.call()
        if run != null and run.service == SimTypes.Service.FAST_LOCAL:
            scene_path = "res://scenes/run_fast.tscn"
    get_tree().change_scene_to_file(scene_path)

func _menu() -> void:
    get_tree().paused = false
    get_tree().change_scene_to_file("res://scenes/menu.tscn")
