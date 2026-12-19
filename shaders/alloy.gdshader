shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Forge brushed alloy: cool neutral steel built from scan luminance, a
// dominant-axis brush/oxide/pitting map, thermal oxide patches and a studio
// reflection smeared along longitude. Balanced/Ultra only; Economy samples a
// single albedo tap and keeps the authored roughness.
uniform vec4 alloy_color : source_color = vec4(0.58, 0.63, 0.70, 1.0);
uniform vec4 oxide_color : source_color = vec4(0.48, 0.39, 0.43, 1.0);
uniform int surface_finish = 2;
uniform sampler2D surface_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_orm : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_macro : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D brush_map : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D env_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float grain_offset = 0.0;
uniform float visual_quality = 1.0;
uniform float normal_strength = 1.0;
uniform float macro_strength = 0.14;
uniform float env_strength = 0.0;
uniform sampler2D micro_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float micro_strength = 0.0;
varying vec3 local_pos;
varying vec3 local_normal;

void vertex() {
    local_pos = VERTEX;
    local_normal = NORMAL;
}

void fragment() {
    vec3 on = abs(normalize(local_normal));
    vec3 p = local_pos * 0.42 + vec3(grain_offset, grain_offset * 0.4, grain_offset);
    vec3 dpdx = dFdx(p);
    vec3 dpdy = dFdy(p);
    bool lit_tier = visual_quality > 0.5;

    vec2 uv;
    vec2 du;
    vec2 dv;
    if (on.y > on.x && on.y > on.z) {
        uv = p.xz; du = dpdx.xz; dv = dpdy.xz;
    } else if (on.x > on.z) {
        uv = p.zy; du = dpdx.zy; dv = dpdy.zy;
    } else {
        uv = p.xy; du = dpdx.xy; dv = dpdy.xy;
    }

    vec4 a = textureGrad(surface_albedo, uv, du, dv);
    float steel_luma = dot(a.rgb, vec3(0.2126, 0.7152, 0.0722));
    vec3 albedo = alloy_color.rgb * (0.82 + 0.36 * steel_luma);
    vec3 orm = vec3(1.0, a.a, 0.0);
    vec3 bm = vec3(0.5, 0.5, 0.0);
    vec3 micro_n = vec3(0.5, 0.5, 1.0);
    float micro_slope = 0.0;
    if (lit_tier) {
        orm = textureGrad(surface_orm, uv, du, dv).rgb;
        bm = textureGrad(brush_map, uv * 1.35, du * 1.35, dv * 1.35).rgb;
        if (micro_strength > 0.0001) {
            micro_n = textureGrad(micro_normal, uv * 4.5, du * 4.5, dv * 4.5).rgb;
            micro_slope = (abs(micro_n.r - 0.5) + abs(micro_n.g - 0.5)) * 2.0;
        }
    }
    float streak = (bm.r - 0.5) * 2.0;
    float oxide = smoothstep(0.55, 0.80, bm.g);
    float pits = smoothstep(0.80, 0.96, bm.b);
    if (lit_tier) {
        float macro = (textureGrad(surface_macro, uv * 0.42, du * 0.42, dv * 0.42).r - 0.5) * 2.0;
        albedo *= 1.0 + macro * macro_strength;
        albedo *= 1.0 + streak * 0.10 + streak * streak * 0.04;
        albedo = mix(albedo, albedo * 0.62 + oxide_color.rgb * 0.46, oxide * 0.40);
        albedo *= 1.0 - pits * 0.16;
    }
    ALBEDO = clamp(albedo, vec3(0.0), vec3(1.0));

    ROUGHNESS = lit_tier ? clamp(orm.g * 0.84 + streak * 0.10 + oxide * 0.10 + pits * 0.18 + micro_slope * 0.16 * micro_strength, 0.18, 0.62)
        : clamp(a.a, 0.22, 0.60);
    SPECULAR = 0.62;
    METALLIC = lit_tier ? clamp(orm.b * 0.75, 0.0, 0.68) : 0.42;
    AO = mix(1.0, orm.r, lit_tier ? 0.90 : 0.0);

    NORMAL_MAP = vec3(0.5, 0.5, 1.0);
    NORMAL_MAP_DEPTH = 0.0;
    if (lit_tier) {
        float fade = 1.0 - smoothstep(22.0, 46.0, length(VERTEX));
        vec3 nrm = textureGrad(surface_normal, uv, du, dv).rgb;
        NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), nrm, 0.35 + 0.65 * fade);
        NORMAL_MAP_DEPTH = normal_strength * (0.55 - pits * 0.25);
        if (micro_strength > 0.0001) {
            vec3 b = NORMAL_MAP * 2.0 - 1.0;
            vec3 m = (micro_n * 2.0 - 1.0) * micro_strength;
            NORMAL_MAP = normalize(vec3(b.xy + m.xy, b.z)) * 0.5 + 0.5;
        }
    }

    vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
    vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
    float facing = clamp(dot(wn, wv), 0.0, 1.0);
    if (env_strength > 0.0001) {
        vec3 rdir = reflect(-wv, wn);
        vec2 euv = vec2(atan(rdir.z, rdir.x) * 0.15915494 + 0.5,
            acos(clamp(rdir.y, -1.0, 1.0)) * 0.31830989);
        float lod = clamp(ROUGHNESS * 6.0, 1.0, 6.0);
        vec3 env = textureLod(env_map, euv, lod).rgb;
        if (lit_tier) {
            // Two longitude taps smear the softbox along the brush axis.
            float smear = 0.035;
            vec3 side = 0.5 * (textureLod(env_map, vec2(euv.x + smear, euv.y), lod + 0.5).rgb
                + textureLod(env_map, vec2(euv.x - smear, euv.y), lod + 0.5).rgb);
            env = mix(env, side, 0.55 + streak * 0.15);
        }
        env *= vec3(0.72, 0.84, 1.04);
        float fres = pow(1.0 - facing, 4.0);
        EMISSION += env * (env_strength * 2.0) * (0.22 + 0.50 * fres);
    }
}
