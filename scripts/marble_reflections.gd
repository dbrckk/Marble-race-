extends RefCounted
## Room reflections are local optical art only. On qualified graphics tiers
## the single player material and the visible garage read one static map.
const ROOM_PATHS := [
    "res://assets/textures/marble_reflection_woodworks.png",
    "res://assets/textures/marble_reflection_glacier.png",
    "res://assets/textures/marble_reflection_forge.png",
    "res://assets/textures/marble_reflection_garage.png"
]
const GARAGE := 3
static var _rooms: Dictionary = {}

static func bind(material: ShaderMaterial, room: int, enabled: bool) -> void:
    if material == null:
        return
    if not enabled:
        material.set_shader_parameter("has_room_reflection",false)
        return
    if not _rooms.has(room):
        _rooms[room] = load(ROOM_PATHS[room]) as Texture2D
    var plate := _rooms[room] as Texture2D
    material.set_shader_parameter("room_reflection",plate)
    material.set_shader_parameter("has_room_reflection",is_instance_valid(plate))
