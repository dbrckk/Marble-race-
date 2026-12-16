shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Both surfaces keep the existing box, overlays and contact geometry.
// Texture and joint orientation follows the route; sampling along world Z
// keeps grain continuous when adjacent overlapping bridge spans turn.
uniform int theme = 0;
uniform bool guard = false;
uniform vec4 tint : source_color;
uniform vec4 casing : source_color;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 box_position;
varying vec3 box_normal;
varying float route_z;

float band(float x, float center, float half_width, float aa) {
    return 1.0 - smoothstep(max(0.0,half_width-aa),half_width+aa,abs(x-center));
}

void vertex() {
    box_position = VERTEX;
    box_normal = NORMAL;
    route_z = (MODEL_MATRIX * vec4(VERTEX,1.0)).z;
}

void fragment() {
    vec3 n = abs(normalize(box_normal));
    float aa_x = max(0.003,fwidth(box_position.x)*0.8);
    float aa_y = max(0.004,fwidth(box_position.y)*0.8);
    if (guard) {
        float inset = band(box_position.y,-0.05,0.26,aa_y);
        float flange = max(band(box_position.y,0.39,0.058,aa_y),
                           band(box_position.y,-0.38,0.046,aa_y));
        float seam = band(box_position.z,0.0,0.025,max(0.006,fwidth(box_position.z)*0.65));
        float top = smoothstep(0.60,0.9,n.y) * step(0.0,box_normal.y);
        vec3 face = mix(casing.rgb * 0.9,tint.rgb * 0.47,inset);
        face = mix(face,tint.rgb * 0.78,flange*(1.0-0.65*seam));
        ALBEDO = mix(face,tint.rgb * 0.86,top);
        // Keep strip dimmer than actual chevrons and marker arches.
        EMISSION = tint.rgb * (0.035*flange + 0.11*top);
        ROUGHNESS = mix(0.52,0.32,max(top,flange));
        METALLIC = theme == 2 ? 0.42 : 0.20;
    } else {
        vec2 uv = vec2(box_position.x*(theme == 0 ? 1.25 : 0.75)+0.5,-route_z*0.16);
        float material_mark = texture(grain,uv).r;
        float on_top = smoothstep(0.60,0.9,n.y) * step(0.0,box_normal.y);
        float border = band(abs(box_position.x),0.445,0.022,aa_x) * on_top;
        float ribs = theme == 0 ? band(abs(box_position.x),0.238,0.013,aa_x) : 0.0;
        float fade = 1.0 - smoothstep(0.045,0.17,aa_x);
        // Broad satin variation is not a racing line; precision paint keeps contrast.
        vec3 surface = tint.rgb * (0.82 + material_mark * (theme == 0 ? 0.40 : 0.26));
        surface = mix(surface,casing.rgb,(border*0.44 + ribs*0.4*on_top)*fade);
        ALBEDO = mix(casing.rgb,surface,on_top);
        ROUGHNESS = theme == 0 ? 0.66 : (theme == 1 ? 0.32 : 0.49);
        METALLIC = theme == 2 ? 0.33 : 0.10;
    }
}
