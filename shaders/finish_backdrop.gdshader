shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform int theme = 0;
uniform vec4 bezel : source_color;
uniform vec4 panel_color : source_color;
uniform vec4 accent : source_color;
uniform vec4 arrival_tint : source_color = vec4(1.0,0.76,0.40,1.0);
uniform float arrival : hint_range(0.0,1.0) = 0.0;
uniform float reveal : hint_range(0.0,1.0) = 0.0;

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
    vec3 painted = mix(surface,accent.rgb,clamp(glyph*0.49+trim*0.30+side_ribs*rib_line*0.16,0.0,1.0));
    if (arrival > 0.0) {
        float strips = stamp(abs(abs(p.y)-0.301)-0.053,aa);
        vec2 tile = floor((p+vec2(1.35,0.4))*vec2(10.0,18.0));
        float check = step(0.5,mod(tile.x+tile.y,2.0));
        // Two checkered ribbons sweep outwards behind the finish. Filter
        // their fine edges before they can sparkle at distance.
        float detail = 1.0-smoothstep(0.012,0.052,aa);
        float opened = 1.0-smoothstep(reveal*1.35-0.09,reveal*1.35+0.07,abs(p.x));
        float ceremony = arrival*(glyph*0.35+trim*0.24+
            strips*opened*frame*mix(0.48,0.23+0.52*check,detail));
        painted = mix(painted,arrival_tint.rgb,clamp(ceremony,0.0,0.70));
    }
    ALBEDO = painted;
}
