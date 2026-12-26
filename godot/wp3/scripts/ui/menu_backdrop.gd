extends Control
## Hand-composed, low-poly Mumbai railway illustration for the title screen.
## All geometry is drawn locally so the composition stays crisp and deterministic.

const SKY := Color("#899f9d")
const SKY_LIGHT := Color("#b5c0ae")
const DISTANT := Color("#657b78")
const DISTANT_DARK := Color("#405b5a")
const COACH := Color("#c8c8bd")
const COACH_SHADE := Color("#9caaa5")
const COACH_DARK := Color("#34474c")
const MAROON := Color("#812d4b")
const MAROON_DARK := Color("#4b263b")
const PLATFORM := Color("#8d8578")
const PLATFORM_LIGHT := Color("#b7ad97")
const TRACK := Color("#343d40")
const WIRE := Color("#35474a")

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    queue_redraw()

func _draw() -> void:
    var sx := size.x / 1920.0
    var sy := size.y / 1080.0
    draw_set_transform(Vector2.ZERO, 0.0, Vector2(sx, sy))

    # Late-afternoon sky and distant Mumbai skyline.
    draw_rect(Rect2(0, 0, 1920, 1080), SKY, true)
    draw_colored_polygon(PackedVector2Array([Vector2(0, 0), Vector2(1920, 0), Vector2(1920, 360), Vector2(0, 560)]), SKY_LIGHT)
    draw_circle(Vector2(1510, 205), 112, Color(0.93, 0.78, 0.52, 0.26))
    _building(980, 205, 150, 330, Color("#738783"), 5, 7)
    _building(1120, 290, 190, 255, Color("#536d69"), 6, 5)
    _building(1290, 155, 175, 390, Color("#617b75"), 5, 8)
    _building(1485, 255, 165, 280, Color("#7f8e83"), 5, 6)
    _building(1650, 195, 210, 350, Color("#516966"), 6, 7)
    _building(1840, 300, 130, 245, Color("#6e8179"), 4, 5)

    # Platform canopy and structural rhythm.
    draw_colored_polygon(PackedVector2Array([Vector2(1110, 265), Vector2(1920, 215), Vector2(1920, 280), Vector2(1135, 335)]), Color("#4a5552"))
    draw_colored_polygon(PackedVector2Array([Vector2(1110, 265), Vector2(1920, 215), Vector2(1920, 230), Vector2(1120, 282)]), Color("#c0b69e"))
    for x in range(1160, 1930, 185):
        draw_line(Vector2(x, 300), Vector2(x - 18, 635), Color("#454f4d"), 13.0)
        draw_line(Vector2(x - 18, 635), Vector2(x + 35, 635), Color("#454f4d"), 9.0)

    # Catenary masts and overhead wires.
    for x in [720, 1040, 1390, 1745]:
        draw_line(Vector2(x, 90), Vector2(x, 855), WIRE, 8.0)
        draw_line(Vector2(x - 45, 230), Vector2(x + 60, 230), WIRE, 7.0)
        draw_line(Vector2(x - 12, 230), Vector2(x + 36, 195), WIRE, 4.0)
    draw_line(Vector2(0, 135), Vector2(1920, 165), Color("#35474a"), 4.0)
    draw_line(Vector2(0, 175), Vector2(1920, 205), Color("#35474a"), 3.0)

    # A single station board, placed in the actual environment rather than as a UI card.
    draw_rect(Rect2(1470, 306, 294, 104), Color("#d9a43d"), true)
    draw_rect(Rect2(1478, 314, 278, 88), Color("#263b42"), true)
    draw_string(ThemeDB.fallback_font, Vector2(1512, 371), "DADAR", HORIZONTAL_ALIGNMENT_LEFT, 220, 42, Color("#f4ead3"))
    draw_rect(Rect2(1470, 410, 294, 8), MAROON, true)

    # Train coach: broad silver body, dark roof, Western Railway maroon belt.
    draw_colored_polygon(PackedVector2Array([Vector2(505, 407), Vector2(1820, 389), Vector2(1920, 466), Vector2(1920, 841), Vector2(475, 850)]), COACH)
    draw_colored_polygon(PackedVector2Array([Vector2(505, 407), Vector2(1820, 389), Vector2(1920, 430), Vector2(500, 453)]), Color("#64716e"))
    draw_colored_polygon(PackedVector2Array([Vector2(475, 811), Vector2(1920, 795), Vector2(1920, 842), Vector2(475, 850)]), MAROON)
    draw_line(Vector2(500, 804), Vector2(1920, 789), Color("#e2d6c4"), 7.0)
    draw_line(Vector2(505, 456), Vector2(1920, 443), Color("#e8e3d7"), 5.0)

    # Window bays with varied passenger silhouettes and safety grilles.
    for i in range(6):
        var x := 590.0 + float(i) * 208.0
        _window_bay(x, 494.0, 157.0, 205.0, i)

    # Door bay and coach markings.
    draw_rect(Rect2(1770, 463, 118, 324), Color("#46585a"), true)
    draw_rect(Rect2(1780, 473, 98, 303), Color("#98a7a0"), true)
    draw_line(Vector2(1828, 477), Vector2(1828, 774), Color("#536568"), 6.0)
    draw_rect(Rect2(1800, 595, 55, 22), Color("#34484b"), true)
    draw_string(ThemeDB.fallback_font, Vector2(1807, 612), "WR", HORIZONTAL_ALIGNMENT_LEFT, 45, 14, Color("#e8e0ce"))

    # Undercarriage, bogies and wheels.
    draw_rect(Rect2(520, 844, 1400, 55), Color("#414b4c"), true)
    for x in [690, 850, 1270, 1430, 1770, 1880]:
        draw_circle(Vector2(x, 867), 34, Color("#252f32"))
        draw_circle(Vector2(x, 867), 19, Color("#7b8580"))
        draw_circle(Vector2(x, 867), 8, Color("#343d40"))
    draw_rect(Rect2(740, 838, 180, 18), Color("#303a3d"), true)
    draw_rect(Rect2(1320, 838, 180, 18), Color("#303a3d"), true)

    # Platform, edge strip and paving joints.
    draw_colored_polygon(PackedVector2Array([Vector2(0, 818), Vector2(1920, 812), Vector2(1920, 930), Vector2(0, 944)]), PLATFORM)
    draw_colored_polygon(PackedVector2Array([Vector2(0, 818), Vector2(1920, 812), Vector2(1920, 835), Vector2(0, 858)]), PLATFORM_LIGHT)
    draw_line(Vector2(0, 858), Vector2(1920, 835), Color("#e2c47a"), 9.0)
    for x in range(0, 1920, 165):
        draw_line(Vector2(x, 865), Vector2(x - 14, 940), Color("#716b61", 0.45), 2.0)

    # Track foreground with sleepers and rails, fading into the lower frame.
    draw_colored_polygon(PackedVector2Array([Vector2(0, 948), Vector2(1920, 925), Vector2(1920, 1080), Vector2(0, 1080)]), TRACK)
    for i in range(12):
        var y := 957.0 + float(i) * 17.0
        var inset := float(i) * 7.0
        draw_line(Vector2(inset, y), Vector2(1920.0 - inset, y - 23.0), Color("#665e54"), 8.0)
    draw_line(Vector2(230, 1080), Vector2(720, 930), Color("#aeb7b1"), 12.0)
    draw_line(Vector2(830, 1080), Vector2(1035, 928), Color("#aeb7b1"), 12.0)
    draw_line(Vector2(233, 1073), Vector2(720, 923), Color("#e0ded1"), 3.0)
    draw_line(Vector2(833, 1073), Vector2(1035, 921), Color("#e0ded1"), 3.0)

    # Small human figures on the platform, deliberately varied and not repeated cards.
    _person(1315, 828, 0.82, Color("#a75d43"), Color("#343b3b"))
    _person(1390, 840, 0.68, Color("#d0b36c"), Color("#4d5b56"))
    _person(1510, 829, 0.92, Color("#557b70"), Color("#343d43"))
    _person(1630, 837, 0.74, Color("#9c4a4d"), Color("#4b4540"))
    _person(1710, 842, 0.66, Color("#d0c4ac"), Color("#475b61"))

    # A restrained dark wash on the left keeps the menu copy legible without a card.
    for i in range(18):
        var alpha := 0.48 * (1.0 - float(i) / 18.0)
        draw_rect(Rect2(float(i) * 38.0, 0, 39, 1080), Color(0.055, 0.085, 0.095, alpha), true)
    draw_rect(Rect2(0, 0, 14, 1080), MAROON, true)

    draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _building(x: float, y: float, w: float, h: float, color: Color, cols: int, rows: int) -> void:
    draw_colored_polygon(PackedVector2Array([Vector2(x, y), Vector2(x + w * 0.83, y - 20), Vector2(x + w, y + h), Vector2(x, y + h + 18)]), color)
    draw_colored_polygon(PackedVector2Array([Vector2(x + w * 0.83, y - 20), Vector2(x + w, y), Vector2(x + w, y + h), Vector2(x + w * 0.83, y + h - 20)]), color.darkened(0.16))
    for row in range(rows):
        for col in range(cols):
            var wx := x + 12.0 + float(col) * ((w - 25.0) / float(cols))
            var wy := y + 18.0 + float(row) * ((h - 30.0) / float(rows))
            draw_rect(Rect2(wx, wy, 10, 15), Color("#d0b98a", 0.68), true)

