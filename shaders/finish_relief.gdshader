shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform vec4 ceremony_tint : source_color;
uniform float arrival : hint_range(0.0,1.0) = 0.0;
uniform float reveal : hint_range(0.0,1.0) = 0.0;
varying vec3 baked_paint;
varying vec3 local_normal;
varying vec3 local_position;

void vertex() {
    baked_paint = COLOR.rgb;
    local_normal = NORMAL;
    local_position = VERTEX;
}

void fragment() {
    vec3 n = normalize(local_normal);
    vec3 paint = clamp(baked_paint,vec3(0.0),vec3(1.0));
    vec3 display_paint = mix(paint*12.92,1.055*pow(paint,vec3(0.416667))-0.055,
        step(vec3(0.0031308),paint));
    vec3 color = OUTPUT_IS_SRGB ? display_paint : paint;
    float key = max(0.0,dot(n,normalize(vec3(-0.49,0.66,0.66))));
    float rim = max(0.0,dot(n,normalize(vec3(0.71,0.21,0.65))));
    // Fixed studio lighting for actual 3D normals; no lights or shadow pass.
    float lit = 0.56+0.38*key+0.10*rim;
    float component = smoothstep(0.10,0.51,dot(paint,vec3(0.2126,0.7152,0.0722)));
    float open = 1.0-smoothstep(reveal*5.25-0.20,reveal*5.25+0.60,abs(local_position.x));
    float face = 0.49+0.51*max(0.0,n.z);
    float ceremony = arrival*open*component*face;
    ALBEDO = mix(color*lit,ceremony_tint.rgb,ceremony*0.34);
}
