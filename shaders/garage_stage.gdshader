shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

// One static cyclorama and recessed display plate. The contact tone is
// painted on the same opaque floor, not another mesh, light or pass.
varying vec3 studio_pos;

void vertex() {
    studio_pos = VERTEX;
}

float crisp_line(float at, float width, float feather) {
    return 1.0-smoothstep(width-feather,width+feather,abs(at));
}

void fragment() {
    vec3 floor_ink = vec3(0.018,0.030,0.051);
    vec3 backdrop_ink = vec3(0.010,0.017,0.033);
    vec3 p = studio_pos;
    float sweep = (1.0-smoothstep(-3.30,-1.85,p.z));
    float ambient_pool = 1.0-smoothstep(0.16,2.4,length(vec2((p.x+0.40)*0.91,(p.y-0.64)*0.90)));
    vec3 surface = mix(floor_ink,backdrop_ink,sweep) +
        vec3(0.033,0.060,0.093)*ambient_pool*(0.43+sweep*0.57);

    if (p.z > -1.32 && abs(p.x) < 1.25) {
        float r = length(p.xz)*1.08;
        float aa = clamp(fwidth(r)*0.72,0.008,0.044);
        float disc = 1.0-smoothstep(0.97-aa,0.97+aa,r);
        float lip = crisp_line(r-0.941,0.023,aa);
        float rim = crisp_line(r-0.864,0.012,aa);
        float polished = clamp(0.55-p.x*0.43+p.z*0.12,0.0,1.0);
        vec3 enamel = mix(vec3(0.016,0.034,0.056),vec3(0.035,0.066,0.091),polished);
        surface = mix(surface,enamel,disc);
        surface = mix(surface,vec3(0.087,0.149,0.188),lip*0.57);
        surface = mix(surface,vec3(0.112,0.185,0.221),rim*0.59);
        // The small instrument ticks sit outside the central floor
        // contact. They stay stationary as the marble rotates.
        float angle = atan(p.x,p.z);
        float bearing = abs(fract(angle*1.91+0.5)-0.5);
        float tick = crisp_line(r-0.803,0.031,aa)*(
            1.0-smoothstep(0.040,0.097,bearing));
        surface = mix(surface,vec3(0.31,0.49,0.54),tick*0.63);
        float soft_shadow = 1.0-smoothstep(0.12,0.67,
            length((p.xz-vec2(0.04,-0.05))*vec2(1.0,1.31)));
        float contact = 1.0-smoothstep(0.04,0.26,length(p.xz*vec2(1.0,1.25)));
        surface *= 1.0-max(soft_shadow*0.45,contact*0.72);
    }
    ALBEDO = surface*1.72;
}
