shader_type spatial;
render_mode unshaded, cull_disabled, blend_mix, depth_draw_never;
// Ground-authoritative contact and transitions only. The existing
// per-instance color carries the biome/event tint and lifetime alpha.
varying vec4 pulse_data;
varying vec4 wave_tint;

void vertex() {
    pulse_data = INSTANCE_CUSTOM;
    wave_tint = COLOR;
    // Touchdowns read by their silhouette too, not only color.
    // Transition ripples keep the easier-to-read rounded ring.
    if (pulse_data.y < 0.5 && pulse_data.z >= 0.5) {
        float count = pulse_data.z < 1.5 ? 6.0 : 8.0;
        float wedge = 6.2831853/count;
        float corner = mod(UV.x*6.2831853+wedge*0.5,wedge)-wedge*0.5;
        VERTEX *= cos(wedge*0.5)/cos(corner);
    }
    // Existing annulus UV +Z is the rear axis for a fast real touchdown.
    // The front remains at its original radius and fades normally.
    if (pulse_data.w >= 1.5) {
        float rear = max(sin(UV.x*6.2831853),0.0);
        float impact = pulse_data.w-2.0;
        VERTEX.z += rear*rear*mix(0.20,0.43,impact)*mix(0.72,1.0,UV.y);
        VERTEX.x *= 1.0+rear*0.06;
    }
}

void fragment() {
    float edge_softness = clamp(fwidth(UV.y),0.012,0.12);
    float leading = 1.0-smoothstep(0.10,0.22+edge_softness,abs(UV.y-0.64));
    float inner = 1.0-smoothstep(0.024,0.10+edge_softness,abs(UV.y-0.29));
    float fade_band = smoothstep(0.0,0.16,UV.y)*(1.0-smoothstep(0.79,1.0,UV.y));
    float teeth = pulse_data.z < 0.5 ? 12.0 : (pulse_data.z < 1.5 ? 6.0 : 8.0);
    float seam = abs(fract(UV.x*teeth+0.5)-0.5)*2.0;
    float phase_width = min(0.14,fwidth(UV.x)*teeth);
    float spokes = 1.0-smoothstep(0.28,0.59+phase_width,seam);
    // Filigree fades with the perimeter: brass-lined workshop sectors,
    // a six-tooth crystal front and an eight-tooth forge impression.
    float directional = step(1.5,pulse_data.w);
    float impact = pulse_data.w-2.0*directional;
    float flash = (1.0-smoothstep(0.0,0.29,pulse_data.x))*(0.16+0.24*impact);
    float touchdown = 1.0-step(0.5,pulse_data.y);
    float stroke = mix(0.65,0.27+0.69*spokes,touchdown);
    float band = leading*stroke + inner*(0.16+flash);
    float highlight = leading*(0.16+flash)*0.46;
    if (directional > 0.5) {
        float tail = abs(UV.x-0.25);
        float flanks = 1.0-smoothstep(0.026,0.112,abs(tail-0.067));
        float afterprint = (1.0-smoothstep(0.22,0.65,pulse_data.x))*flanks;
        float trailing_line = 1.0-smoothstep(0.035,0.12+edge_softness,abs(UV.y-0.43));
        // Two oblique seams at the back make the moving contact readable
        // in grayscale, without an icon that could be mistaken for advice.
        band += afterprint*(0.26+impact*0.25)*trailing_line;
        highlight += afterprint*trailing_line*0.24;
    }
    ALBEDO = mix(wave_tint.rgb,vec3(1.0),highlight);
    ALPHA = wave_tint.a*fade_band*min(1.0,band);
}
