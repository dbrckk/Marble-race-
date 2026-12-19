shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

// Mobile-first faux glass: one opaque pass, no screen-texture fetches.
// Quality is 0..1. Set 0 for Economy, 0.5 Balanced, 1 Ultra.
uniform vec4 glass_tint : source_color = vec4(0.13, 0.58, 0.95, 1.0);
uniform vec4 rim_tint : source_color = vec4(0.62, 0.93, 1.0, 1.0);
uniform float quality : hint_range(0.0, 1.0) = 0.5;
uniform float rim_strength : hint_range(0.0, 2.0) = 0.7;
uniform float inner_glow : hint_range(0.0, 1.0) = 0.10;
uniform float roughness_level : hint_range(0.02, 0.7) = 0.12;
uniform sampler2D env_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float env_strength : hint_range(0.0, 1.5) = 0.0;

void fragment() {
    vec3 n = normalize(NORMAL);
    vec3 v = normalize(VIEW);
    float facing = clamp(dot(n, v), 0.0, 1.0);
    float fresnel = pow(1.0 - facing, 4.0);
    float core = pow(facing, 2.0);
    vec3 base = mix(glass_tint.rgb * 0.48, glass_tint.rgb, core);
    base = mix(base, rim_tint.rgb, fresnel * clamp(rim_strength, 0.0, 1.0));
    ALBEDO = base;
    METALLIC = 0.02;
    ROUGHNESS = mix(max(roughness_level, 0.02), 0.06, quality * 0.5);
    SPECULAR = 0.85;
    EMISSION = rim_tint.rgb * fresnel * inner_glow * quality;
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
    // Keep opaque for stable depth sorting and cheap instancing on Android.
    ALPHA = 1.0;
}
