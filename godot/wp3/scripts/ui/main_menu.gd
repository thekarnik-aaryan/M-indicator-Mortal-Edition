extends Control
## Main menu for M-Indicator: a railway poster/wayfinding composition, not a stack of UI cards.

const BACKDROP_SCRIPT = preload("res://scripts/ui/menu_backdrop.gd")
const PAPER := Color("#eee4d0")
const MUTED := Color("#c8c5b7")
const SAFFRON := Color("#dda84c")
const MAROON := Color("#8b304e")

var _start_buttons: Array[Button] = []
var _starting := false

func _ready() -> void:
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _build_screen()
    _start_buttons[0].grab_focus()

func _unhandled_input(event: InputEvent) -> void:
    if _starting or not (event is InputEventKey) or not event.pressed or event.echo:
        return
    if event.keycode == KEY_1:
        _start_run("res://scenes/run.tscn")
        get_viewport().set_input_as_handled()
    elif event.keycode == KEY_2:
        _start_run("res://scenes/run_fast.tscn")
        get_viewport().set_input_as_handled()
    elif event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
        _start_run("res://scenes/run.tscn")
        get_viewport().set_input_as_handled()

func _build_screen() -> void:
    var backdrop: Control = BACKDROP_SCRIPT.new()
    backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backdrop.z_index = -10
    add_child(backdrop)

    # Small railway identity line.
    var identity := _label("WESTERN RAILWAY     /     MUMBAI SUBURBAN", 18, SAFFRON)
    _place(identity, 0.058, 0.092, 0.48, 0.135)
    identity.add_theme_constant_override("outline_size", 2)
    identity.add_theme_color_override("font_outline_color", Color("#243338"))
    add_child(identity)

    # Oversized, deliberately simple title typography.
    var title := _label("MUMBAI\nLOCAL", 104, PAPER)
    title.add_theme_font_size_override("font_size", 104)
    title.add_theme_constant_override("line_spacing", -12)
    title.add_theme_constant_override("outline_size", 3)
    title.add_theme_color_override("font_outline_color", Color(0.04, 0.07, 0.08, 0.55))
    _place(title, 0.054, 0.205, 0.47, 0.49)
    add_child(title)

    var edition := _label("MORTAL EDITION", 24, Color("#e8b65e"))
    edition.add_theme_constant_override("outline_size", 2)
    edition.add_theme_color_override("font_outline_color", Color("#29383a"))
    _place(edition, 0.06, 0.495, 0.36, 0.54)
    add_child(edition)

    var divider := ColorRect.new()
    divider.color = MAROON
    _place(divider, 0.06, 0.565, 0.255, 0.572)
    add_child(divider)

    var route := _label("CHURCHGATE  —  DADAR", 25, PAPER)
    route.add_theme_constant_override("outline_size", 2)
    route.add_theme_color_override("font_outline_color", Color("#263638"))
    _place(route, 0.06, 0.594, 0.43, 0.638)
    add_child(route)

    var tagline := _label("NINE STATIONS. ONE CHANCE TO MAKE IT.", 16, MUTED)
    tagline.add_theme_constant_override("outline_size", 2)
    tagline.add_theme_color_override("font_outline_color", Color("#263638"))
    _place(tagline, 0.06, 0.651, 0.47, 0.69)
    add_child(tagline)

    var slow_button := _make_start_button("SLOW LOCAL", "res://scenes/run.tscn", false)
    _place(slow_button, 0.06, 0.705, 0.285, 0.775)
    add_child(slow_button)
    _start_buttons.append(slow_button)

    var slow_note := _label("STOPS AT ALL NINE STATIONS", 12, MUTED)
    _place(slow_note, 0.06, 0.775, 0.33, 0.805)
    add_child(slow_note)

    var fast_button := _make_start_button("FAST LOCAL", "res://scenes/run_fast.tscn", true)
    _place(fast_button, 0.06, 0.812, 0.335, 0.882)
    add_child(fast_button)
    _start_buttons.append(fast_button)

    var fast_note := _label("FASTER SPEED PROGRESSION  •  STOPS: CHURCHGATE / MUMBAI CENTRAL / DADAR", 12, MUTED)
    _place(fast_note, 0.06, 0.882, 0.58, 0.91)
    add_child(fast_note)

    var hint := _label("PRESS 1 / 2 TO START A SERVICE", 13, MUTED)
    hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
    hint.add_theme_constant_override("outline_size", 2)
    hint.add_theme_color_override("font_outline_color", Color("#263638"))
    _place(hint, 0.06, 0.913, 0.36, 0.94)
    add_child(hint)

    # Compact control legend: no boxed cards, no empty panels.
    var controls_title := _label("THE RULES", 15, SAFFRON)
    _place(controls_title, 0.06, 0.94, 0.18, 0.965)
    add_child(controls_title)

    var controls := _label("A / D  MOVE       SPACE  JUMP + CATCH       S  THRUST       X  SHOVE", 16, PAPER)
    controls.add_theme_constant_override("outline_size", 2)
    controls.add_theme_color_override("font_outline_color", Color("#263638"))
    _place(controls, 0.06, 0.965, 0.74, 0.995)
    add_child(controls)

    var note := _label("ONE HIT ENDS THE RUN    •    ESC TO PAUSE", 13, Color("#e2c99c"))
    note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
    note.add_theme_constant_override("outline_size", 2)
    note.add_theme_color_override("font_outline_color", Color("#263638"))
    _place(note, 0.68, 0.95, 0.95, 0.98)
    add_child(note)

