shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

uniform vec4 cloth_color : source_color = vec4(0.95,0.25,0.28,1.0);
uniform vec4 trim_color : source_color = vec4(0.96,0.81,0.56,1.0);
uniform float phase_offset = 0.0;
uniform float wind_strength = 1.0;
uniform float biome = 0.0;
varying float wave_light;

void vertex() {
    // The hoist edge remains attached to the staff on both sides.
    float bend = clamp((VERTEX.x + 0.58)/1.16, 0.0, 1.0);
    float wiggle = sin(TIME * 3.3 + VERTEX.x * 7.5 + phase_offset);
    float secondary = sin(TIME * 1.8 - VERTEX.z * 8.0 + phase_offset);
    VERTEX.y += (wiggle * 0.12 + secondary*0.045) * bend * wind_strength;
    wave_light = wiggle * bend;
}
void fragment() {
    vec2 p = UV - vec2(0.5);
    float border = 1.0 - smoothstep(0.018, 0.038, min(min(UV.x,1.0-UV.x),min(UV.y,1.0-UV.y)));
    float seam = 1.0 - smoothstep(0.007,0.015,abs(abs(p.y)-0.37));
    // Workshop diamond, glacier crystal, forge chevron. No texture fetch.
    float diamond = abs(p.x)*1.25 + abs(p.y);
    float mark = smoothstep(0.135,0.15,diamond) * (1.0-smoothstep(0.19,0.205,diamond));
    if (biome > 0.5 && biome < 1.5) {
        float arms = min(abs(p.x), min(abs(p.x*0.5+p.y*0.866),abs(p.x*0.5-p.y*0.866)));
        mark = (1.0-smoothstep(0.012,0.023,arms))*(1.0-smoothstep(0.15,0.19,length(p)));
    } else if (biome >= 1.5) {
        mark = (1.0-smoothstep(0.014,0.026,abs(p.x+abs(p.y)*0.85-0.045))) * (1.0-smoothstep(0.13,0.17,abs(p.y)));
    }
    vec3 cloth = mix(cloth_color.rgb,trim_color.rgb,max(max(border,seam*0.66),mark));
    float weave = 0.025*sin(UV.x*96.0)*sin(UV.y*80.0);
    ALBEDO = cloth * (0.87+0.12*wave_light+weave);
}
