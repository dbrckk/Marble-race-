shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Biome-coded world terrain: rolling side terrain and depth ridges share this
// shader. Balanced/Ultra sample the existing PBR packs (triplanar albedo/ORM,
// dominant-axis relief) plus the biome detail mask and studio env; Economy
// returns the exact previous flat color / roughness / metallic without any
// texture sample.
uniform vec4 terrain_color : source_color = vec4(0.28, 0.49, 0.39, 1.0);
uniform vec4 fallback_color : source_color = vec4(0.19, 0.33, 0.27, 1.0);
uniform float fallback_roughness = 0.75;
uniform float fallback_metallic = 0.0;
uniform int terrain_style = 0;
uniform sampler2D surface_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_orm : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_macro : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_mask : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D env_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float visual_quality = 0.0;
uniform float env_strength = 0.0;
uniform float macro_strength = 0.0;
uniform float normal_strength = 0.85;
uniform float texture_scale = 1.55;
uniform float terrain_metallic = 0.0;
varying vec3 local_pos;
varying vec3 local_normal;

const float TRIPLANAR_SHARPNESS = 6.0;

void vertex() {
    local_pos = VERTEX;
    local_normal = NORMAL;
}

void fragment() {
    if (visual_quality < 0.5) {
        ALBEDO = fallback_color.rgb;
        ROUGHNESS = fallback_roughness;
        METALLIC = fallback_metallic;
        SPECULAR = 0.5;
    } else {
        vec3 on = abs(normalize(local_normal));
        vec3 p = local_pos * texture_scale;
        vec3 dpdx = dFdx(p);
        vec3 dpdy = dFdy(p);
        vec3 w = pow(on, vec3(TRIPLANAR_SHARPNESS));
        w /= max(w.x + w.y + w.z, 1e-4);

        vec4 a = w.z * textureGrad(surface_albedo, p.xy, dpdx.xy, dpdy.xy)
            + w.y * textureGrad(surface_albedo, p.xz, dpdx.xz, dpdy.xz)
            + w.x * textureGrad(surface_albedo, p.zy, dpdx.zy, dpdy.zy);
        vec3 orm = w.z * textureGrad(surface_orm, p.xy, dpdx.xy, dpdy.xy).rgb
            + w.y * textureGrad(surface_orm, p.xz, dpdx.xz, dpdy.xz).rgb
            + w.x * textureGrad(surface_orm, p.zy, dpdx.zy, dpdy.zy).rgb;
        vec3 albedo = terrain_color.rgb * a.rgb;

        // Dominant-axis coordinates for macro breakup, detail mask and relief.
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
        float macro = (textureGrad(surface_macro, muv * 0.55, mdx * 0.55, mdy * 0.55).r - 0.5) * 2.0;
        vec3 detail = textureGrad(detail_mask, muv * 1.6, mdx * 1.6, mdy * 1.6).rgb;
        albedo *= 1.0 + macro * macro_strength;

        float rough_shift = 0.0;
        if (terrain_style == 0) {
            float fibre = detail.r - 0.5;
            float pores = smoothstep(0.35, 0.90, detail.g);
            albedo *= 1.0 + fibre * 0.18 + (detail.b - 0.5) * 0.12;
            rough_shift += fibre * 0.08 + pores * 0.12;
        } else if (terrain_style == 1) {
            float cracks = detail.r;
            float frost = detail.g;
            albedo *= 1.0 + (detail.b - 0.5) * 0.16;
            albedo = mix(albedo, albedo * 1.16 + vec3(0.04, 0.07, 0.09), frost * 0.32 + cracks * 0.18);
            rough_shift += frost * 0.10 - cracks * 0.05;
        } else {
            float streak = (detail.r - 0.5) * 2.0;
            float oxide = smoothstep(0.55, 0.80, detail.g);
            float pits = smoothstep(0.80, 0.96, detail.b);
            albedo *= 1.0 + streak * 0.12;
            albedo = mix(albedo, albedo * vec3(1.16, 0.84, 0.72), oxide * 0.22);
            rough_shift += streak * 0.06 + oxide * 0.12 + pits * 0.16;
        }
        ALBEDO = clamp(albedo, vec3(0.0), vec3(1.0));

        float rough = clamp(orm.g * 0.88 + rough_shift, 0.18, 0.96);
        ROUGHNESS = terrain_style == 1 ? clamp(rough * 0.82, 0.18, 0.75) : rough;
        METALLIC = terrain_metallic;
        SPECULAR = 0.5;
        AO = mix(1.0, orm.r, 0.85);

        float fade = 1.0 - smoothstep(30.0, 70.0, length(VERTEX));
        vec3 nrm = textureGrad(surface_normal, muv, mdx, mdy).rgb;
        NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), nrm, 0.35 + 0.65 * fade);
        NORMAL_MAP_DEPTH = normal_strength;

        if (env_strength > 0.0001) {
            vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
            vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
            vec3 rdir = reflect(-wv, wn);
            vec2 euv = vec2(atan(rdir.z, rdir.x) * 0.15915494 + 0.5,
                acos(clamp(rdir.y, -1.0, 1.0)) * 0.31830989);
            vec3 env = textureLod(env_map, euv, clamp(ROUGHNESS * 4.0, 0.0, 4.0)).rgb;
            float fres = pow(1.0 - clamp(dot(wn, wv), 0.0, 1.0), 4.0);
            EMISSION += env * env_strength * (0.05 + 0.30 * fres);
        }
    }
}
