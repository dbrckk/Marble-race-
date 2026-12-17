extends Node2D
## Wordmarked vertical image for a real, validated offline-time challenge.
## No user data, current screen grab, network, OS picker or game writes.

const CHALLENGE := preload("res://scripts/race_challenge.gd")
const CODE_QR := preload("res://scripts/duel_qr.gd")
const QR_MOAT := 4
# QR modules map exactly to 9×9 output pixels in the portrait PNG.
const QR_PITCH := 4.8
const HEAVY := preload("res://assets/fonts/Rajdhani-Bold.ttf")
const REGULAR := preload("res://assets/fonts/Rajdhani-Medium.ttf")
const DESIGN := Vector2i(576,1024)
const EXPORT_SIZE := Vector2i(1080,1920)
const PLATES := [
    "res://assets/ui/duel_cards/duel_backplate_woodworks.svg",
    "res://assets/ui/duel_cards/duel_backplate_glacier.svg",
    "res://assets/ui/duel_cards/duel_backplate_forge.svg",
]
const CIRCUITS := ["WOODWORKS","GLACIER SWITCHBACK","GAUNTLET FORGE"]
const ACCENTS := [Color("#f4cd86"),Color("#98eff6"),Color("#ffb67e")]
const TEXT := Color("#f4f6fb")
const DIM := Color("#c4d2df")
var code := ""
var target: Dictionary = {}
var plate: Texture2D
var french := false
var qr_cells := PackedByteArray()

static func render(host: Node, invitation: String, high := false,
        localize_fr := false) -> Image:
    var canonical := CHALLENGE.extract_code(invitation)
    var data := CHALLENGE.parse(canonical)
    if data.is_empty() or not is_instance_valid(host) or not host.is_inside_tree() or (
        DisplayServer.get_name() == "headless"):
        return null
    var shell := SubViewport.new()
    var dimensions := EXPORT_SIZE if high else DESIGN
    shell.size = dimensions
    shell.disable_3d = true
    shell.render_target_update_mode = SubViewport.UPDATE_DISABLED
    host.add_child(shell)
    var artwork: Node2D = (load("res://scripts/duel_card.gd") as Script).new()
    artwork.code = canonical
    artwork.qr_cells = CODE_QR.encode(canonical)
    artwork.target = data
    artwork.french = localize_fr
    var asset: String = PLATES[int(data["track"])]
    if ResourceLoader.exists(asset,"Texture2D"):
        artwork.plate = load(asset) as Texture2D
    artwork.scale = Vector2(dimensions)/Vector2(DESIGN)
    shell.add_child(artwork)
    shell.render_target_update_mode = SubViewport.UPDATE_ONCE
    await RenderingServer.frame_post_draw
    if not is_instance_valid(shell):
        return null
    var image := shell.get_texture().get_image()
    shell.queue_free()
    if image == null or image.is_empty() or image.get_size() != dimensions:
        return null
    return image

func _ink(text: String, x: float, y: float, size: int, color: Color,
        heavy := true, width := 0.0) -> void:
    var font: Font = HEAVY if heavy else REGULAR
    var used := size
    if width > 0.0:
        var w := font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x
        if w > width:
            used = maxi(12,floori(float(size)*width/w))
        x += (width-font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,used).x)*0.5
    draw_string(font,Vector2(x,y),text,HORIZONTAL_ALIGNMENT_LEFT,-1,used,color)

func _panel(rect: Rect2, color: Color, outline: Color, radius: int) -> void:
    var surface := StyleBoxFlat.new()
    surface.bg_color = color
    surface.border_color = outline
    surface.set_border_width_all(1)
    surface.set_corner_radius_all(radius)
    draw_style_box(surface,rect)