func _window_bay(x: float, y: float, w: float, h: float, variant: int) -> void:
    draw_rect(Rect2(x, y, w, h), Color("#293b43"), true)
    draw_rect(Rect2(x + 8, y + 8, w - 16, h - 16), Color("#6d8580"), true)
    draw_colored_polygon(PackedVector2Array([Vector2(x + 8, y + 8), Vector2(x + w - 8, y + 8), Vector2(x + w - 8, y + h * 0.57), Vector2(x + 8, y + h * 0.72)]), Color("#374e52"))
    var shirt_colors := [Color("#b67b50"), Color("#586c7c"), Color("#a4a08a"), Color("#8f5e51"), Color("#526d61"), Color("#b59a64")]
    var shirt: Color = shirt_colors[variant % shirt_colors.size()]
    # Two simplified passengers per bay, at different heights and positions.
    _window_person(x + 47.0, y + 132.0, 0.66, shirt)
    _window_person(x + 107.0, y + 137.0, 0.58, shirt.darkened(0.18))
    draw_rect(Rect2(x + w * 0.5 - 2, y, 4, h), Color("#b6b7a9"), true)
    for bar in range(5):
        var gx := x + 18.0 + float(bar) * 29.0
        draw_line(Vector2(gx, y + 6), Vector2(gx, y + h - 6), Color("#c0c5b8", 0.75), 3.0)
    draw_rect(Rect2(x - 5, y - 5, w + 10, 8), Color("#4b5b5c"), true)

