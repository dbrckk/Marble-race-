shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform int theme = 0;
uniform vec4 bezel : source_color;
uniform vec4 panel_color : source_color;
uniform vec4 accent : source_color;

float stamp(float d, float aa) {
    return 1.0-smoothstep(-aa,aa,d);
}

void fragment() {
    vec2 p = (UV-vec2(0.5))*vec2(3.0,1.0);
    float aa = max(0.002,max(fwidth(p.x),fwidth(p.y)));
    float frame = stamp(max(abs(p.x)-1.38,abs(p.y)-0.43),aa);
    float trim = frame-stamp(max(abs(p.x)-1.34,abs(p.y)-0.40),aa);
    vec3 surface = mix(bezel.rgb,panel_color.rgb,frame*(0.78+0.22*(0.5-p.y)));

    // A broad emblem, read from the approach but quieter than FINISH text.
    float glyph = 0.0;
    float r = length(p);
    if (theme == 0) {
        float ring = stamp(abs(r-0.207)-0.040,aa);
        float theta = atan(p.y,p.x+0.00001);
        float teeth = stamp(abs(r-0.254)-0.039,aa)*smoothstep(0.05,0.22,cos(theta*10.0));
        glyph = max(max(ring,teeth),stamp(r-0.061,aa));
    } else if (theme == 1) {
        float rhombus = abs(p.x)*0.94+abs(p.y)*0.70;
        float crystal_rim = stamp(abs(rhombus-0.202)-0.030,aa);
        float branch = min(abs(p.x),abs(abs(p.x)*0.72-abs(p.y)));
        glyph = max(crystal_rim,stamp(branch-0.020,aa)*stamp(r-0.172,aa));
    } else {
        float horn = stamp(max(abs(p.x)-0.31,abs(p.y-0.12)-0.047),aa);
        float neck = stamp(max(abs(p.x)-0.10,abs(p.y+0.014)-0.13),aa);
        float base = stamp(max(abs(p.x)-0.205,abs(p.y+0.164)-0.047),aa);
        glyph = max(max(horn,neck),base);
    }
    float side_ribs = stamp(abs(p.y)-0.12,aa)*stamp(abs(abs(p.x)-0.94)-0.31,aa);
    float rib_line = stamp(abs(fract(p.y*18.0+0.5)-0.5)/18.0-0.006,aa);
    ALBEDO = mix(surface,accent.rgb,clamp(glyph*0.49+trim*0.30+side_ribs*rib_line*0.16,0.0,1.0));
}
