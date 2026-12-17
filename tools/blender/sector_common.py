"""Small Blender 4.x kit for the Marble Race sector pylons.

Coordinates are metres, Z-up: the front is negative Y. Blender's glTF
exporter maps that front to +Z in the engine. Color is stored as linear
COLOR_0 on one opaque mesh, so an imported asset needs only one road batch.
"""
from pathlib import Path
import math
import sys
import bpy
import bmesh

MATERIAL = None


def reset():
    global MATERIAL
    bpy.ops.wm.read_factory_settings(use_empty=True)
    MATERIAL = bpy.data.materials.new("Sector baked paint")
    MATERIAL.use_nodes = True
    nodes = MATERIAL.node_tree.nodes
    surface = nodes.get("Principled BSDF")
    surface.inputs["Metallic"].default_value = 0.18
    surface.inputs["Roughness"].default_value = 0.48
    paint = nodes.new("ShaderNodeVertexColor")
    paint.layer_name = "Paint"
    MATERIAL.node_tree.links.new(paint.outputs["Color"], surface.inputs["Base Color"])


def _linear(value):
    return value / 12.92 if value <= 0.04045 else ((value + 0.055) / 1.055) ** 2.4


def _rgba(hex_color):
    digits = hex_color.lstrip("#")
    assert len(digits) == 6, hex_color
    return tuple(_linear(int(digits[i:i+2],16)/255.0) for i in [0,2,4]) + (1.0,)


def _finish(obj, name, color, bevel):
    obj.name = name
    obj.data.materials.clear()
    obj.data.materials.append(MATERIAL)
    colors = obj.data.color_attributes.new(name="Paint", type="FLOAT_COLOR", domain="POINT")
    obj.data.color_attributes.active_color = colors
    for dst in colors.data:
        dst.color = _rgba(color)
    if bevel > 0.0:
        mod = obj.modifiers.new("Controlled chamfer", "BEVEL")
        mod.width = bevel
        mod.segments = 1
        mod.limit_method = "ANGLE"
        mod.angle_limit = math.radians(24.0)
        bpy.context.view_layer.objects.active = obj
        bpy.ops.object.modifier_apply(modifier=mod.name)
    return obj


def box(name, xyz, dimensions, hex_color, bevel=0.025, rotation=(0,0,0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=xyz)
    obj = bpy.context.object
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False,rotation=False,scale=True)
    obj.rotation_euler = rotation
    return _finish(obj,name,hex_color,bevel)


def cylinder(name, xyz, radius, depth, hex_color, vertices=12, bevel=0.014, rotation=(0,0,0)):
    bpy.ops.mesh.primitive_cylinder_add(vertices=vertices,radius=radius,depth=depth,location=xyz)
    obj = bpy.context.object
    obj.rotation_euler = rotation
    return _finish(obj,name,hex_color,bevel)


def prism(name, profile_xz, min_y, max_y, color, bevel=0.01):
    count = len(profile_xz)
    points = [(x,y,z) for y in [min_y,max_y] for x,z in profile_xz]
    faces = [list(range(count)),list(reversed(range(count,2*count)))]
    for i in range(count):
        j = (i+1)%count
        faces.append((i,j,j+count,i+count))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(points,[],faces)
    mesh.update()
    edit = bmesh.new()
    edit.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(edit, faces=edit.faces)
    edit.to_mesh(mesh)
    edit.free()
    obj = bpy.data.objects.new(name,mesh)
    bpy.context.collection.objects.link(obj)
    bpy.ops.object.select_all(action="DESELECT")
    obj.select_set(True)
    bpy.context.view_layer.objects.active = obj
    return _finish(obj,name,color,bevel)


def export_sector(name):
    args = sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    default = Path(__file__).resolve().parents[2] / "assets" / "models" / (name+".glb")
    destination = Path(args[0]).resolve() if args else default
    assert destination.suffix == ".glb", str(destination)
    destination.parent.mkdir(parents=True,exist_ok=True)
    bpy.ops.object.select_all(action="SELECT")
    meshes = [obj for obj in bpy.context.selected_objects if obj.type=="MESH"]
    assert meshes
    bpy.context.view_layer.objects.active = meshes[0]
    bpy.ops.object.join()
    obj = bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj.name = "SectorPylon"
    obj.data.name = name
    obj.data.materials.clear()
    obj.data.materials.append(MATERIAL)
    for polygon in obj.data.polygons:
        polygon.material_index = 0
    modifier = obj.modifiers.new("Export triangulation", "TRIANGULATE")
    modifier.quad_method = "BEAUTY"
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    obj.data.color_attributes.active_color = obj.data.color_attributes["Paint"]
    points = [v.co for v in obj.data.vertices]
    assert all(abs(v.x) <= 0.741 and abs(v.y) <= 0.436 and
               -0.003 <= v.z <= 3.101 for v in points), [
                   (min(v[i] for v in points),max(v[i] for v in points)) for i in range(3)]
    assert len(obj.data.polygons) <= 1800, len(obj.data.polygons)
    bpy.ops.export_scene.gltf(
        filepath=str(destination), export_format="GLB",
        use_selection=True, export_yup=True, export_animations=False,
        export_cameras=False, export_lights=False, export_normals=True, export_texcoords=False
    )
    print(f"SECTOR_BLENDER_PASS {name}: {len(obj.data.polygons)} triangles, {destination.stat().st_size} bytes")