func _window_person(cx: float, bottom: float, scale: float, shirt: Color) -> void:
    draw_circle(Vector2(cx, bottom - 66.0 * scale), 14.0 * scale, Color("#9c765a"))
    draw_colored_polygon(PackedVector2Array([
        Vector2(cx - 22.0 * scale, bottom - 50.0 * scale),
        Vector2(cx + 21.0 * scale, bottom - 50.0 * scale),
        Vector2(cx + 31.0 * scale, bottom),
        Vector2(cx - 30.0 * scale, bottom)
    ]), shirt)

func _person(cx: float, bottom: float, scale: float, shirt: Color, trousers: Color) -> void:
    draw_colored_polygon(PackedVector2Array([
        Vector2(cx - 11.0 * scale, bottom - 61.0 * scale),
        Vector2(cx + 12.0 * scale, bottom - 61.0 * scale),
        Vector2(cx + 20.0 * scale, bottom - 17.0 * scale),
        Vector2(cx + 7.0 * scale, bottom - 17.0 * scale),
        Vector2(cx, bottom - 4.0 * scale),
        Vector2(cx - 5.0 * scale, bottom - 17.0 * scale),
        Vector2(cx - 19.0 * scale, bottom - 17.0 * scale)
    ]), trousers)
    draw_colored_polygon(PackedVector2Array([
        Vector2(cx - 17.0 * scale, bottom - 78.0 * scale),
        Vector2(cx + 16.0 * scale, bottom - 78.0 * scale),
        Vector2(cx + 20.0 * scale, bottom - 39.0 * scale),
        Vector2(cx - 20.0 * scale, bottom - 39.0 * scale)
    ]), shirt)
    draw_circle(Vector2(cx, bottom - 91.0 * scale), 12.0 * scale, Color("#9e7659"))
