shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Architectural relief painted onto the existing roof. It leaves the
// roof geometry and high-camera cutaway mode completely untouched.
uniform vec4 main_color : source_color;
uniform vec4 recess_color : source_color;
uniform vec4 band_color : source_color;
varying vec3 roof_local;

void vertex() {
    roof_local = VERTEX;
}

void fragment() {
    vec2 p = roof_local.xz;
    float x = abs(p.x);
    float aa_x = max(0.02,fwidth(p.x));
    float aa_z = max(0.02,fwidth(p.y));
    // Wide architectural zones remain visible at long range, while thin
    // ribs and seams fade before the pattern can shimmer near the horizon.
    float service_bay = 1.0-smoothstep(4.0-aa_x,4.0+aa_x,x);
    float border = 1.0-smoothstep(0.10,0.10+aa_x,abs(x-4.25));
    float outer_recess = smoothstep(13.45-aa_x,13.45+aa_x,x);
    float phase = abs(fract((p.y+2.25)/12.0+0.5)-0.5)*12.0;
    float beam = (1.0-smoothstep(0.35,0.35+aa_z,phase))*(1.0-smoothstep(0.20,1.20,aa_z));
    float distance_detail = 1.0-smoothstep(0.12,0.75,aa_x);
    vec3 surface = mix(main_color.rgb,recess_color.rgb,max(service_bay*0.65,outer_recess*0.90));
    surface = mix(surface,recess_color.rgb,beam*0.62);
    surface = mix(surface,band_color.rgb,border*distance_detail*0.46);
    ALBEDO = surface;
    ROUGHNESS = 0.83;
    SPECULAR = 0.20;
}
