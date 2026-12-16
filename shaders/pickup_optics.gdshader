shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

// One opaque draw for the authored medallion and the unchanged gameplay
// glyph. COLOR.a marks ink, not transparency; no screen reads or lights.
uniform vec4 accent : source_color;
uniform int effect = 0;
varying vec3 model_pos;
varying vec3 model_n;
varying vec4 pigment;

void vertex() {
    model_pos = VERTEX;
    model_n = NORMAL;
    pigment = COLOR;
}

void fragment() {
    vec3 c = clamp(pigment.rgb,vec3(0.0),vec3(1.0));
    vec3 srgb = mix(12.92*c,1.055*pow(c,vec3(0.416667))-0.055,
        step(vec3(0.0031308),c));
    vec3 color = OUTPUT_IS_SRGB ? srgb : c;
    if (pigment.a > 0.5) {
        vec3 n = normalize(NORMAL);
        vec3 local = normalize(model_n);
        float glancing = pow(1.0-abs(dot(n,VIEW)),2.0);
        float facing = smoothstep(0.60,0.94,abs(local.z));
        float bezel = smoothstep(0.27,0.41,length(model_pos.xy));
        float silhouette = 0.26+0.74*bezel;
        vec3 r = reflect(-VIEW,n);
        float strip = pow(max(0.0,dot(r,normalize(vec3(-0.49,0.73,0.42)))),11.0);
        float kicker = pow(max(0.0,dot(r,normalize(vec3(0.78,-0.13,0.61)))),5.0);
        float angle = atan(model_pos.y,model_pos.x+0.00001);
        float pitch = 6.0+float(effect%3)*2.0;
        float avoid_alias = 1.0-smoothstep(0.08,0.23,length(fwidth(model_pos.xy)));
        float milling = (0.50+0.50*cos(angle*pitch))*bezel*avoid_alias;
        float shoulder = 1.0-facing*0.68;
        // The brighter studio reflections live on the frame. The symbol's
        // backing is quiet even at strong glancing angles.
        float sheen = shoulder*silhouette*(0.255*strip+0.13*kicker+0.19*glancing);
        color *= 0.88+0.12*facing+0.13*milling*shoulder;
        color = mix(color,accent.rgb,clamp(sheen+0.09*bezel*glancing,0.0,0.48));
    }
    ALBEDO = clamp(color,vec3(0.0),vec3(1.0));
}
