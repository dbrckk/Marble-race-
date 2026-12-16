shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

// One textureless front-face stencil in the existing roadside MultiMesh.
// Packed direction 0/0.5/1 = left/neutral/right; reverse faces are blank.
uniform vec4 ink : source_color;
varying vec3 model_pos;
varying vec4 material_tone;
varying flat float turn_code;

void vertex() {
    model_pos = VERTEX;
    material_tone = COLOR;
    turn_code = INSTANCE_CUSTOM.x;
}

void fragment() {
    vec3 surface = material_tone.rgb;
    if (material_tone.a < 0.79) {
        vec2 p = vec2(model_pos.x,model_pos.y-0.31);
        float filter_width = clamp(max(fwidth(p.x),fwidth(p.y))*0.72,0.008,0.11);
        float direction = turn_code > 0.75 ? 1.0 : -1.0;
        vec2 arrow = vec2(p.x*direction,p.y);
        float shaft = max(abs(arrow.x+0.12)-0.25,abs(arrow.y)-0.061);
        float head = max(max(-arrow.x-0.035,arrow.x-0.395),abs(arrow.y)+arrow.x*0.49-0.193);
        float stencil = min(shaft,head);
        if (abs(turn_code-0.5) < 0.24) {
            // Neutral stations are one calm wide dash, never a fake turn.
            stencil = max(abs(p.x)-0.16,abs(p.y)-0.045);
        }
        float glyph = 1.0-smoothstep(-filter_width,filter_width,stencil);
        surface = mix(surface,ink.rgb,glyph);
    }
    ALBEDO = surface;
}
