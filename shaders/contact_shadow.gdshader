shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

uniform vec4 tint : source_color = vec4(0.13,0.08,0.06,1.0);
varying vec3 contact;

void vertex() {
    contact = vec3(INSTANCE_CUSTOM.r,INSTANCE_CUSTOM.g,INSTANCE_CUSTOM.a);
}

void fragment() {
    vec2 p = UV*2.0-1.0;
    float radius_sq = dot(p,p);
    float aa = max(fwidth(radius_sq)*0.65,0.003);
    // Airborne marbles retain a broad halo, not a crisp black dot glued
    // directly underneath the sphere. The near-contact lobe is filtered
    // at its growing pixel footprint and uses the same pooled geometry.
    float halo = 1.0-smoothstep(0.07,0.99,radius_sq);
    halo *= halo;
    float core = 1.0-smoothstep(0.018,0.185+aa,radius_sq);
    float depth = mix(0.24,0.31,contact.g);
    ALBEDO = tint.rgb;
    ALPHA = contact.b*(halo*depth+core*contact.r*0.24);
}