func _make_start_button(text_value: String, scene_path: String, fast: bool) -> Button:
    var button := Button.new()
    button.text = text_value
    button.custom_minimum_size = Vector2(360, 64)
    button.add_theme_font_size_override("font_size", 19)
    button.add_theme_color_override("font_color", PAPER)
    button.add_theme_color_override("font_hover_color", Color.WHITE)
    button.add_theme_color_override("font_pressed_color", PAPER)
    button.focus_mode = Control.FOCUS_ALL
    button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

    var normal := _button_style(Color("#792b47") if not fast else Color("#294b59"), Color("#d8a34c"))
    var hover := _button_style(Color("#963b58") if not fast else Color("#356779"), Color("#f0c16c"))
    var pressed := _button_style(Color("#572239") if not fast else Color("#1d3944"), Color("#b88945"))
    button.add_theme_stylebox_override("normal", normal)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("pressed", pressed)
    button.add_theme_stylebox_override("focus", _button_style(Color(0, 0, 0, 0), Color("#edc77e")))
    button.pressed.connect(_start_run.bind(scene_path))
    return button

func _button_style(fill: Color, border: Color) -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = fill
    style.border_color = border
    style.border_width_left = 2
    style.border_width_right = 2
    style.border_width_top = 2
    style.border_width_bottom = 2
    style.content_margin_left = 22.0
    style.content_margin_right = 22.0
    style.content_margin_top = 13.0
    style.content_margin_bottom = 13.0
    # Square corners are intentional: this should feel like railway signage, not an app card.
    return style

func _label(value: String, font_size: int, color: Color) -> Label:
    var label := Label.new()
    label.text = value
    label.add_theme_font_size_override("font_size", font_size)
    label.add_theme_color_override("font_color", color)
    label.autowrap_mode = TextServer.AUTOWRAP_OFF
    label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
    label.mouse_filter = Control.MOUSE_FILTER_IGNORE
    return label

func _place(control: Control, left: float, top: float, right: float, bottom: float) -> void:
    control.anchor_left = left
    control.anchor_top = top
    control.anchor_right = right
    control.anchor_bottom = bottom
    control.offset_left = 0.0
    control.offset_top = 0.0
    control.offset_right = 0.0
    control.offset_bottom = 0.0

func _start_run(scene_path: String = "res://scenes/run.tscn") -> void:
    if _starting:
        return
    _starting = true
    for button in _start_buttons:
        button.disabled = true
    get_tree().change_scene_to_file(scene_path)
