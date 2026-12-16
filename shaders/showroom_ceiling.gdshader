shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Three ceilings, one existing opaque roof mesh and unchanged cutaway.
uniform int theme = 0;
uniform vec4 main_color : source_color;
uniform vec4 recess_color : source_color;
uniform vec4 band_color : source_color;
varying vec3 roof_local;

void vertex() {
    roof_local = VERTEX;
}

float stripe(float v, float width, float aa) {
    return 1.0-smoothstep(width,width+aa,abs(v));
}

void fragment() {
    vec2 p = roof_local.xz;
    float x = abs(p.x);
    float aa_x = max(0.025,min(fwidth(p.x),0.48));
    float aa_z = max(0.025,min(fwidth(p.y),1.25));
    float distance_detail = 1.0-smoothstep(0.14,0.72,max(aa_x,aa_z));
    float bay = abs(fract((p.y+2.25)/12.0+0.5)-0.5)*12.0;
    float beam = stripe(bay,0.41,aa_z)*distance_detail;
    float shoulder = smoothstep(13.45-aa_x,13.45+aa_x,x);
    vec3 surface = mix(main_color.rgb,recess_color.rgb,shoulder*0.80);
    float reflected = 0.0;
    if (theme == 0) {
        float plank = stripe(abs(fract(p.x/2.5+0.5)-0.5)*2.5,0.052,aa_x);
        float girder = stripe(x-6.65,0.35,aa_x);
        surface = mix(surface,recess_color.rgb,max(beam*0.68,plank*distance_detail*0.36));
        surface = mix(surface,band_color.rgb,girder*0.44);
    } else if (theme == 1) {
        // Twin long skylight channels, cut into angular blue ribs.
        float glass = stripe(x-5.8,1.75,aa_x);
        float edge = stripe(abs(x-5.8)-1.9,0.095,aa_x);
        float prism = stripe(bay+x*0.31-2.75,0.22,max(aa_x,aa_z));
        surface = mix(surface,band_color.rgb,glass*(0.52-beam*0.36));
        surface = mix(surface,recess_color.rgb,prism*distance_detail*0.44);
        surface = mix(surface,band_color.rgb,edge*0.48);
        reflected = glass*(1.0-beam)*0.10;
    } else {
        // The foundry ceiling carries a continuous broad extraction trunk.
        float duct = stripe(x,4.4,aa_x);
        float pipe = stripe(x-7.9,0.36,aa_x);
        float collar = stripe(abs(x-4.45),0.13,aa_x);
        surface = mix(surface,recess_color.rgb,max(duct*0.87,beam*0.60));
        surface = mix(surface,band_color.rgb,max(pipe*0.64,collar*0.35));
        reflected = pipe*0.027;
    }
    ALBEDO = surface;
    EMISSION = band_color.rgb*reflected;
    ROUGHNESS = 0.81;
    SPECULAR = 0.20;
}
