shader_type spatial;
render_mode blend_mix, unshaded, cull_disabled, depth_draw_never;

uniform vec4 tint : source_color = vec4(0.13,0.08,0.06,1.0);
uniform vec3 key_direction = vec3(0.34,-0.87,-0.36);
varying flat vec4 contact;
varying flat vec2 light_axis;
varying vec2 plane;

void vertex() {
    contact = INSTANCE_CUSTOM;
    plane = VERTEX.xy/0.75;
    // Evaluate the source on the actual bank/deck's tangent frame, so the
    // penumbra follows the same key even when the quad tilts with the road.
    vec2 axis = vec2(dot(key_direction,normalize(MODEL_MATRIX[0].xyz)),
        dot(key_direction,normalize(MODEL_MATRIX[1].xyz)));
    light_axis = length(axis) > 0.005 ? normalize(axis) : vec2(0.0,1.0);
}

void fragment() {
    float gap = contact.b;
    vec2 across = vec2(-light_axis.y,light_axis.x);
    float shape_x = dot(plane,light_axis)-mix(0.058,0.27,gap);
    float shape_y = dot(plane,across);
    float umbra = dot(plane,plane);
    vec2 stretched = vec2(shape_x*mix(1.37,1.02,gap),shape_y*mix(1.72,1.35,gap));
    float lobe = dot(stretched,stretched);
    float aa = max(fwidth(umbra)*0.66,0.004);
    float core = 1.0-smoothstep(0.02,0.16+aa,umbra);
    float penumbra = 1.0-smoothstep(0.06,0.93,lobe);
    float boundary = 1.0-smoothstep(0.68,0.99,umbra);
    float opacity = mix(0.24,0.29,contact.g);
    ALBEDO = tint.rgb;
    ALPHA = contact.a*boundary*(penumbra*penumbra*opacity+core*contact.r*0.29);
}
