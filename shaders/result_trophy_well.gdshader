shader_type canvas_item;
render_mode unshaded;

// Small, static ticket engraving behind the authored trophy. It stays
// beneath the result copy and never covers or intercepts an action.
uniform vec4 metal : source_color = vec4(0.9,0.65,0.27,1.0);
uniform int venue = 0;

void fragment() {
    vec2 p = (UV-vec2(0.50,0.52))*vec2(1.33,1.0);
    float r = length(p);
    float aa = max(fwidth(r),0.0025);
    float cup = 1.0-smoothstep(0.17,0.46,r);
    float stamp = 1.0-smoothstep(0.003,0.003+aa,abs(r-0.412));
    float inner = 1.0-smoothstep(0.002,0.002+aa,abs(r-0.361));
    float rail = max(0.0,1.0-abs(p.x+p.y*0.52)*2.1)*cup;
    if (venue == 1) {
        rail *= 0.63+0.37*smoothstep(-0.2,0.25,p.x-p.y*0.85);
    } else if (venue == 2) {
        rail *= 0.73+0.27*(1.0-smoothstep(-0.10,0.08,p.y));
    }
    float ticks = smoothstep(0.62,0.85,cos(atan(p.y,p.x)*20.0));
    COLOR = vec4(metal.rgb,0.12*cup+0.10*rail+0.22*stamp+0.12*inner*ticks);
}
