shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Painted world props: authored spires / accent forms, near foreground
// silhouettes and skyline landmarks keep their vertex palette and per-instance
// tint. Balanced/Ultra add lacquer micro-detail, clearcoat and studio Fresnel
// reflections; Economy keeps the exact old flat roughness, metallic and
// emission without sampling a texture.
uniform sampler2D micro_texture : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D micro_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D env_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float fallback_roughness = 0.82;
uniform float fallback_metallic = 0.0;
uniform float fallback_clearcoat = 0.0;
uniform vec4 emission_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float emission_energy = 0.0;
uniform vec4 base_tint : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float base_tint_mode = 0.0;
uniform float visual_quality = 0.0;
uniform float env_strength = 0.0;
uniform float detail_strength = 0.0;
varying vec3 local_p;
varying vec3 local_n;
varying vec4 paint;

vec3 decode_srgb(vec3 c) {
    // Exact sRGB -> linear decode (the spatial shader language has no
    // srgb_to_linear builtin; matches the old vertex_color_is_srgb palette).
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

void vertex() {
    local_p = VERTEX;
    local_n = NORMAL;
    paint = vec4(decode_srgb(COLOR.rgb), COLOR.a);
}

void fragment() {
    vec3 painted = paint.rgb;
    if (base_tint_mode > 1.5) {
        painted = base_tint.rgb * paint.rgb;
    } else if (base_tint_mode > 0.5) {
        painted = base_tint.rgb;
    }
    ALBEDO = painted;
    ROUGHNESS = fallback_roughness;
    METALLIC = fallback_metallic;
    SPECULAR = 0.5;
    CLEARCOAT = fallback_clearcoat;
    EMISSION = emission_color.rgb * emission_energy;
    if (visual_quality > 0.5) {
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
        vec2 grain = vec2(5.0);
        vec3 footprint = abs(px) + abs(py);
        float detail = 1.0 - smoothstep(0.06, 0.26, max(footprint.x, max(footprint.y, footprint.z)));
        vec3 micro = vec3(0.5);
        vec3 micro_n = vec3(0.5, 0.5, 1.0);
        if (detail_strength > 0.0001 && detail > 0.01) {
            micro = textureGrad(micro_texture, uv * grain, dx * grain, dy * grain).rgb;
            micro_n = textureGrad(micro_normal, uv * grain, dx * grain, dy * grain).rgb;
        }
        vec3 albedo = painted * (0.95 + (micro.r - 0.5) * 0.14 * detail_strength);
        float edge = 1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
        albedo = mix(albedo, albedo * 1.10 + vec3(0.012), edge * edge * 0.24);
        ALBEDO = clamp(albedo, vec3(0.0), vec3(1.0));

        float micro_slope = (abs(micro_n.r - 0.5) + abs(micro_n.g - 0.5)) * 2.0;
        ROUGHNESS = clamp(fallback_roughness + (micro.b - 0.5) * 0.12 * detail_strength
            + micro_slope * 0.08 * detail_strength, 0.10, 0.95);
        METALLIC = fallback_metallic;
        SPECULAR = 0.86;
        CLEARCOAT = 0.48;

        if (env_strength > 0.0001) {
            vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
            vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
            vec3 rdir = reflect(-wv, wn);
            vec2 euv = vec2(atan(rdir.z, rdir.x) * 0.15915494 + 0.5,
                acos(clamp(rdir.y, -1.0, 1.0)) * 0.31830989);
            vec3 env = textureLod(env_map, euv, clamp(ROUGHNESS * 4.0, 0.0, 4.0)).rgb;
            float fres = pow(1.0 - clamp(dot(wn, wv), 0.0, 1.0), 4.0);
            EMISSION += env * env_strength * (0.08 + 0.42 * fres);
        }
    }
}
