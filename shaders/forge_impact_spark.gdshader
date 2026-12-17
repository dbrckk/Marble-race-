shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_back;

varying float ember_head;

void vertex() {
    // The existing emitter aligns +Y to the spark's physical velocity.
    ember_head = clamp(VERTEX.y / 0.37 + 0.5, 0.0, 1.0);
}

void fragment() {
    float heat = smoothstep(0.35, 0.94, ember_head);
    vec3 coal = COLOR.rgb * vec3(1.0, 0.32, 0.10);
    ALBEDO = mix(coal, vec3(1.0, 0.94, 0.70), heat);
    ALPHA = COLOR.a * mix(0.04, 1.0, smoothstep(0.06, 0.56, ember_head));
}
