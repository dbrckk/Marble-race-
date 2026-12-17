shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Both surfaces keep the existing box, overlays and contact geometry.
// Texture and joint orientation follows the route; sampling along world Z
// keeps grain continuous when adjacent overlapping bridge spans turn.
uniform int theme = 0;
uniform bool guard = false;
uniform bool guard_detail = false;
uniform bool deck_detail = false;
uniform sampler2D baked_deck : repeat_enable, filter_linear_mipmap;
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
varying vec3 guard_pigment;

float band(float x, float center, float half_width, float aa) {
    return 1.0 - smoothstep(max(0.0,half_width-aa),half_width+aa,abs(x-center));
}

void vertex() {
    box_position = VERTEX;
    box_normal = NORMAL;
    guard_pigment = COLOR.rgb;
    route_z = (MODEL_MATRIX * vec4(VERTEX,1.0)).z;
    display_board = (wayfinding_plate && wayfinding_detail) ?
        step(1.0,length(MODEL_MATRIX[0].xyz)) : 0.0;
    if (wayfinding_plate && wayfinding_detail) {
        float upright = VERTEX.y+0.5;
        if (display_board > 0.5) {
            // Machined board nose: the front is inset into a wider case
            // silhouette. The lettering remains on its original plane.
            float square = theme == 2 ? 0.08 : (theme == 1 ? 0.16 : 0.12);
            VERTEX.x *= (0.985-square*upright)*(1.0-0.042*(VERTEX.z+0.5));
            VERTEX.y *= 1.28-0.11*(VERTEX.z+0.5);
            if (theme == 1) {
                VERTEX.x += 0.045*upright;
            }
        } else {
            // A splayed boot and a visible tenon grow out of the same
            // twelve triangles, not a second plate or extra draw.
            float spread = theme == 0 ? 2.30 : (theme == 1 ? 2.56 : 2.70);
            VERTEX.x *= mix(spread,0.87,upright);
            VERTEX.z *= mix(1.43,0.92,upright);
        }
    }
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
            float lip = max(band(p.x,0.468,0.024,aa_x),
                band(p.y,0.447,0.030,aa_y))*n.z;
            float socket = 1.0-smoothstep(0.047-aa,0.047+aa,length(head_pos));
            float cap = 1.0-smoothstep(0.030-aa,0.030+aa,length(head_pos));
            float head_slot = band(head_pos.y+0.38*head_pos.x,0.0,0.008,aa_y);
            vec3 bezel = mix(tint.rgb*0.58,edge_metal.rgb,0.19+lip*0.55);
            ALBEDO = mix(ALBEDO,bezel,bevel*0.82);
            ALBEDO = mix(ALBEDO,tint.rgb*0.40,socket*n.z*0.60);
            ALBEDO = mix(ALBEDO,edge_metal.rgb,cap*n.z*(0.66-head_slot*0.42));
            ROUGHNESS = mix(ROUGHNESS,0.40,max(lip,cap)*n.z);
            EMISSION = edge_metal.rgb*lip*0.041;
        } else if (wayfinding_detail) {
            float cuff = 1.0-smoothstep(-0.33-aa_y,-0.28+aa_y,box_position.y);
            float joint = band(box_position.y,0.31,0.053,aa_y);
            float spine = band(abs(box_position.x),0.36,0.065,aa_x)*n.z;
            float metal = max(0.62*cuff,max(0.8*joint,0.43*spine));
            ALBEDO = mix(tint.rgb*0.90,edge_metal.rgb,metal);
            ROUGHNESS = mix(0.64,0.42,metal);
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
        if (guard_detail) {
            // Imported glTF vertex tints are linear. Keep the same color
            // under both rendering backends without using a second material.
            vec3 c = clamp(guard_pigment,vec3(0.0),vec3(1.0));
            vec3 srgb = mix(c*12.92,1.055*pow(c,vec3(0.416667))-0.055,
                step(vec3(0.0031308),c));
            vec3 pigment = OUTPUT_IS_SRGB ? srgb : c;
            float profile = smoothstep(0.24,0.43,box_position.y);
            float join = band(mod(-route_z,2.0),0.11,0.037,aa_z);
            float collar = shoulder_cap*max(top,flange);
            // The laid-in structural highlights stay dimmer than hazard
            // and direction paint. No point lights or transparent strips.
            ALBEDO = mix(pigment*(0.94+0.07*profile-0.18*join),
                edge_metal.rgb,0.22*collar);
            ROUGHNESS = theme == 0 ? 0.62-0.23*profile : 0.48-0.17*profile;
            EMISSION = pigment*(0.032+0.043*profile);
        }
    } else {
        vec2 uv = vec2(box_position.x*(theme == 0 ? 1.25 : 0.75)+0.5,-route_z*0.16);
        // The calibrated Cycles packed bake replaces, rather than adds to,
        // the existing surface read. Longitudinal phase is shared by spans.
        vec2 relief_uv = vec2(box_position.x*1.35+0.5,-route_z*0.26);
        vec2 relief_dx = dFdx(relief_uv);
        vec2 relief_dy = dFdy(relief_uv);
        vec3 packed_tile = vec3(0.52,0.5,0.5);
        float material_mark;
        if (deck_detail) {
            packed_tile = textureGrad(baked_deck,relief_uv,relief_dx,relief_dy).rgb;
            material_mark = clamp(0.54+(packed_tile.r-0.55)*1.45,0.22,0.84);
        } else {
            material_mark = texture(grain,uv).r;
        }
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
        if (deck_detail) {
            vec2 normal_xy = packed_tile.gb*2.0-1.0;
            float normal_z = sqrt(max(1.0-dot(normal_xy,normal_xy),0.0));
            NORMAL_MAP = vec3(packed_tile.gb,normal_z*0.5+0.5);
            NORMAL_MAP_DEPTH = on_top*0.27*fade;
            float a = abs(box_position.x);
            float aa_route = max(0.016,fwidth(route_z));
            float shoulder = smoothstep(0.265,0.404,a)*on_top;
            float fine = 1.0-smoothstep(0.06,0.22,aa_route);
            float flange = max(band(a,0.414,0.016,aa_x),band(a,0.472,0.011,aa_x));
            float cladding = band(abs(box_position.y),0.353,0.073,aa_y)*n.x;
            float longitudinal = -route_z;
            float segment = mod(longitudinal + floor(box_position.x*7.0+4.0)*0.46,2.04);
            float pitch_mark = min(mod(longitudinal,0.68),0.68-mod(longitudinal,0.68));
            float fixing = (1.0-smoothstep(0.013,0.032+aa_x,length(
                vec2((a-0.443)*1.38,pitch_mark*0.26))))*shoulder*fine;
            float shade_band;
            if (theme == 0) {
                float groove = band(abs(fract(box_position.x*6.9)-0.5),0.47,0.024,aa_x*6.9);
                float join = band(segment,0.17,0.036,aa_route);
                shade_band = (0.17*groove+0.29*join*fine)*on_top*fade;
                ROUGHNESS = mix(0.75,0.48,shoulder*(0.36+0.40*flange));
            } else if (theme == 1) {
                float facet = 0.5+0.5*sin((longitudinal+box_position.x*1.5)*5.6);
                float join = band(segment+box_position.x*0.78,0.45,0.055,aa_route);
                shade_band = (0.18*join*fine+0.085*facet)*on_top;
                ROUGHNESS = mix(0.44,0.30,clamp(material_mark,0.0,1.0));
            } else {
                float join = band(segment,0.27,0.080,aa_route);
                float channel = band(a,0.36,0.032,aa_x);
                shade_band = (0.27*join*fine+0.24*channel)*on_top*fade;
                ROUGHNESS = 0.58-0.13*shoulder;
            }
            ALBEDO *= 1.0-shade_band;
            ALBEDO = mix(ALBEDO,edge_metal.rgb*0.72,
                shoulder*(0.34*flange+0.28*fixing)+0.20*cladding);
        }
    }
}
