shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Painted safety rails: vertex-coloured enamel with a clearcoat, lacquer
// micro-detail and Fresnel studio reflections. Economy stays on the flat
// vertex colour path (no micro sample, no clearcoat, no env tap).
uniform sampler2D micro_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D micro_texture : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D env_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float base_roughness = 0.54;
uniform float base_metallic = 0.12;
uniform float visual_quality = 0.0;
uniform float env_strength = 0.0;
varying vec3 local_p;
varying vec3 local_n;
varying vec4 paint;

vec3 decode_srgb(vec3 c) {
    // Exact sRGB -> linear decode (the spatial shader language has no
    // srgb_to_linear built-in; keeps the old vertex_color_is_srgb palette).
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
    local_p = VERTEX;
    local_n = NORMAL;
    paint = vec4(decode_srgb(COLOR.rgb), COLOR.a);
}

void fragment() {
    // Same dominant-axis projection as the lacquer shader: one continuous
    // coordinate across bevels, filtered gradients to avoid shimmer.
    vec3 n = abs(normalize(local_n));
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
    vec2 grain = vec2(6.0);
    vec3 footprint = abs(px) + abs(py);
    float detail = 1.0 - smoothstep(0.06, 0.26, max(footprint.x, max(footprint.y, footprint.z)));

    vec3 albedo = paint.rgb;
    float roughness = base_roughness;
    float specular = 0.5;
    float clearcoat = 0.0;
    if (visual_quality > 0.5) {
        specular = 0.86;
        clearcoat = 0.58;
        if (detail > 0.01) {
            vec3 micro = textureGrad(micro_texture, uv * grain, dx * grain, dy * grain).rgb;
            vec3 micro_n = textureGrad(micro_normal, uv * grain, dx * grain, dy * grain).rgb;
            albedo *= 0.96 + (micro.r - 0.5) * 0.12;
            roughness += (micro.b - 0.5) * 0.10;
            float micro_slope = (abs(micro_n.r - 0.5) + abs(micro_n.g - 0.5)) * 2.0;
            roughness += micro_slope * 0.10;
        }
        float facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
        float edge = 1.0 - facing;
        albedo = mix(albedo, albedo * 1.12 + vec3(0.012), edge * edge * 0.28);
    }
    ALBEDO = clamp(albedo, vec3(0.0), vec3(1.0));
    ROUGHNESS = clamp(roughness, 0.12, 0.72);
    METALLIC = base_metallic;
    SPECULAR = specular;
    CLEARCOAT = clearcoat;
    if (env_strength > 0.0001) {
        // Equirect studio reflection, roughness-blurred by mip level and
        // weighted by Fresnel; only sampled on Balanced/Ultra because
        // Economy keeps env_strength at zero.
        vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
        vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
        vec3 rdir = reflect(-wv, wn);
        vec2 euv = vec2(atan(rdir.z, rdir.x) * 0.15915494 + 0.5,
            acos(clamp(rdir.y, -1.0, 1.0)) * 0.31830989);
        vec3 env = textureLod(env_map, euv, clamp(ROUGHNESS * 6.0, 0.0, 6.0)).rgb;
        float fres = pow(1.0 - clamp(dot(wn, wv), 0.0, 1.0), 4.0);
        EMISSION += env * env_strength * (0.10 + 0.55 * fres);
    }
}
