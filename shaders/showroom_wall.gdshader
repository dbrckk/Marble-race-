shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Showroom architecture: biome-coded walls built from the existing PBR detail
// packs plus one shared material, with a single world-space projection (walls
// only face sideways) and procedural panel seams. Economy keeps the exact flat
// dark-grey wall (#37353a) without sampling a single texture.
uniform vec4 wall_color : source_color = vec4(0.43, 0.29, 0.21, 1.0);
uniform vec4 fallback_color : source_color = vec4(0.216, 0.208, 0.227, 1.0);
uniform vec4 seam_color : source_color = vec4(0.16, 0.10, 0.07, 1.0);
uniform int wall_style = 0;
uniform sampler2D surface_albedo : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_normal : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_orm : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D surface_macro : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D detail_mask : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D env_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float visual_quality = 0.0;
uniform float env_strength = 0.0;
uniform float normal_strength = 0.75;
uniform float texture_scale = 0.16;
uniform float panel_strength = 0.55;
uniform float base_metallic = 0.0;
varying vec3 world_p;

float panel_line(float coord, float spacing, float width) {
    float d = abs(fract(coord / spacing + 0.5) - 0.5) * spacing;
    return 1.0 - smoothstep(0.0, width, d);
}

float hash21(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
    world_p = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
    if (visual_quality < 0.5) {
        ALBEDO = fallback_color.rgb;
        ROUGHNESS = 0.74;
        METALLIC = 0.0;
        SPECULAR = 0.5;
    } else {
        vec2 uv = world_p.zy * texture_scale;
        vec2 du = dFdx(world_p).zy * texture_scale;
        vec2 dv = dFdy(world_p).zy * texture_scale;
        vec4 a = textureGrad(surface_albedo, uv, du, dv);
        vec3 orm = textureGrad(surface_orm, uv * 0.85, du * 0.85, dv * 0.85).rgb;
        vec3 macro = textureGrad(surface_macro, uv * 0.27, du * 0.27, dv * 0.27).rgb;
        vec3 detail = textureGrad(detail_mask, uv * 1.65, du * 1.65, dv * 1.65).rgb;

        vec3 albedo = wall_color.rgb * a.rgb;
        albedo *= 1.0 + (macro.r - 0.5) * 0.30;

        float seam = 0.0;
        float tone = 0.0;
        if (wall_style == 0) {
            // Timber boards: vertical bays plus a horizontal belt course.
            float bay = floor(world_p.z / 1.55);
            tone = hash21(vec2(bay, 3.0)) - 0.5;
            seam = max(panel_line(world_p.z, 1.55, 0.055),
                panel_line(world_p.y, 3.8, 0.032) * 0.60);
        } else if (wall_style == 1) {
            // Ice blocks: staggered rows, frost-catching joints.
            float row = floor(world_p.y / 2.15);
            float zoff = mod(row, 2.0) * 1.35;
            float bay = floor((world_p.z + zoff) / 2.7);
            tone = hash21(vec2(bay, row)) - 0.5;
            seam = max(panel_line(world_p.z + zoff, 2.7, 0.075),
                panel_line(world_p.y, 2.15, 0.075));
        } else {
            // Forge plates: large riveted panels.
            float row = floor(world_p.y / 2.35);
            float bay = floor(world_p.z / 3.05);
            tone = hash21(vec2(bay, row)) - 0.5;
            seam = max(panel_line(world_p.z, 3.05, 0.060),
                panel_line(world_p.y, 2.35, 0.060));
        }
        seam *= panel_strength;
        albedo *= 1.0 + tone * 0.12;

        float rough_shift = 0.0;
        if (wall_style == 0) {
            float fibre = detail.r - 0.5;
            float pores = smoothstep(0.35, 0.90, detail.g);
            albedo *= 1.0 + fibre * 0.16 + (detail.b - 0.5) * 0.08;
            albedo = mix(albedo, albedo * 0.62, pores * 0.35);
            rough_shift += fibre * 0.10 + pores * 0.14;
        } else if (wall_style == 1) {
            float cracks = detail.r;
            float frost = detail.g;
            albedo *= 1.0 + (detail.b - 0.5) * 0.16;
            albedo = mix(albedo, vec3(0.80, 0.92, 0.98), frost * 0.18 + cracks * 0.22);
            rough_shift += frost * 0.10 - cracks * 0.04;
        } else {
            float streak = (detail.r - 0.5) * 2.0;
            float oxide = smoothstep(0.55, 0.80, detail.g);
            float pits = smoothstep(0.80, 0.96, detail.b);
            albedo *= 1.0 + streak * 0.10;
            albedo = mix(albedo, albedo * vec3(1.16, 0.86, 0.74), oxide * 0.20);
            rough_shift += streak * 0.06 + oxide * 0.12 + pits * 0.18;
        }
        albedo = mix(albedo, seam_color.rgb, seam * 0.70);
        ALBEDO = clamp(albedo, vec3(0.0), vec3(1.0));

        float rough = clamp(orm.g * 0.86 + rough_shift + seam * 0.08, 0.18, 0.95);
        ROUGHNESS = wall_style == 1 ? clamp(rough * 0.78, 0.16, 0.72) : rough;
        METALLIC = base_metallic;
        SPECULAR = 0.55;
        AO = mix(1.0, orm.r, 0.85) * (1.0 - seam * 0.30);

        NORMAL_MAP = textureGrad(surface_normal, uv, du, dv).rgb;
        NORMAL_MAP_DEPTH = normal_strength * (1.0 - seam * 0.45);

        if (env_strength > 0.0001) {
            vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
            vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
            vec3 rdir = reflect(-wv, wn);
            vec2 euv = vec2(atan(rdir.z, rdir.x) * 0.15915494 + 0.5,
                acos(clamp(rdir.y, -1.0, 1.0)) * 0.31830989);
            vec3 env = textureLod(env_map, euv, clamp(ROUGHNESS * 4.0, 0.0, 4.0)).rgb;
            float fres = pow(1.0 - clamp(dot(wn, wv), 0.0, 1.0), 4.0);
            EMISSION += env * env_strength * (0.06 + 0.38 * fres);
        }
    }
}
