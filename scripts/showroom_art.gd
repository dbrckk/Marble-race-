extends RefCounted
## Reusable model kits. Every mesh has one opaque surface; fixtures replace
## the shelf/block pairs and globes rather than adding a second art layer.
const Parts = preload("res://scripts/biome_signature.gd")
const CASE := [Color("#42342b"), Color("#20364b"), Color("#302a31")]
const METAL := [Color("#bc824b"), Color("#638ca3"), Color("#99553c")]
const TRIM := [Color("#f5cb7e"), Color("#b7eef7"), Color("#ffb06a")]
static var cache := {}

static func _start() -> SurfaceTool:
    var s := SurfaceTool.new()
    s.begin(Mesh.PRIMITIVE_TRIANGLES)
    return s

static func _block(s: SurfaceTool, at: Vector3, size: Vector3, color: Color, tilt := 0.0) -> void:
    Parts._append_box(s,size,Basis(Vector3.BACK,tilt),at,color)

static func _disc(s: SurfaceTool, at: Vector3, radius: float, depth: float, color: Color, sides := 12) -> void:
    Parts._append_taper(s,radius,radius,depth,0.0,sides,color,at,Basis(Vector3.RIGHT,PI*0.5))

static func kit(theme: int) -> Dictionary:
    if cache.has(theme):
        return cache[theme]
    var dark: Color = CASE[theme]
    var metal: Color = METAL[theme]
    var trim: Color = TRIM[theme]
    var paint := StandardMaterial3D.new()
    paint.vertex_color_use_as_albedo = true
    paint.vertex_color_is_srgb = true
    paint.roughness = 0.51
    paint.metallic = 0.18
    var shell := _start()
    # Local +Z faces the racing line. Stepped casing anchors to the wall.
    _block(shell,Vector3.ZERO,Vector3(7.7,2.1,0.58),dark)
    for side in [-1,1]:
        _block(shell,Vector3(0,side*0.97,0.34),Vector3(7.86,0.12,0.18),metal)
        _block(shell,Vector3(side*3.65,0,0.33),Vector3(0.16,1.8,0.13),metal)
        for bar in 3:
            _block(shell,Vector3(side*2.50,(bar-1)*0.34,0.34),
                Vector3(1.43 if bar == 1 else 1.06,0.10,0.11),trim if bar == 1 else metal)
    var emblem := _start()
    _disc(emblem,Vector3.ZERO,1.41,0.29,dark,16)
    _disc(emblem,Vector3(0,0,0.16),1.32,0.12,metal,16)
    _disc(emblem,Vector3(0,0,0.24),1.16,0.10,dark,16)
    if theme == 0:
        # Brass clockwork wheel, inset axle and ten separate rim teeth.
        for i in 10:
            var a := TAU*float(i)/10.0
            _block(emblem,Vector3(-sin(a)*0.84,cos(a)*0.84,0.38),Vector3(0.30,0.39,0.15),trim,a)
        _disc(emblem,Vector3(0,0,0.39),0.83,0.16,trim)
        _disc(emblem,Vector3(0,0,0.49),0.48,0.11,dark)
        _disc(emblem,Vector3(0,0,0.56),0.24,0.09,metal,8)
    elif theme == 1:
        for i in 6:
            var a := TAU*float(i)/6.0
            var basis := Basis(Vector3.BACK,a)
            _block(emblem,basis*Vector3(0,0.51,0.39),Vector3(0.14,1.04,0.14),trim,a)
            for side in [-1,1]:
                _block(emblem,basis*Vector3(side*0.14,0.69,0.39),Vector3(0.12,0.47,0.13),trim,a-side*0.74)
        _disc(emblem,Vector3(0,0,0.49),0.30,0.10,metal,6)
    else:
        # Industrial foundry mark: a broad anvil over a tapered foot.
        _block(emblem,Vector3(0,0.28,0.39),Vector3(1.77,0.31,0.17),trim)
        _block(emblem,Vector3(0,-0.04,0.39),Vector3(0.70,0.50,0.17),trim)
        _block(emblem,Vector3(0,-0.41,0.39),Vector3(1.22,0.25,0.17),trim)
        for side in [-1,1]:
            _block(emblem,Vector3(side*0.44,0.02,0.39),Vector3(0.16,0.61,0.15),trim,-side*0.76)
    var shade := _start()
    Parts._append_taper(shade,0.31,1.10,0.56,0.29,12,metal)
    Parts._append_taper(shade,1.12,1.12,0.11,0.0,12,dark)
    Parts._append_taper(shade,0.26,0.32,0.29,0.70,8,dark)
    Parts._append_taper(shade,0.73,0.53,0.23,-0.16,12,trim)
    _block(shade,Vector3(0,0.94,0),Vector3(33.0,0.18,0.21),dark)
    cache[theme] = {"shell":shell.commit(),"emblem":emblem.commit(),"lamp":shade.commit(),"paint":paint}
    return cache[theme]
