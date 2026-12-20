extends SceneTree
## Procedural linear material maps: 512px, mipmapped, seamlessly tileable.
const ICE := "res://assets/textures/materials/ice_craze.png"
const ALLOY := "res://assets/textures/materials/alloy_brush.png"
const MICRO_NORMAL := "res://assets/textures/materials/micro_normal.png"
const WOOD_DETAIL := "res://assets/textures/materials/wood_detail.png"
const MARBLE_PATINA := "res://assets/textures/materials/marble_patina.png"

func _initialize() -> void:
    call_deferred("_run")

func _channel(c: Color, channel: int) -> float:
    if channel == 0:
        return c.r
    if channel == 1:
        return c.g
    return c.b

func _mean(img: Image, channel: int) -> float:
    var total := 0.0
    var count := 0
    for y in range(0, 512, 8):
        for x in range(0, 512, 8):
            total += _channel(img.get_pixel(x, y), channel)
            count += 1
    return total / float(count)

func _seam(img: Image, channel: int) -> float:
    var vertical := 0.0
    var horizontal := 0.0
    for i in range(0, 512, 8):
        vertical += absf(_channel(img.get_pixel(0, i), channel) - _channel(img.get_pixel(511, i), channel))
        horizontal += absf(_channel(img.get_pixel(i, 0), channel) - _channel(img.get_pixel(i, 511), channel))
    return maxf(vertical, horizontal) / 64.0

func _spread(img: Image, channel: int) -> float:
    var mean := _mean(img, channel)
    var total := 0.0
    var count := 0
    for y in range(0, 512, 8):
        for x in range(0, 512, 8):
            var d: float = _channel(img.get_pixel(x, y), channel) - mean
            total += d * d
            count += 1
    return sqrt(total / float(count))

func _run() -> void:
    for path in [ICE, ALLOY]:
        var tex := load(path) as Texture2D
        assert(tex != null and tex.get_width() == 512 and tex.get_height() == 512,
            "Material map must load at 512px: %s" % path)
        assert(tex.get_image().has_mipmaps(), "Material map needs mipmaps: %s" % path)
    var ice := (load(ICE) as Texture2D).get_image()
    assert(_mean(ice, 0) > 0.03 and _mean(ice, 0) < 0.20,
        "Ice cracks need a sparse readable line mask (%.3f)" % _mean(ice, 0))
    assert(_mean(ice, 1) > 0.40 and _mean(ice, 1) < 0.60,
        "Ice frost clouds must stay around mid grey (%.3f)" % _mean(ice, 1))
    assert(_spread(ice, 2) > 0.04, "Ice cell variation needs visible contrast")
    for c in range(3):
        assert(_seam(ice, c) < 0.16, "Ice map must wrap seamlessly (channel %d)" % c)
    var alloy := (load(ALLOY) as Texture2D).get_image()
    assert(_spread(alloy, 0) > 0.05 and _spread(alloy, 0) < 0.40,
        "Alloy brushing needs mid contrast (%.3f)" % _spread(alloy, 0))
    assert(_mean(alloy, 1) > 0.42 and _mean(alloy, 1) < 0.58,
        "Oxide clouds must stay around mid grey (%.3f)" % _mean(alloy, 1))
    assert(_mean(alloy, 2) > 0.005 and _mean(alloy, 2) < 0.08,
        "Pitting must stay sparse (%.4f)" % _mean(alloy, 2))
    for c in range(3):
        assert(_seam(alloy, c) < 0.16, "Alloy map must wrap seamlessly (channel %d)" % c)
    for path in [MICRO_NORMAL, WOOD_DETAIL, MARBLE_PATINA]:
        var extra := load(path) as Texture2D
        assert(extra != null and extra.get_width() == 512 and extra.get_height() == 512,
            "Detail map must load at 512px: %s" % path)
        assert(extra.get_image().has_mipmaps(), "Detail map needs mipmaps: %s" % path)
    var micro := (load(MICRO_NORMAL) as Texture2D).get_image()
    assert(_mean(micro, 2) > 0.78, "Micro normal must stay mostly flat (blue %.3f)" % _mean(micro, 2))
    assert(_spread(micro, 0) > 0.015 and _spread(micro, 1) > 0.015,
        "Micro normal needs readable slopes")
    for c in range(3):
        assert(_seam(micro, c) < 0.16, "Micro normal must wrap seamlessly (channel %d)" % c)
    var wood := (load(WOOD_DETAIL) as Texture2D).get_image()
    assert(_spread(wood, 0) > 0.06, "Wood fibres need visible grain contrast")
    assert(_spread(wood, 2) > 0.05, "Wood wear patches need visible variation")
    assert(_mean(wood, 1) > 0.02 and _mean(wood, 1) < 0.30,
        "Wood pores must stay sparse (%.3f)" % _mean(wood, 1))
    for c in range(3):
        assert(_seam(wood, c) < 0.16, "Wood detail must wrap seamlessly (channel %d)" % c)
    var patina := (load(MARBLE_PATINA) as Texture2D).get_image()
    assert(_spread(patina, 0) > 0.05, "Marble patina scratches need visible slope")
    assert(_spread(patina, 1) > 0.06, "Marble dust must show gentle clouds")
    assert(_mean(patina, 1) > 0.40 and _mean(patina, 1) < 0.60,
        "Marble dust must stay around mid grey (%.3f)" % _mean(patina, 1))
    assert(_mean(patina, 2) > 0.005 and _mean(patina, 2) < 0.08,
        "Marble pits must stay sparse (%.4f)" % _mean(patina, 2))
    for c in range(3):
        assert(_seam(patina, c) < 0.16, "Marble patina must wrap seamlessly (channel %d)" % c)
    print("MATERIAL_MAPS_PASS: 512px mipmapped ice/alloy/wood/micro-normal/marble-patina maps wrap seamlessly")
    quit(0)
