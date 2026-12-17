shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_disabled;

// One depth-tested sculpted indicator. No bloom pass and no filled center.
uniform float charge : hint_range(0.0,1.0) = 0.0;
uniform float flow_phase = 0.0;
varying vec3 local_point;

void vertex() {
    local_point = VERTEX;
}

void fragment() {
    vec3 paint = clamp(COLOR.rgb,vec3(0.0),vec3(1.0));
    vec3 srgb = mix(paint*12.92,1.055*pow(paint,vec3(0.416667))-0.055,
        step(vec3(0.0031308),paint));
    vec3 luminous = OUTPUT_IS_SRGB ? srgb : paint;
    float angle = atan(local_point.z,local_point.x);
    float crest = 0.5+0.5*cos(angle*3.0-flow_phase*TAU);
    float surge = smoothstep(0.18,0.98,crest);
    ALBEDO = mix(luminous,vec3(0.99,0.96,0.87),surge*0.16);
    ALPHA = clamp(charge,0.0,1.0)*(0.47+0.22*surge);
}
