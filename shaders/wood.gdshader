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
    ALBEDO = clamp(albedo, vec3(0.0), vec3(1.0));

    float rough = orm.g;
    if (surface_finish == 1) {
        ROUGHNESS = clamp(rough, 0.18, 0.55);
        SPECULAR = 0.52;
        METALLIC = clamp(orm.b, 0.0, 0.25);
        CLEARCOAT = 0.34 + (1.0 - rough) * 0.24;
    } else if (surface_finish == 2) {
        ROUGHNESS = clamp(rough, 0.26, 0.62);
        SPECULAR = 0.46;
        METALLIC = clamp(orm.b, 0.0, 0.92);
    } else {
        ROUGHNESS = clamp(rough, 0.48, 0.92);
        SPECULAR = 0.20;
        METALLIC = clamp(orm.b, 0.0, 0.05);
    }
    AO = mix(1.0, orm.r, ao_strength * (lit_tier ? 1.0 : 0.0));

    NORMAL_MAP = vec3(0.5, 0.5, 1.0);
    NORMAL_MAP_DEPTH = 0.0;
    if (lit_tier) {
        // Dominant-axis tangent-space relief; gradients are continuous across axes.
        vec2 nuv;
        vec2 ndx;
        vec2 ndy;
        if (on.y > on.x && on.y > on.z) {
            nuv = p.xz; ndx = dpdx.xz; ndy = dpdy.xz;
        } else if (on.x > on.z) {
            nuv = p.zy; ndx = dpdx.zy; ndy = dpdy.zy;
        } else {
            nuv = p.xy; ndx = dpdx.xy; ndy = dpdy.xy;
        }
        float fade = 1.0 - smoothstep(22.0, 46.0, length(VERTEX));
        vec3 nrm = textureGrad(surface_normal, nuv, ndx, ndy).rgb;
        NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), nrm, 0.35 + 0.65 * fade);
        NORMAL_MAP_DEPTH = normal_strength;
    }
}
