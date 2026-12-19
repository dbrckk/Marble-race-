shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 pigment : source_color = vec4(0.85,0.46,0.32,1.0);
uniform sampler2D micro_texture : repeat_enable, filter_linear_mipmap_anisotropic;
uniform float polish = 0.68;
uniform float visual_quality = 1.0;
uniform float metal_finish = 0.045;
uniform int surface_style = 0;
uniform sampler2D micro_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float normal_strength = 0.6;
uniform sampler2D env_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float env_strength : hint_range(0.0, 1.5) = 0.0;
varying vec3 local_p;
varying vec3 local_normal;

void vertex() {
    local_p = VERTEX;
    local_normal = NORMAL;
}

void fragment() {
    // One filtered sample on the dominant local face; vertical sides no
    // longer compress the paint grain into a thin horizontal strip.
    vec3 n = abs(normalize(local_normal));
    // Take derivatives of the continuous 3D coordinates before choosing
    // a projection: bevels must not sample a discontinuous UV gradient.
    vec3 px = dFdx(local_p);
    vec3 py = dFdy(local_p);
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
    // Fine isotropic enamel, frost crystals, or lengthwise brushed alloy.
    vec2 grain = vec2(5.0);
    if (surface_style == 1) {
        grain = vec2(6.5,6.5);
    } else if (surface_style == 2) {
        grain = vec2(10.0,2.4);
    }
    // Fade unresolved micro-detail instead of shimmering in motion.
    vec3 footprint = abs(px)+abs(py);
    float detail = 1.0 - smoothstep(0.08,0.28,max(footprint.x,max(footprint.y,footprint.z)));
    vec3 micro = vec3(0.5);
    float flecks = 0.0;
    if (visual_quality > 0.5 && detail > 0.01) {
        vec3 sample_paint = textureGrad(micro_texture,uv*grain,dx*grain,dy*grain).rgb;
        micro = mix(micro,sample_paint,detail);
        float fleck_strength = surface_style == 1 ? 0.09 : (surface_style == 2 ? 0.035 : 0.055);
        flecks = smoothstep(0.88,0.98,sample_paint.g)*fleck_strength*detail;
    }
    float fibers = (micro.r-0.5)*0.085;
    float facing = clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
    float edge = 1.0-facing;
    float polish_edge = edge*edge*edge;

    vec3 paint = pigment.rgb*(0.96+fibers)+vec3(flecks);
    paint = mix(paint,paint*1.16+vec3(0.012),polish_edge*0.31);
    ALBEDO = clamp(paint,vec3(0.0),vec3(1.0));
    // Preserve a broad highlight at unresolved distances. Tiny polished
    // facets otherwise alias into bright points on low-resolution phones.
    float variance = (1.0-detail)*0.035;
    float finish_variation = surface_style == 2 ? 0.065 : 0.084;
    ROUGHNESS = clamp(0.43-polish*0.24+(micro.b-0.5)*finish_variation+variance,0.14,0.52);
    if (env_strength > 0.0001) {
        // Studio reflection: equirect lookup around the reflected view
        // direction, roughness-blurred by mip level, Fresnel-weighted.
        vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
        vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
        vec3 rdir = reflect(-wv, wn);
        vec2 euv = vec2(atan(rdir.z, rdir.x) * 0.15915494 + 0.5,
            acos(clamp(rdir.y, -1.0, 1.0)) * 0.31830989);
        vec3 env = textureLod(env_map, euv, clamp(ROUGHNESS * 6.0, 0.0, 6.0)).rgb;
        float fres = pow(1.0 - clamp(dot(wn, wv), 0.0, 1.0), 4.0);
        EMISSION += env * env_strength * (0.10 + 0.55 * fres);
    }
    METALLIC = metal_finish;
    SPECULAR = 0.86;
    CLEARCOAT = polish;
    // Enamel orange-peel + soft scuff relief: one triplanar normal tap on the
    // same projected coordinates as the micro albedo. Faded with the texture
    // footprint and skipped in Economy so toy-paint highlights break up into
    // glossy glints instead of flat plastic bands.
    NORMAL_MAP = vec3(0.5,0.5,1.0);
    NORMAL_MAP_DEPTH = 0.0;
    if (visual_quality > 0.5 && detail > 0.01) {
        NORMAL_MAP = mix(vec3(0.5,0.5,1.0),
            textureGrad(micro_normal,uv*grain,dx*grain,dy*grain).rgb,detail);
        NORMAL_MAP_DEPTH = normal_strength;
    }
}
