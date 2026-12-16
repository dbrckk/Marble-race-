shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_back;

// Shape the existing SphereMesh particles, retaining their original CPU pool,
// world trajectory, collision timing and premium-appearance resource.
uniform int wake_form = 1;
varying float foil_tip;

void vertex() {
    foil_tip = clamp(VERTEX.y / 0.053, -1.0, 1.0);
    if (wake_form == 1) {
        // Y is aligned to the real emitted particle velocity. A long narrow
        // tapered foil wraps a luminous spine instead of producing round dust.
        float taper = mix(1.08,0.48,smoothstep(-0.57,0.86,foil_tip));
        VERTEX.xz *= vec2(0.86,0.68)*taper;
        VERTEX.y *= 7.15;
    } else {
        // Thin angular frost flakes: a broader profile and shorter facets
        // read differently than the continuous aligned boost wake.
        VERTEX.x *= 1.38;
        VERTEX.y *= 2.65;
        VERTEX.z *= 0.47;
        VERTEX.x += foil_tip*0.026;
    }
}

void fragment() {
    float face = clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0);
    float taper = 1.0-smoothstep(0.26,1.0,abs(foil_tip));
    vec3 tint = COLOR.rgb;
    if (wake_form == 1) {
        float hot = taper*smoothstep(0.30,0.91,face);
        ALBEDO = mix(tint*vec3(0.69,0.91,1.0),vec3(0.89,0.98,1.0),hot*0.64);
        ALPHA = COLOR.a*(0.39+0.58*hot)*(0.40+0.60*taper);
    } else {
        float frost = 0.53+0.45*taper;
        ALBEDO = mix(tint,vec3(0.75,0.94,1.0),frost*0.53);
        ALPHA = COLOR.a*(0.41+0.41*face)*frost;
    }
}
