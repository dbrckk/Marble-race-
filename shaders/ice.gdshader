shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Glacier ice: triplanar frozen albedo + ORM/normal, one dominant-axis
// material mask (R cracks, G frost, B cells), clear-vs-frost roughness split,
// cold back-scatter rim and studio reflections. Economy only pays the triplanar
// albedo; every ORM/mask/normal/env fetch is gated by visual_quality > 0.5.
uniform vec4 ice_tint : source_color = vec4(0.72, 0.86, 0.95, 1.0);
uniform int surface_finish = 1;
uniform sampler2D surface_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_orm : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_macro : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ice_mask : hint_default_black, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D env_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grain_offset = 0.0;
uniform float visual_quality = 1.0;
uniform float normal_strength = 1.5;
uniform float macro_strength = 0.14;
uniform float env_strength = 0.0;
uniform float crack_strength = 0.55;
uniform sampler2D micro_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float micro_strength = 0.0;
varying vec3 local_pos;
varying vec3 local_normal;

const float TRIPLANAR_SHARPNESS = 6.0;

void vertex() {
    local_pos = VERTEX;
    local_normal = NORMAL;
}

void fragment() {
    vec3 on = abs(normalize(local_normal));
    vec3 p = local_pos * 0.18 + vec3(grain_offset, grain_offset * 0.4, grain_offset);
    vec3 dpdx = dFdx(p);
    vec3 dpdy = dFdy(p);
    vec3 w = pow(on, vec3(TRIPLANAR_SHARPNESS));
    w /= max(w.x + w.y + w.z, 1e-4);
    bool lit_tier = visual_quality > 0.5;

    vec4 a = w.z * textureGrad(surface_albedo, p.xy, dpdx.xy, dpdy.xy)
        + w.y * textureGrad(surface_albedo, p.xz, dpdx.xz, dpdy.xz)
        + w.x * textureGrad(surface_albedo, p.zy, dpdx.zy, dpdy.zy);
    vec3 albedo = ice_tint.rgb * a.rgb;
    vec3 orm = vec3(1.0, a.a, 0.0);
    float cracks = 0.0;
    float frost = 0.5;

    // Dominant-axis coordinates shared by mask, macro breakup and normal.
    vec2 muv;
    vec2 mdx;
    vec2 mdy;
    if (on.y > on.x && on.y > on.z) {
        muv = p.xz; mdx = dpdx.xz; mdy = dpdy.xz;
    } else if (on.x > on.z) {
        muv = p.zy; mdx = dpdx.zy; mdy = dpdy.zy;
    } else {
        muv = p.xy; mdx = dpdx.xy; mdy = dpdy.xy;
    }

    if (lit_tier) {
        orm = w.z * textureGrad(surface_orm, p.xy, dpdx.xy, dpdy.xy).rgb
            + w.y * textureGrad(surface_orm, p.xz, dpdx.xz, dpdy.xz).rgb
            + w.x * textureGrad(surface_orm, p.zy, dpdx.zy, dpdy.zy).rgb;
        // Material mask: R crack lines, G frost clouds, B large cell variation.
        vec3 mask = textureGrad(ice_mask, muv * 0.9, mdx * 0.9, mdy * 0.9).rgb;
        cracks = mask.r;
        frost = mask.g;
        float cell_breakup = (mask.b - 0.5) * 2.0;
        float macro = (textureGrad(surface_macro, muv * 0.42, mdx * 0.42, mdy * 0.42).r - 0.5) * 2.0;
        albedo *= 1.0 + macro * macro_strength + cell_breakup * 0.06;
        float frosted = smoothstep(0.38, 0.74, frost);
        albedo = mix(albedo, mix(albedo, vec3(0.88, 0.96, 1.0), 0.55), frosted * 0.55);
        albedo = mix(albedo, vec3(0.95, 0.995, 1.0), cracks * crack_strength);
        orm.g = clamp(mix(orm.g, 0.66, frosted * 0.50) + cracks * 0.10, 0.0, 1.0);
    }
    ALBEDO = clamp(albedo, vec3(0.0), vec3(1.0));

    float rough = clamp(orm.g, 0.10, 0.62);
    ROUGHNESS = lit_tier ? rough : clamp(a.a, 0.12, 0.55);
    SPECULAR = 0.58;
    METALLIC = 0.0;
    CLEARCOAT = lit_tier ? clamp(0.58 * (1.0 - rough * 0.65), 0.10, 0.58) : 0.32;
    AO = mix(1.0, orm.r, lit_tier ? 0.90 : 0.0);

    NORMAL_MAP = vec3(0.5, 0.5, 1.0);
    NORMAL_MAP_DEPTH = 0.0;
    if (lit_tier) {
        float fade = 1.0 - smoothstep(22.0, 46.0, length(VERTEX));
        vec3 nrm = textureGrad(surface_normal, muv, mdx, mdy).rgb;
        NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), nrm, 0.35 + 0.65 * fade);
        NORMAL_MAP_DEPTH = normal_strength * (1.0 - cracks * 0.35);
        if (micro_strength > 0.0001) {
            vec3 micro = textureGrad(micro_normal, muv * 4.8, mdx * 4.8, mdy * 4.8).rgb;
            vec3 b = NORMAL_MAP * 2.0 - 1.0;
            vec3 m = (micro * 2.0 - 1.0) * micro_strength;
            NORMAL_MAP = normalize(vec3(b.xy + m.xy, b.z)) * 0.5 + 0.5;
        }
    }

    // Cold translucency at grazing angles: frosted rims glow, clear cores stay crisp.
    vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
    vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
    float facing = clamp(dot(wn, wv), 0.0, 1.0);
    if (lit_tier) {
        float rim = pow(1.0 - facing, 2.6);
        float up_frost = 0.55 + 0.45 * smoothstep(-0.2, 0.8, wn.y);
        EMISSION = vec3(0.42, 0.66, 0.82) * rim * 0.11 * up_frost * (1.0 - 0.35 * frost);
    }
    if (env_strength > 0.0001) {
        vec3 rdir = reflect(-wv, wn);
        vec2 euv = vec2(atan(rdir.z, rdir.x) * 0.15915494 + 0.5,
            acos(clamp(rdir.y, -1.0, 1.0)) * 0.31830989);
        vec3 env = textureLod(env_map, euv, clamp(ROUGHNESS * 5.0, 0.0, 5.0)).rgb;
        float fres = pow(1.0 - facing, 4.0);
        EMISSION += env * env_strength * (0.10 + 0.55 * fres);
    }
}
