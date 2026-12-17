shader_type spatial;
render_mode unshaded, cull_back;

uniform vec4 signal_tint : source_color = vec4(1.0,0.65,0.32,1.0);
uniform vec4 tread : source_color = vec4(0.11,0.13,0.14,1.0);
uniform float engaging : hint_range(0.0,1.0) = 1.0;
// Analytic movement of the existing obstacle, normalized or zero at reversal.
uniform float drift : hint_range(-1.0,1.0) = 0.0;

float edge(vec2 p,vec2 dimensions) {
    return max(abs(p.x)-dimensions.x,abs(p.y)-dimensions.y);
}

void fragment() {
    vec2 p = (UV-vec2(0.5))*vec2(2.42,1.48);
    float bevel = max(edge(p,vec2(1.10,0.68)),abs(p.x)*0.66+abs(p.y)-1.31);
    // Absolutely no blending/depth read or new shadow. Cut out the underlying
    // occupied footprint so only raised-looking perimeter ink is drawn.
    float empty = edge(p,vec2(0.65,0.34));
    if (bevel > 0.0 || empty < 0.0) {
        discard;
    }
    float flank = abs(abs(p.x)-0.965);
    float lip = abs(abs(p.y)-0.515);
    float stripe = max((1.0-smoothstep(0.058,0.110,flank))*
        (1.0-smoothstep(0.38,0.53,abs(p.y))),
        (1.0-smoothstep(0.066,0.110,lip))*smoothstep(0.47,0.74,abs(p.x)));
    float tick = 1.0-smoothstep(0.035,0.076,abs(abs(p.x)-0.35));
    tick *= (1.0-smoothstep(0.038,0.070,abs(p.y-0.53)));
    float lean = 0.62+0.38*smoothstep(-0.02,0.78,p.x*drift+0.25);
    vec3 line = mix(tread.rgb*1.35,signal_tint.rgb,0.14+engaging*0.82);
    ALBEDO = mix(tread.rgb,line,max(stripe*lean,tick*(0.39+engaging*0.49)));
}
