shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Authored PBR surfaces: surface_albedo = RGB toned albedo + A roughness (sRGB),
// surface_normal = OpenGL tangent-space normal, surface_orm = R AO / G roughness
// / B metallic (linear), surface_macro = tileable 512px breakup noise (linear).
// Albedo, ORM and macro use triplanar projection; relief uses the dominant axis
// with gradients captured before branching so no seam or gap can appear.
uniform vec4 timber_color : source_color = vec4(0.75, 0.53, 0.33, 1);
uniform sampler2D surface_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_orm : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_macro : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float grain_offset = 0.0;
uniform int surface_finish = 0;            // 0 timber, 1 frost lacquer, 2 brushed alloy
uniform float visual_quality = 1.0;        // 0 Economy, 1 Balanced, 2 Ultra
uniform float normal_strength = 0.9;
uniform float macro_strength = 0.14;
uniform float ao_strength = 1.0;
uniform sampler2D env_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float env_strength : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D micro_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D wood_detail : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float micro_strength = 0.0;
uniform float detail_strength = 0.0;
varying vec3 local_pos;
varying vec3 local_normal;

const float TRIPLANAR_SHARPNESS = 6.0;

void vertex() {
    local_pos = VERTEX;
    local_normal = NORMAL;
}

void fragment() {
    vec3 on = abs(normalize(local_normal));
    float scale = surface_finish == 1 ? 0.18 : (surface_finish == 2 ? 0.42 : 0.30);
    vec3 p = local_pos * scale + vec3(grain_offset, grain_offset * 0.4, grain_offset);
    vec3 dpdx = dFdx(p);
    vec3 dpdy = dFdy(p);
    vec3 w = pow(on, vec3(TRIPLANAR_SHARPNESS));
    w /= max(w.x + w.y + w.z, 1e-4);
    bool lit_tier = visual_quality > 0.5;

    // Dominant-axis coordinates shared by detail overlay, micro-normal and relief.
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

    // Albedo (sRGB sample decoded by source_color, then tinted).
    vec4 a = w.z * textureGrad(surface_albedo, p.xy, dpdx.xy, dpdy.xy)
        + w.y * textureGrad(surface_albedo, p.xz, dpdx.xz, dpdy.xz)
        + w.x * textureGrad(surface_albedo, p.zy, dpdx.zy, dpdy.zy);
    vec3 albedo = timber_color.rgb * a.rgb;

    // ORM: Economy keeps the authored roughness (alpha) and skips ORM/macro.
    vec3 orm = vec3(1.0, a.a, 0.0);
    if (lit_tier) {
        orm = w.z * textureGrad(surface_orm, p.xy, dpdx.xy, dpdy.xy).rgb
            + w.y * textureGrad(surface_orm, p.xz, dpdx.xz, dpdy.xz).rgb
            + w.x * textureGrad(surface_orm, p.zy, dpdx.zy, dpdy.zy).rgb;
        if (macro_strength > 0.0001) {
            vec3 mp = local_pos * 0.085 + vec3(grain_offset * 0.7 + 0.37);
            vec3 mdx = dFdx(mp);
            vec3 mdy = dFdy(mp);
            float m = w.z * textureGrad(surface_macro, mp.xy, mdx.xy, mdy.xy).r
                + w.y * textureGrad(surface_macro, mp.xz, mdx.xz, mdy.xz).r
                + w.x * textureGrad(surface_macro, mp.zy, mdx.zy, mdy.zy).r;
            float breakup = (m - 0.5) * 2.0;
            albedo *= 1.0 + breakup * macro_strength;
            orm.g = clamp(orm.g + breakup * 0.08, 0.0, 1.0);
        }
    }
    vec3 micro_n = vec3(0.5, 0.5, 1.0);
    if (lit_tier && (detail_strength > 0.0001 || micro_strength > 0.0001)) {
        if (detail_strength > 0.0001) {
            // Secondary tile at a higher frequency: fibres, pores as grime and
            // scuff patches break up the photo texture repetition.
            vec3 det = textureGrad(wood_detail, muv * 3.8, mdx * 3.8, mdy * 3.8).rgb;
            float fibre = det.r - 0.5;
            float pores = smoothstep(0.35, 0.90, det.g);
            float wear = det.b;
            albedo *= 1.0 + fibre * 0.22 * detail_strength + (wear - 0.5) * 0.12 * detail_strength;
            albedo = mix(albedo, albedo * 0.55 + vec3(0.055, 0.038, 0.026), pores * 0.55 * detail_strength);
            if (surface_finish != 2) {
                orm.g = clamp(orm.g + fibre * 0.16 * detail_strength + pores * 0.18 * detail_strength
                    + (0.5 - wear) * 0.06, 0.0, 1.0);
            }
        }
        if (micro_strength > 0.0001) {
            micro_n = textureGrad(micro_normal, muv * 4.6, mdx * 4.6, mdy * 4.6).rgb;
            float micro_slope = (abs(micro_n.r - 0.5) + abs(micro_n.g - 0.5)) * 2.0;
            orm.g = clamp(orm.g + micro_slope * 0.20 * micro_strength, 0.0, 1.0);
        }
    }
    if (surface_finish == 2) {
        // Forge road: pull the warm ember tint toward neutral brushed steel so
        // the alloy finish reads metallic instead of chestnut timber.
        float steel_luma = dot(albedo, vec3(0.2126, 0.7152, 0.0722));
        // Brushed alloy: clean neutral steel with subtle luma streaks from the scan.
        albedo = vec3(0.58, 0.63, 0.70) * (0.82 + 0.36 * steel_luma);
    }
    ALBEDO = clamp(albedo, vec3(0.0), vec3(1.0));

    float rough = orm.g;
    if (surface_finish == 1) {
        ROUGHNESS = clamp(rough, 0.18, 0.55);
        SPECULAR = 0.52;
        METALLIC = clamp(orm.b, 0.0, 0.25);
        CLEARCOAT = 0.34 + (1.0 - rough) * 0.24;
    } else if (surface_finish == 2) {
        ROUGHNESS = clamp(rough * 0.86, 0.22, 0.52);
        SPECULAR = 0.62;
        // Studio-only IBL: a true alloy response, capped so it never crushes.
        METALLIC = clamp(orm.b * 0.75, 0.0, 0.68);
    } else {
        ROUGHNESS = clamp(rough, 0.48, 0.92);
        SPECULAR = 0.20;
        METALLIC = clamp(orm.b, 0.0, 0.05);
    }
    AO = mix(1.0, orm.r, ao_strength * (lit_tier ? 1.0 : 0.0));

    NORMAL_MAP = vec3(0.5, 0.5, 1.0);
    NORMAL_MAP_DEPTH = 0.0;
    if (lit_tier) {
        float fade = 1.0 - smoothstep(22.0, 46.0, length(VERTEX));
        vec3 nrm = textureGrad(surface_normal, muv, mdx, mdy).rgb;
        vec3 nb = mix(vec3(0.5, 0.5, 1.0), nrm, 0.35 + 0.65 * fade);
        if (micro_strength > 0.0001) {
            // Whiteout-style compositing of the shared micro-normal over the scan.
            vec3 b = nb * 2.0 - 1.0;
            vec3 m = (micro_n * 2.0 - 1.0) * micro_strength;
            nb = normalize(vec3(b.xy + m.xy, b.z)) * 0.5 + 0.5;
        }
        NORMAL_MAP = nb;
        NORMAL_MAP_DEPTH = surface_finish == 2 ? normal_strength * 0.55 : normal_strength;
    }
    if (surface_finish == 2 && env_strength > 0.0001) {
        // Brushed alloy catches the studio softboxes like the lacquer does.
        vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
        vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
        vec3 rdir = reflect(-wv, wn);
        vec2 euv = vec2(atan(rdir.z, rdir.x) * 0.15915494 + 0.5,
            acos(clamp(rdir.y, -1.0, 1.0)) * 0.31830989);
        vec3 env = textureLod(env_map, euv, clamp(ROUGHNESS * 6.0, 1.0, 6.0)).rgb;
        env *= vec3(0.72, 0.84, 1.04); // cool studio steel under the warm forge key
        float fres = pow(1.0 - clamp(dot(wn, wv), 0.0, 1.0), 4.0);
        EMISSION += env * (env_strength * 2.0) * (0.22 + 0.50 * fres);
    }
}
