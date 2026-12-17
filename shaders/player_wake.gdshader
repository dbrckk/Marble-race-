shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, shadows_disabled, cull_back;

// Shape the existing SphereMesh particles, retaining their original CPU pool,
// world trajectory, collision timing and premium-appearance resource.
uniform int wake_form = 1;
varying float foil_tip;
varying vec2 chip_xy;

void vertex() {
    foil_tip = clamp(VERTEX.y / 0.053, -1.0, 1.0);
    if (wake_form == 1) {
        // Y is aligned to the real emitted particle velocity. A long narrow
        // tapered foil wraps a luminous spine instead of producing round dust.
        float taper = mix(1.08,0.48,smoothstep(-0.57,0.86,foil_tip));
        VERTEX.xz *= vec2(0.86,0.68)*taper;
        VERTEX.y *= 7.15;
    } else if (wake_form == 3) {
        // Keep the sphere's original topology but pinch the cut ends and
        // pull an asymmetric shoulder into each flying shard.
        chip_xy = vec2(VERTEX.x / 0.053,foil_tip);
        float pinch = 1.0-0.64*abs(foil_tip);
        VERTEX.x = VERTEX.x*1.72*pinch+foil_tip*0.038;
        VERTEX.y *= 3.65;
        VERTEX.z *= 0.58;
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
    } else if (wake_form == 3) {
        // Milky fractured face runs through a translucent blue shard.
        // Broad bands instead of thin noise remain readable on mobile.
        float cut = chip_xy.x+0.38*chip_xy.y+0.11;
        float split = smoothstep(-0.15,0.18,cut);
        float seam = 1.0-smoothstep(0.06,0.26,abs(cut));
        float facet = split*(0.62+0.38*face);
        vec3 blue = tint*vec3(0.50,0.82,1.0);
        ALBEDO = mix(blue,vec3(0.89,0.99,1.0),max(facet,0.86*seam));
        ALPHA = COLOR.a*(0.49+0.44*max(seam,facet))*(0.64+0.36*taper);
    } else {
        float frost = 0.53+0.45*taper;
        ALBEDO = mix(tint,vec3(0.75,0.94,1.0),frost*0.53);
        ALPHA = COLOR.a*(0.41+0.41*face)*frost;
    }
}
