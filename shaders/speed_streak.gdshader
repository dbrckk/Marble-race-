shader_type canvas_item;
render_mode unshaded;

// Shared by the four existing narrow ColorRects. No screen reads,
// extra textures or fullscreen post-process.
uniform float flow_phase = 0.0;
uniform float flow_pace : hint_range(0.0,1.0) = 0.0;

void fragment() {
    float edge = 1.0 - abs(UV.x * 2.0 - 1.0);
    float taper = smoothstep(0.0,0.22,UV.y) * (1.0-smoothstep(0.64,1.0,UV.y));
    float core = smoothstep(0.08,0.75,edge);
    float phase = fract(UV.y-flow_phase);
    float pulse = smoothstep(0.04,0.25,phase)*(1.0-smoothstep(0.38,0.72,phase));
    float flow = mix(0.65,0.38+0.62*pulse,flow_pace);
    COLOR = vec4(mix(COLOR.rgb,vec3(1.0),core*0.16),COLOR.a*core*taper*flow);
}
