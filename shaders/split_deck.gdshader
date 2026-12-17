shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform vec4 phosphor : source_color;
uniform float pulse_remaining = 0.0;
uniform int active_split = -1;
uniform float finish_metal : hint_range(0.0,1.0) = 0.24;
varying vec3 baked_paint;
varying vec2 deck_xy;
varying flat int split_index;

void vertex() {
    baked_paint = COLOR.rgb;
    deck_xy = VERTEX.xz;
    split_index = INSTANCE_ID;
}

void fragment() {
    vec3 paint = clamp(baked_paint,vec3(0.0),vec3(1.0));
    vec3 display_paint = mix(paint*12.92,1.055*pow(paint,vec3(0.416667))-0.055,
        step(vec3(0.0031308),paint));
    vec3 pigment = OUTPUT_IS_SRGB ? display_paint : paint;
    float ink = smoothstep(0.15,0.51,dot(paint,vec3(0.2126,0.7152,0.0722)));
    float pulse = 0.0;
    if (split_index == active_split && pulse_remaining > 0.0) {
        float remaining = clamp(pulse_remaining,0.0,1.0);
        float arc = (1.0-remaining)*7.3;
        float sweep = 1.0-smoothstep(0.18,1.18,abs(abs(deck_xy.x)-arc));
        float finish = remaining*remaining;
        // A single, low-duty sweep. No strobe, transparency, or light node.
        pulse = remaining*(0.24+0.76*sweep)+0.13*finish;
    }
    ALBEDO = mix(pigment,phosphor.rgb,0.14*pulse*ink);
    EMISSION = pigment*(0.032+0.045*ink)+phosphor.rgb*ink*pulse*0.68;
    ROUGHNESS = 0.62-0.32*ink;
    METALLIC = finish_metal+0.10*ink;
    SPECULAR = 0.34;
}
