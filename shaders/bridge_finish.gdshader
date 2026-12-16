shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Both surfaces keep the existing box, overlays and contact geometry.
// Texture and joint orientation follows the route; sampling along world Z
// keeps grain continuous when adjacent overlapping bridge spans turn.
uniform int theme = 0;
uniform bool guard = false;
uniform bool wayfinding_plate = false;
uniform bool wayfinding_detail = false;
uniform vec4 edge_metal : source_color;
uniform vec2 entry_exit = vec2(-48.0,-104.0);
uniform vec3 stations = vec3(-65.0,-80.0,-90.0);
uniform vec4 tint : source_color;
uniform vec4 casing : source_color;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 box_position;
varying vec3 box_normal;
varying float route_z;
varying flat float display_board;

float band(float x, float center, float half_width, float aa) {
    return 1.0 - smoothstep(max(0.0,half_width-aa),half_width+aa,abs(x-center));
}

void vertex() {
    box_position = VERTEX;
    box_normal = NORMAL;
    route_z = (MODEL_MATRIX * vec4(VERTEX,1.0)).z;
    display_board = (wayfinding_plate && wayfinding_detail) ?
        step(1.0,length(MODEL_MATRIX[0].xyz)) : 0.0;
}

void fragment() {
    vec3 n = abs(normalize(box_normal));
    float aa_x = max(0.003,fwidth(box_position.x)*0.8);
    float aa_y = max(0.004,fwidth(box_position.y)*0.8);
    if (wayfinding_plate) {
        // Etched plate rim and recessed heads on the same sign box. Keep
        // the sign's letter field flat and dark, no new sign or texture.
        float rim_x = band(abs(box_position.x),0.456,0.016,aa_x);
        float rim_y = band(abs(box_position.y),0.424,0.034,aa_y);
        float strike = max(rim_x,rim_y)*n.z;
        vec2 head_pos = vec2((abs(box_position.x)-0.398)*2.1,abs(box_position.y)-0.29);
        float rivet = (1.0-smoothstep(0.010,0.044,length(head_pos)))*n.z;
        ALBEDO = mix(tint.rgb*0.76,edge_metal.rgb,0.43*strike + 0.26*rivet);
        ROUGHNESS = 0.58;
        METALLIC = 0.20;
        if (wayfinding_detail && display_board > 0.5) {
            // Machined collars and bevels live entirely outside the
            // lettering. Keep both the embossed arrow and paint unchanged.
            vec2 p = abs(box_position.xy);
            float aa = max(aa_x,aa_y);
            float bevel = smoothstep(0.407-aa,0.48+aa,max(p.x,p.y))*n.z;
            float lip = max(band(p.x,0.476,0.014,aa_x),
                band(p.y,0.464,0.014,aa_y))*n.z;
            float socket = 1.0-smoothstep(0.047-aa,0.047+aa,length(head_pos));
            float cap = 1.0-smoothstep(0.030-aa,0.030+aa,length(head_pos));
            float head_slot = band(head_pos.y+0.38*head_pos.x,0.0,0.008,aa_y);
            vec3 bezel = mix(tint.rgb*0.58,edge_metal.rgb,0.19+lip*0.55);
            ALBEDO = mix(ALBEDO,bezel,bevel*0.82);
            ALBEDO = mix(ALBEDO,tint.rgb*0.40,socket*n.z*0.60);
            ALBEDO = mix(ALBEDO,edge_metal.rgb,cap*n.z*(0.66-head_slot*0.42));
            ROUGHNESS = mix(ROUGHNESS,0.40,max(lip,cap)*n.z);
        }
    } else if (guard) {
        float aa_z = max(0.03,fwidth(route_z)*0.8);
        float cap_exit = band(route_z,entry_exit.y+5.8,0.35,aa_z);
        float cap_entry = band(route_z,entry_exit.x-5.8,0.35,aa_z);
        vec3 at_gate = abs(vec3(route_z)-stations);
        float gate_rivet = 1.0-smoothstep(0.17,0.32+aa_z,min(at_gate.x,min(at_gate.y,at_gate.z)));
        float shoulder_cap = max(max(cap_exit,cap_entry),gate_rivet*0.70);
        float inset = band(box_position.y,-0.05,0.26,aa_y);
        float flange = max(band(box_position.y,0.39,0.058,aa_y),
                           band(box_position.y,-0.38,0.046,aa_y));
        float seam = band(box_position.z,0.0,0.025,max(0.006,fwidth(box_position.z)*0.65));
        float top = smoothstep(0.60,0.9,n.y) * step(0.0,box_normal.y);
        vec3 face = mix(casing.rgb * 0.9,tint.rgb * 0.47,inset);
        face = mix(face,tint.rgb * 0.78,flange*(1.0-0.65*seam));
        // Longitudinal accents stay in the cap and flange, not the
        // racing surface or independently timed gate/return paint.
        vec3 edge_finish = mix(face,tint.rgb*0.76,top);
        ALBEDO = mix(edge_finish,edge_metal.rgb*0.79,shoulder_cap*max(top,flange)*0.66);
        EMISSION = tint.rgb * (0.028*flange + 0.071*top);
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
        float span_seam = band(abs(box_position.z),0.427,0.021,
            max(0.006,fwidth(box_position.z)*0.65));
        float girder = band(box_position.y,0.27,0.06,aa_y)*n.x;
        vec3 fascia = mix(casing.rgb,tint.rgb*0.42,girder*(1.0-span_seam*0.75));
        ALBEDO = mix(fascia,surface,on_top);
        ROUGHNESS = theme == 0 ? 0.66 : (theme == 1 ? 0.32 : 0.49);
        METALLIC = theme == 2 ? 0.33 : 0.10;
    }
}
