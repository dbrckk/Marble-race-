"""Bake the original Woodworks quarter-sawn timber finish with Blender Cycles.

R = linear pigment; G/B = signed tangent normal X/Y packed into [0,1].
The node field is periodic in both UV directions. A wrap-aware derivative
from the actual baked height channel keeps the packed relief seamless.
"""
from array import array
from pathlib import Path
import math
import struct
import sys
import zlib
import bpy

SIZE = 512
TAU = math.tau


def make_field(material):
    graph = material.node_tree
    nodes = graph.nodes
    nodes.clear()
    link = graph.links.new
    def set_socket(socket, value):
        if isinstance(value, bpy.types.NodeSocket):
            link(value,socket)
        else:
            socket.default_value=value
    def op(name, a, b=0.0):
        node=nodes.new("ShaderNodeMath"); node.operation=name
        set_socket(node.inputs[0],a)
        set_socket(node.inputs[1],b)
        return node.outputs[0]
    def mul(a,b): return op("MULTIPLY",a,b)
    def add(a,b): return op("ADD",a,b)
    uv=nodes.new("ShaderNodeUVMap")
    uv.uv_map="UVMap"
    split=nodes.new("ShaderNodeSeparateXYZ"); link(uv.outputs["UV"],split.inputs[0])
    u,v=split.outputs[0],split.outputs[1]
    loop_u,loop_v=mul(u,TAU),mul(v,TAU)
    cu,su=op("COSINE",loop_u),op("SINE",loop_u)
    cv,sv=op("COSINE",loop_v),op("SINE",loop_v)
    def grain(scale, ratio, detail, roughness, phase):
        torus=nodes.new("ShaderNodeCombineXYZ")
        link(add(cu,phase),torus.inputs[0])
        link(su,torus.inputs[1])
        link(mul(cv,ratio),torus.inputs[2])
        field=nodes.new("ShaderNodeTexNoise")
        field.noise_dimensions="4D"
        field.inputs["Scale"].default_value=scale
        field.inputs["Detail"].default_value=detail
        field.inputs["Roughness"].default_value=roughness
        link(torus.outputs[0],field.inputs["Vector"])
        link(mul(sv,ratio),field.inputs["W"])
        return field.outputs["Fac"]
    base=grain(2.6,.38,2.1,.55,.31)
    rays=grain(37.0,.085,2.7,.58,2.13)
    porosity=grain(87.0,.22,1.3,.62,3.54)
    band=op("SINE",mul(add(mul(u,13.0),add(mul(base,.86),mul(rays,.09))),TAU))
    denser=op("POWER",mul(add(band,1.0),.5),4.3)
    pore=op("MAXIMUM",op("SUBTRACT",porosity,.56),0)
    pigment=add(.462,add(mul(base,.142),add(mul(rays,.067),
                add(mul(denser,.105),mul(pore,-.21)))))
    height=add(.40,add(mul(base,.058),add(mul(rays,.102),
               add(mul(denser,.035),mul(pore,-.27)))))
    channels=nodes.new("ShaderNodeCombineColor")
    link(pigment,channels.inputs[0]);link(height,channels.inputs[1]);link(rays,channels.inputs[2])
    emit=nodes.new("ShaderNodeEmission")
    link(channels.outputs[0],emit.inputs["Color"])
    out=nodes.new("ShaderNodeOutputMaterial")
    link(emit.outputs[0],out.inputs["Surface"])
    return graph


def export_png(dest,pixels):
    def item(name,data):
        kind=name.encode()
        return struct.pack(">I",len(data))+kind+data+struct.pack(">I",zlib.crc32(kind+data)&0xffffffff)
    def q(v): return int(round(max(0.0,min(v,1.0))*255.0))
    raster=bytearray()
    for y in range(SIZE-1,-1,-1):
        raster.append(0)
        row=y*SIZE
        west=((y+1)%SIZE)*SIZE
        east=((y-1)%SIZE)*SIZE
        for x in range(SIZE):
            gx=(pixels[(row+(x+1)%SIZE)*4+1]-pixels[(row+(x-1)%SIZE)*4+1])*1.9
            gy=(pixels[(east+x)*4+1]-pixels[(west+x)*4+1])*1.9
            denom=math.sqrt(1.0+gx*gx+gy*gy)
            raster.extend([q(pixels[(row+x)*4]),q(0.5-0.5*gx/denom),q(0.5-0.5*gy/denom)])
    content=bytes.fromhex("89504e470d0a1a0a")
    content+=item("IHDR",struct.pack(">IIBBBBB",SIZE,SIZE,8,2,0,0,0))
    content+=item("IDAT",zlib.compress(raster,9))+item("IEND",b"")
    dest.write_bytes(content)


def main():
    args=sys.argv[sys.argv.index("--")+1:] if "--" in sys.argv else []
    default=Path(__file__).resolve().parents[2]/"assets"/"textures"/"woodworks_deck_baked.png"
    dest=Path(args[0]).resolve() if args else default
    dest.parent.mkdir(parents=True,exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.mesh.primitive_plane_add()
    obj=bpy.context.object
    material=bpy.data.materials.new("Woodworks quarter-sawn lacquer")
    material.use_nodes=True; obj.data.materials.append(material)
    graph=make_field(material)
    image=bpy.data.images.new("Deck field",width=SIZE,height=SIZE,float_buffer=True,alpha=False)
    image.colorspace_settings.name="Non-Color"
    target=graph.nodes.new("ShaderNodeTexImage");target.image=image
    graph.nodes.active=target
    scene=bpy.context.scene
    scene.render.engine="CYCLES"
    scene.cycles.samples=1
    scene.cycles.use_denoising=False
    scene.render.bake.margin=0
    bpy.ops.object.bake(type="EMIT")
    pixels=array("f",[0])*len(image.pixels)
    image.pixels.foreach_get(pixels)
    export_png(dest,pixels)
    mean=sum(pixels[::4])/(SIZE*SIZE)
    assert 0.53<mean<0.66 and dest.stat().st_size>10000,(mean,dest.stat().st_size)
    print(f"WOODWORKS_CYCLES_BAKE_PASS {SIZE}x{SIZE} mean={mean:.3f} {dest.stat().st_size} bytes")


if __name__=="__main__":
    main()
