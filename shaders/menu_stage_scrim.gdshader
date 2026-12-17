shader_type canvas_item;
render_mode unshaded;

// Re-grade the existing menu scrim. No screen read, extra quad or race pass.
void fragment() {
    vec2 p = UV;
    float shoulders = smoothstep(0.04,0.43,abs(p.x-0.50));
    float top = 1.0-smoothstep(0.0,0.20,p.y);
    float base = smoothstep(0.69,1.0,p.y);
    float reveal = 1.0-smoothstep(0.12,0.60,abs(p.x-0.56));
    vec3 tone = mix(vec3(0.026,0.041,0.071),vec3(0.041,0.043,0.061),base);
    COLOR = vec4(tone,0.105+shoulders*0.14+top*0.18+base*0.27-reveal*0.047);
}
