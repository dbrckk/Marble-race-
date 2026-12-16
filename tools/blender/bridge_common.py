"""Blender tools for drawing unit-sized bridge modules."""
from pathlib import Path
import sys
import bpy
from mathutils import Vector
import sector_common as primitives
from sector_common import box, cylinder, prism, reset

def rail(name, a, b, width, depth, color, bevel=0.0):
    """Add a rectangular strut whose long local axis runs from a to b."""
    start, end = Vector(a), Vector(b)
    delta=end-start
    turns=delta.to_track_quat("Z","Y").to_euler()
    return box(name,(start+end)*0.5,(width,depth,delta.length),color,bevel,turns)

def export_bridge(name):
    """Export a one-surface, vertex-painted unit module (negative Y front)."""
    assert name.rsplit("_",1)[-1] in ["pier","truss"], name
    args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    default=Path(__file__).resolve().parents[2]/"assets"/"models"
    folder=Path(args[0]).resolve() if args else default
    assert folder.suffix!=".glb", "Pass a destination folder after --"
    folder.mkdir(parents=True,exist_ok=True)
    file=folder/(name+".glb")
    bpy.ops.object.select_all(action="SELECT")
    visible=[obj for obj in bpy.context.selected_objects if obj.type=="MESH"]
    assert visible
    bpy.context.view_layer.objects.active=visible[0]
    bpy.ops.object.join()
    obj=bpy.context.object
    bpy.ops.object.transform_apply(location=True,rotation=True,scale=True)
    obj.name="BridgeModule"
    obj.data.name=name
    obj.data.materials.clear()
    obj.data.materials.append(primitives.MATERIAL)
    for polygon in obj.data.polygons:
        polygon.material_index=0
    modifier=obj.modifiers.new("Export triangulation","TRIANGULATE")
    modifier.quad_method="BEAUTY"
    bpy.ops.object.modifier_apply(modifier=modifier.name)
    obj.data.color_attributes.active_color=obj.data.color_attributes["Paint"]
    points=[v.co for v in obj.data.vertices]
    assert all(abs(q)<=.501 for v in points for q in v), [
        (min(v[i] for v in points),max(v[i] for v in points)) for i in range(3)]
    assert len(obj.data.polygons)<=1000, len(obj.data.polygons)
    axis=2 if name.endswith("_pier") else 0
    assert min(v[axis] for v in points)<=-.48 and max(v[axis] for v in points)>=.48
    bpy.ops.export_scene.gltf(
        filepath=str(file),export_format="GLB",use_selection=True,
        export_yup=True,export_animations=False,export_cameras=False,
        export_lights=False,export_normals=True,export_texcoords=False)
    assert file.stat().st_size<102400
    print(f"BRIDGE_BLENDER_PASS {name}: {len(obj.data.polygons)} triangles, {file.stat().st_size} bytes")
