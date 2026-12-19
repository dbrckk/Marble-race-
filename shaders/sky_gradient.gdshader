shader_type sky;
// Clean per-biome studio sky: zenith -> horizon -> ground gradient plus a soft
// sun/glow lobe. No texture, no extra pass; Economy keeps the flat clear color.
uniform vec3 zenith_color : source_color = vec3(0.10, 0.13, 0.17);
uniform vec3 horizon_color : source_color = vec3(0.48, 0.54, 0.58);
uniform vec3 ground_color : source_color = vec3(0.12, 0.11, 0.10);
uniform vec3 glow_color : source_color = vec3(1.0, 0.86, 0.68);
uniform vec3 glow_direction = vec3(0.35, 0.55, 0.55);
uniform float glow_strength = 0.35;

void sky() {
    float y = EYEDIR.y;
    vec3 col = mix(horizon_color, zenith_color, smoothstep(0.0, 0.60, y));
    col = mix(col, ground_color, smoothstep(0.0, -0.28, y));
    float halo = pow(clamp(dot(EYEDIR, normalize(glow_direction)), 0.0, 1.0), 8.0);
    col += glow_color * halo * glow_strength;
    COLOR = col;
}
