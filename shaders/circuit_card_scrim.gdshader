shader_type canvas_item;
render_mode unshaded;

// Grade the active photo, not the 3D viewport. The shot stays open in the
// upper-right corner while the lower-left caption gets a reliable backing.
void fragment() {
    float text_zone = smoothstep(0.17, 0.71, UV.y);
    float spine = 1.0 - smoothstep(0.22, 0.82, UV.x);
    float coverage = mix(0.02, 0.29 + 0.61 * spine, text_zone);
    COLOR = vec4(0.027, 0.046, 0.077, coverage);
}