func _draw_qr(origin: Vector2) -> void:
    var span := (CODE_QR.SIDE+QR_MOAT*2)*QR_PITCH
    draw_rect(Rect2(origin,Vector2.ONE*span),Color.WHITE)
    # No antialias, icon, trim, tint or border in the four-module quiet zone.
    for y in range(CODE_QR.SIDE):
        for x in range(CODE_QR.SIDE):
            if qr_cells[y*CODE_QR.SIDE+x] != 0:
                var cell := origin+Vector2(x+QR_MOAT,y+QR_MOAT)*QR_PITCH
                draw_rect(Rect2(cell,Vector2.ONE*QR_PITCH),Color.BLACK)

func _draw() -> void:
    if target.is_empty():
        return
    var track: int = target["track"]
    var ink: Color = ACCENTS[track]
    var stamps: PackedInt32Array = target["targets"]
    var paper := Rect2(Vector2.ZERO,Vector2(DESIGN))
    draw_rect(paper,Color("#0c1622"))
    if is_instance_valid(plate):
        draw_texture_rect(plate,paper,false)
    draw_line(Vector2(62,117),Vector2(89,117),ink,4.0)
    _ink("MARBLE RACE",103,124,27,TEXT)
    _ink(code.left(3),467,124,17,DIM)
    _ink("DÉFI CHRONO" if french else "TIME CHALLENGE",52,206,21,ink,true,472)
    _ink("BATS MON TEMPS" if french else "BEAT MY TIME",52,262,56,TEXT,true,472)
    _ink(CIRCUITS[track],52,309,28,DIM,true,472)

    _panel(Rect2(52,347,472,180),Color("#101b25"),ink.darkened(0.35),20)
    _ink("TEMPS À BATTRE" if french else "TARGET TIME",74,391,21,ink,true,428)
    _ink("%.3f s" % (float(stamps[3])/1000.0),68,473,89,TEXT,true,440)
    _ink(("%s %02d   /   %s" % ["TRACÉ" if french else "LAYOUT",
        int(target["layout"])+1,str(target["perk"]).to_upper()]),68,507,20,DIM,true,440)

    var previous := 0
    var split_text := "SECTEURS  /  TEMPS PARTIELS" if french else "SECTOR SPLITS"
    _ink(split_text,55,575,18,ink)
    for i in range(4):
        var x := 52.0+120.0*float(i)
        _panel(Rect2(x,600,112,86),Color("#142432"),Color(ink,0.42),10)
        _ink("S%02d" % (i+1),x+8.0,628,17,DIM,true,96)
        _ink("%.3f" % (float(stamps[i]-previous)/1000.0),
            x+8.0,667,26,TEXT,true,96)
        previous = stamps[i]

    _panel(Rect2(52,707,472,195),Color("#101b25"),Color(ink,0.65),15)
    if qr_cells.size() == CODE_QR.SIDE*CODE_QR.SIDE:
        _draw_qr(Vector2(352,728))
        _ink("SCANNE LE CODE" if french else "SCAN THE CODE",67,752,28,ink)
        _ink("Copie le code détecté, puis colle-le" if french else "Copy the scanned text, then paste it",67,790,17,DIM,false)
        _ink("dans Marble Race > Code duel." if french else "in Marble Race > Duel code.",67,819,17,DIM,false)
        _ink("CODE À COPIER" if french else "OR COPY THE CODE",67,852,16,ink)
        _ink(code,67,875,19,TEXT,true,271)
    else:
        _ink("CODE DU DÉFI" if french else "DUEL CODE",68,756,19,ink,true,440)
        _ink(code,66,796,22,TEXT,true,444)
        _ink("MARBLE RACE  >  DUEL CODE  >  COLLER" if french else (
            "MARBLE RACE  >  DUEL CODE  >  PASTE"),69,840,18,DIM,true,438)
    _ink("DÉFI HORS LIGNE  /  AUCUN COMPTE REQUIS" if french else (
        "OFFLINE CHALLENGE  /  NO ACCOUNT REQUIRED"),53,941,18,TEXT,true,470)
