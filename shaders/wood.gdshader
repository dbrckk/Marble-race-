shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Authored PBR detail surfaces (CC0 photo scans packed by
// tools/build_pbr_pack.py): RGB = toned detail albedo, A = roughness.
// Every species/biome `timber_color` multiplies the detail, so existing
// calibrated tints keep their brightness while decks, rooms and props gain
// real plank seams, frost plates and brushed-alloy grain plus normal relief.
uniform vec4 timber_color : source_color = vec4(0.75,0.53,0.33,1);
uniform sampler2D surface_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D surface_normal : hint_normal, repeat_enable, filter_linear_mipmap;
uniform float grain_offset = 0.0;
// Road finish: timber (0), frost lacquer (1), brushed alloy (2).
// The showroom's original timber remains independent of the selected road.
uniform int surface_finish = 0;
uniform float visual_quality = 1.0;
uniform float normal_strength = 0.9;
varying vec3 local_pos;

void vertex() {
    local_pos = VERTEX;
}

void fragment() {
    // World-scaled planar mapping in metres: ~3.3 m tile for the planks,
    // ~5.6 m for the frost plates and ~2.4 m for the brushed alloy.
    vec2 scale = surface_finish == 1 ? vec2(0.18) : (surface_finish == 2 ? vec2(0.42) : vec2(0.30));
    vec2 uv = vec2(local_pos.x * scale.x + grain_offset, local_pos.z * scale.y + grain_offset * 0.4);
    // Explicit gradients stay valid where neighbouring fragments enter
    // different branches and filter the normal map cleanly at the horizon.
    vec2 uv_dx = dFdx(uv);
    vec2 uv_dy = dFdy(uv);
    vec4 samp = textureGrad(surface_albedo, uv, uv_dx, uv_dy);
    ALBEDO = clamp(timber_color.rgb * samp.rgb, vec3(0.0), vec3(1.0));
    float authored = samp.a; // roughness authored in the alpha channel
    NORMAL_MAP = vec3(0.5, 0.5, 1.0);
    if (visual_quality > 0.5) {
        vec3 n = textureGrad(surface_normal, uv, uv_dx, uv_dy).rgb;
        // Fade the relief on unresolved distant planks instead of shimmering.
        float relief = 1.0 - smoothstep(22.0, 46.0, -VERTEX.z);
        NORMAL_MAP = mix(vec3(0.5, 0.5, 1.0), n, 0.35 + 0.65 * relief);
        NORMAL_MAP_DEPTH = normal_strength;
    } else {
        NORMAL_MAP_DEPTH = 0.0;
    }
    if (surface_finish == 1) {
        // Frost lacquer: glossy satin with clearcoat over the ice plates.
        ROUGHNESS = clamp(authored, 0.18, 0.55);
        SPECULAR = 0.52;
        CLEARCOAT = 0.34 + (1.0 - authored) * 0.24;
    } else if (surface_finish == 2) {
        // Brushed foundry alloy: authored brushing drives the sheen bands.
        ROUGHNESS = clamp(authored, 0.26, 0.62);
        METALLIC = 0.32;
        SPECULAR = 0.46;
    } else {
        ROUGHNESS = clamp(authored, 0.48, 0.92);
        SPECULAR = 0.20;
    }
}
