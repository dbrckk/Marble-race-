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
        float eye = 1.0-abs(dot(n,VIEW));
        float facing = smoothstep(0.61,0.94,abs(local.z));
        float bezel = smoothstep(0.28,0.54,length(model_pos.xy));
        // Brighter outer bevel and pierced corners, never the dense center
        // behind the unchanged glyph. Wider highlights survive chase size.
        float edge = bezel*(1.0-facing*0.52);
        vec3 r = reflect(-VIEW,n);
        float key = smoothstep(0.45,0.91,dot(r,vec3(-0.489,0.733,0.473)));
        float fill = smoothstep(0.60,0.96,dot(r,vec3(0.781,-0.149,0.607)));
        float facet = smoothstep(-0.46,0.80,dot(n,vec3(-0.586,0.683,0.437)));
        // A broad strip of reflected silver along the frame; all terms are
        // continuous with view angle. No texture, screen read or time clock.
        float relief = edge*(0.14+0.21*facet+0.14*eye*eye);
        float gloss = edge*(0.36*key+0.17*fill);
        float grade = 0.30+float(effect%3)*0.07;
        vec3 silver = mix(accent.rgb,vec3(1.0),grade);
        vec3 cold = mix(accent.rgb,vec3(0.73,0.88,1.0),0.24);
        color *= 0.91 + 0.09*facing + 0.12*facet*bezel;
        color = mix(color,mix(silver,cold,fill*0.42),clamp(relief+gloss,0.0,0.61));
    }
    ALBEDO = clamp(color,vec3(0.0),vec3(1.0));
}
