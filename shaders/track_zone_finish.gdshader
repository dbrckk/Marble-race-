shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Opaque passes; bind to the existing hazard and guidance meshes.
uniform int finish_kind;
uniform float detail_tier = 1.0;
uniform float station_phase = 0.0;
uniform vec3 foundation : source_color = vec3(0.5);
varying vec3 local_pos;

void vertex() {
    local_pos = VERTEX;
}

void fragment() {
    vec2 p = local_pos.xz;
    float t = TIME + station_phase;
    ALBEDO = foundation;
    METALLIC = 0.12;
    ROUGHNESS = 0.43;

    if (finish_kind == 0) {
        // Stamped traction deck: embossed seams and fasteners under the
        // existing large directional chevrons. The highlight travels downhill.
        float join = 1.0 - smoothstep(0.018, 0.054, abs(fract((p.y + 0.61) / 1.30) - 0.5));
        float rail = smoothstep(1.34, 1.40, abs(p.x))
            * (1.0 - smoothstep(1.48, 1.54, abs(p.x)));
        vec2 rivet_pos = vec2(abs(p.x) - 1.54, (fract(p.y / 0.66) - 0.5) * 0.66);
        float rivets = 1.0 - smoothstep(0.034, 0.060, length(rivet_pos));
        float shimmer = smoothstep(0.52, 0.94, fract(p.y * 0.47 + t * 0.58)) * rail;
        ALBEDO = mix(foundation * (0.95 - 0.25 * join), vec3(0.35, 0.19, 0.065), rail * 0.60);
        ALBEDO = mix(ALBEDO, vec3(0.77, 0.67, 0.36), rivets * 0.78);
        EMISSION = vec3(0.48, 0.16, 0.028) * (rail * 0.10 + shimmer * 0.18);
        METALLIC = 0.33;
    } else if (finish_kind == 1) {
        // Deliberately broad frozen plates: long, branching seams and a
        // slow surface gleam, visible from a phone without glitter alias.
        float wave = sin(p.y * 1.8 + station_phase + p.x * 2.4);
        float seam_a = abs(fract((p.x + p.y * 0.37 + wave * 0.16) * 0.84 + 0.30) - 0.5);
        float seam_b = abs(fract((p.x - p.y * 0.49 - wave * 0.13) * 0.73 + 0.55) - 0.5);
        float faults = max(1.0 - smoothstep(0.009, 0.055, seam_a),
            0.72 * (1.0 - smoothstep(0.011, 0.057, seam_b)));
        float frost = smoothstep(0.83, 1.64, abs(p.x) + 0.15 * wave);
        float gleam = pow(max(0.0, sin(p.x * 2.1 + p.y * 0.72 + t * 1.40)), 12.0);
        ALBEDO = mix(foundation * (0.69 + 0.14 * wave),
            vec3(0.45, 0.77, 0.90), 0.59 * faults + 0.19 * frost);
        EMISSION = vec3(0.10, 0.42, 0.68) * (0.10 + 0.19 * faults + 0.16 * gleam);
        if (detail_tier > 1.5) {
            float foil = abs(fract((p.x * 1.8 + p.y * 0.62) * 2.3 + wave * 0.16) - 0.5);
            EMISSION += vec3(0.09, 0.25, 0.33) * (1.0 - smoothstep(0.022, 0.065, foil)) * frost;
        }
        ROUGHNESS = 0.33 + 0.27 * frost - 0.17 * gleam;
        METALLIC = 0.15;
    } else if (finish_kind == 2) {
        // Radial cast floor plate with dark slots and raised ribs. The
        // authoritative outer warning ring owns safe/charge/active colors.
        float r = length(p);
        float border = smoothstep(1.24, 1.43, r);
        float slots = smoothstep(0.075, 0.18, abs(fract(p.x / 0.32) - 0.5))
            * (1.0 - smoothstep(0.94, 1.22, r + 0.08 * abs(p.y)));
        float ribs = 1.0 - smoothstep(0.027, 0.054, abs(abs(p.y) - 0.36));
        float center = 1.0 - smoothstep(0.16, 0.28, r);
        float apron = 1.0 - smoothstep(0.013, 0.031, abs(r - 1.36));
        ALBEDO = mix(foundation * 0.18, foundation * 1.6, slots);
        ALBEDO = mix(ALBEDO, vec3(0.31, 0.18, 0.11), max(border, max(ribs, center)));
        ALBEDO += vec3(0.25, 0.16, 0.10) * apron;
        ROUGHNESS = 0.54 - 0.15 * apron;
        METALLIC = 0.55;
    } else if (finish_kind == 3) {
        // Source position, visibility, lift and scale are still owned by the
        // existing race-clock visual. This only advects light through its jets.
        float h = clamp((local_pos.y + 0.52) / 1.05, 0.0, 1.0);
        float flow = 0.5 + 0.5 * sin(h * 9.0 - t * 12.0 + p.x * 8.0);
        float hot = clamp((1.0 - h) * 0.63 + COLOR.r * 0.26 + flow * 0.15, 0.0, 1.0);
        ALBEDO = mix(vec3(0.83, 0.11, 0.019), vec3(1.0, 0.75, 0.33), hot);
        EMISSION = ALBEDO * (0.55 + hot * 1.05);
        ROUGHNESS = 0.58;
    } else {
        // The outlines and the ink share one MultiMesh. Light only the gold
        // arrow centers; leave the dark, high-contrast backing untouched.
        float is_paint = smoothstep(0.28, 0.56, COLOR.r);
        float inlay = 1.0 - smoothstep(0.05, 0.20, abs(local_pos.z));
        float lead = smoothstep(0.38, 0.94, fract(t * 0.85 + local_pos.x * 0.55));
        ALBEDO = COLOR.rgb * (0.83 + is_paint * 0.17);
        EMISSION = COLOR.rgb * is_paint * (0.61 + inlay * (0.18 + 0.14 * lead));
        ROUGHNESS = 0.61;
    }
}
