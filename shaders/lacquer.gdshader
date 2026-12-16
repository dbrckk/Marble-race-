shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 pigment : source_color = vec4(0.85,0.46,0.32,1.0);
uniform sampler2D micro_texture : repeat_enable, filter_linear_mipmap;
uniform float polish = 0.68;
uniform float visual_quality = 1.0;
uniform float metal_finish = 0.045;
uniform int surface_style = 0;
varying vec3 local_p;
varying vec3 local_normal;

void vertex() {
    local_p = VERTEX;
    local_normal = NORMAL;
}

void fragment() {
    float facing = clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
    float edge = 1.0-facing;
    float grazing = edge*edge*edge;
    float body = 1.0;
    float sheen = 0.0;
    float rough = 0.38-polish*0.19;
    vec3 tint = vec3(1.0,0.83,0.63);
    if (surface_style == 1) {
        rough -= 0.020;
        tint = vec3(0.65,0.85,1.0);
    } else if (surface_style == 2) {
        rough += 0.055;
        tint = vec3(0.98,0.87,0.75);
    }

    // Economy only evaluates the broad coat and its edge; no derivatives
    // or texture access. Balanced/Ultra use the same single lookup as before.
    if (visual_quality > 0.5) {
        vec3 n = abs(normalize(local_normal));
        // Derive continuous 3D coordinates before choosing a dominant face,
        // so the mip footprint doesn't jump over an enamel bevel.
        vec3 px = dFdx(local_p);
        vec3 py = dFdy(local_p);
        vec3 view_dx = dFdx(VERTEX);
        vec3 view_dy = dFdy(VERTEX);
        vec2 uv = local_p.xz;
        vec2 dx = px.xz;
        vec2 dy = py.xz;
        if (n.x > n.y && n.x > n.z) {
            uv = local_p.zy;
            dx = px.zy;
            dy = py.zy;
        } else if (n.z > n.y) {
            uv = local_p.xy;
            dx = px.xy;
            dy = py.xy;
        }
        // Keep the characteristic structure at a resolvable scale.
        // Alloy wears along the cutting direction; frost is isotropic.
        vec2 grain = vec2(0.75);
        vec2 lay = vec2(7.5,4.0);
        float relief = 0.038;
        if (surface_style == 1) {
            grain = vec2(0.62);
            lay = vec2(8.7,-6.8);
            relief = 0.065;
        } else if (surface_style == 2) {
            grain = vec2(2.8,0.44);
            lay = vec2(21.0,1.0);
            relief = 0.078;
        }
        vec3 footprint = abs(px)+abs(py);
        float detail = 1.0-smoothstep(0.05,0.20,max(footprint.x,max(footprint.y,footprint.z)));
        if (detail > 0.01) {
            vec3 micro = textureGrad(micro_texture,uv*grain,dx*grain,dy*grain).rgb;
            float lay_phase = dot(uv,lay)+(micro.r-0.5)*2.1;
            float lay_width = abs(dot(dx,lay))+abs(dot(dy,lay));
            float lay_strength = 1.0-smoothstep(0.24,1.1,lay_width);
            float ridge = sin(lay_phase)*lay_strength;
            float fleck_strength = surface_style == 1 ? 0.16 : (surface_style == 2 ? 0.046 : 0.065);
            sheen = smoothstep(0.63,0.91,micro.g)*fleck_strength*detail;
            body += ((micro.r-0.5)*0.13+ridge*0.055)*detail;
            rough += ((micro.b-0.5)*0.21+ridge*relief)*detail;
            // Tilt the revealed finish locally without another map lookup.
            // Signed UV orientation keeps the brushing consistent on
            // mirrored faces, and the derivative fade protects thin edges.
            float winding = sign(dx.x*dy.y-dx.y*dy.x);
            vec3 tangent = (view_dx*dy.y-view_dy*dx.y)*winding;
            tangent *= inversesqrt(max(dot(tangent,tangent),0.000000000001));
            float relief_slope = cos(lay_phase)*lay_strength*relief*detail;
            NORMAL = normalize(NORMAL+tangent*relief_slope);
        }
        rough += (1.0-detail)*0.040;
    }
    // A wide, tint-retaining grazing reflection rather than a white rim:
    // safety-red and warning-yellow panels stay recognizable through turns.
    vec3 paint = pigment.rgb*(body+grazing*0.13);
    paint += tint*(grazing*0.024+sheen*(0.25+grazing*0.75));
    ALBEDO = clamp(paint,vec3(0.0),vec3(1.0));
    ROUGHNESS = clamp(rough,0.15,0.52);
    METALLIC = metal_finish;
    SPECULAR = 0.80;
    CLEARCOAT = polish;
}
