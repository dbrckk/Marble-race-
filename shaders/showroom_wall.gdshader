shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Keep the existing opaque wall mesh and shadow silhouette. These are
// painted studio backdrops, not openings or extra lights.
uniform int theme = 0;
uniform vec4 case_color : source_color;
uniform vec4 inset_color : source_color;
uniform vec4 trim_color : source_color;
uniform vec4 glow_color : source_color;
varying vec3 wall_position;

float rounded_box_sdf(vec2 p, vec2 half_size, float radius) {
    vec2 d = abs(p) - half_size + vec2(radius);
    return length(max(d,vec2(0.0))) + min(max(d.x,d.y),0.0) - radius;
}

float fill(float sdf, float aa) {
    return 1.0 - smoothstep(-aa,aa,sdf);
}

void vertex() {
    wall_position = VERTEX;
}

void fragment() {
    // Measured in the local metres of the 12 m wall section. The edge
    // stiles remain solid between bays so neighbouring meshes do not seam.
    vec2 p = vec2(wall_position.z,wall_position.y);
    float aa = max(0.018,min(0.46,max(fwidth(p.x),fwidth(p.y))*0.68));
    float trim_fade = 1.0 - smoothstep(0.08,0.42,aa);
    float panel = rounded_box_sdf(p - vec2(0.0,0.65),vec2(5.35,6.20),theme == 1 ? 1.25 : 0.42);
    float rim = fill(panel,aa);
    float inner = fill(panel + 0.20,aa);
    float side_light = 1.0 - smoothstep(1.0,6.0,length((p-vec2(-1.85,4.0))*vec2(0.72,1.0)));
    float led = 0.0;
    vec3 surface = case_color.rgb * (0.82 + smoothstep(-7.0,8.0,p.y)*0.20);
    surface = mix(surface,trim_color.rgb,rim*0.68*trim_fade);
    surface = mix(surface,inset_color.rgb,inner);
    if (theme == 0) {
        float rib = 1.0 - smoothstep(0.055,0.055 + aa,abs(fract((p.x+0.12)*0.72)-0.5)*1.389);
        float wainscot = fill(abs(p.y+2.55)-0.12,aa);
        surface *= 1.0-inner*rib*0.12*trim_fade;
        surface = mix(surface,trim_color.rgb,(wainscot*0.46+side_light*0.10)*inner);
        led = side_light*inner*0.09;
    } else if (theme == 1) {
        vec2 frost = vec2(abs(p.x),p.y);
        float mullion = fill(frost.x-0.085,aa) * trim_fade;
        float sill = fill(abs(p.y+2.45)-0.12,aa);
        float frosted = smoothstep(-4.4,4.5,p.y+abs(p.x)*0.26);
        surface = mix(surface,glow_color.rgb,inner*frosted*0.35);
        surface = mix(surface,case_color.rgb,inner*max(mullion,sill)*0.58);
        led = inner*(0.050+frosted*0.090);
    } else {
        float slat = fill(abs(fract(p.y*1.52+0.5)-0.5)/1.52-0.075,aa);
        float grille = fill(rounded_box_sdf(p-vec2(0.0,0.70),vec2(4.05,2.1),0.41),aa);
        float conduit = fill(rounded_box_sdf(p-vec2(0.0,3.8),vec2(3.4,0.10),0.07),aa);
        surface *= 1.0 - grille*inner*slat*0.37*trim_fade;
        surface = mix(surface,glow_color.rgb,conduit*inner*0.63*trim_fade);
        led = inner*(conduit*trim_fade*0.22+side_light*0.045);
    }
    ALBEDO = surface;
    EMISSION = glow_color.rgb * led;
    ROUGHNESS = theme == 2 ? 0.63 : 0.77;
    SPECULAR = 0.28;
}
