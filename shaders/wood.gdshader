shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 timber_color : source_color = vec4(0.75,0.53,0.33,1);
uniform sampler2D oak_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D oak_normal : hint_normal, repeat_enable, filter_linear_mipmap;
// A linear packed tile replaces both wood reads on non-timber courses.
uniform sampler2D road_surface : repeat_enable, filter_linear_mipmap;
uniform float grain_offset = 0.0;
// Road finish: timber (0), frost lacquer (1), brushed alloy (2).
// The showroom's original timber remains independent of the selected road.
uniform int surface_finish = 0;
uniform float visual_quality = 1.0;
varying vec3 local_pos;
varying flat vec4 deck_code;

void vertex() {
    local_pos = VERTEX;
    deck_code = INSTANCE_CUSTOM;
}

// Width is measured against the actual 1.315m deck panel. Soft derivatives
// fade small details before the pole of a mobile chase view aliases.
float seam_ink(float distance, float width, float footprint) {
    return 1.0-smoothstep(width-footprint, width+footprint, distance);
}
void fragment() {
    vec2 uv = vec2(local_pos.x*0.27+grain_offset, local_pos.z*0.16+grain_offset*0.4);
    if (surface_finish == 1) {
        uv *= vec2(0.72,1.08);
    } else if (surface_finish == 2) {
        uv *= vec2(1.16,0.55);
    }
    vec2 uv_dx = dFdx(uv);
    vec2 uv_dy = dFdy(uv);
    float detail = visual_quality < 0.5 ? 0.0 : 1.0-smoothstep(14.0,28.0,-VERTEX.z);
    NORMAL_MAP = vec3(0.5,0.5,1.0);
    NORMAL_MAP_DEPTH = 0.0;
    if (surface_finish == 0) {
        vec3 fibers = texture(oak_albedo,uv).rgb;
        ALBEDO = timber_color.rgb * mix(vec3(0.80),fibers*1.54,0.73);
        float phase_width = dot(abs(uv_dx)+abs(uv_dy),vec2(115.0,11.7));
        float filament_visibility = 1.0-smoothstep(0.65,3.141593,phase_width);
        float filament_roughness = 0.0;
        if (detail > 0.0) {
            NORMAL_MAP = textureGrad(oak_normal,uv,uv_dx,uv_dy).rgb;
            NORMAL_MAP_DEPTH = 0.27*detail;
            if (filament_visibility > 0.0) {
                float phase = uv.x * 115.0 + sin(uv.y * 9.0) * 1.3;
                filament_roughness = sin(phase)*0.045*detail*filament_visibility;
            }
        }
        ROUGHNESS = clamp(0.68 + filament_roughness + (1.0 - fibers.r) * 0.12, 0.53, 0.91);
        SPECULAR = 0.18;
    } else {
        vec3 tile = textureGrad(road_surface,uv,uv_dx,uv_dy).rgb;
        if (detail > 0.0) {
            vec2 xy = tile.gb*2.0-1.0;
            float nz = sqrt(max(1.0-dot(xy,xy),0.0));
            NORMAL_MAP = vec3(tile.gb,nz*0.5+0.5);
            NORMAL_MAP_DEPTH = detail * (surface_finish == 1 ? 0.16 : 0.20);
        }
        // Resolve main's polished/satin variation from the dedicated
        // packed pigment, never the timber sample. Fade it before mip
        // transitions can make distant specular highlights sparkle.
        float resolve = detail*(1.0-smoothstep(0.09,0.32,length(uv_dx)+length(uv_dy)));
        float polish_map = smoothstep(0.32,0.79,tile.r);
        if (surface_finish == 1) {
            ALBEDO = timber_color.rgb * (0.72 + tile.r*0.48);
            SPECULAR = 0.45;
            ROUGHNESS = clamp(mix(0.52,0.32,tile.r)-polish_map*resolve*0.075,0.28,0.53);
            CLEARCOAT = 0.18+polish_map*resolve*0.10;
        } else {
            ALBEDO = timber_color.rgb * (0.74 + tile.r*0.48);
            METALLIC = 0.34;
            SPECULAR = 0.36;
            ROUGHNESS = clamp(mix(0.63,0.42,tile.r)-(polish_map-0.5)*resolve*0.06,0.38,0.64);
        }
    }
    // Decorative finishes on the top of the instanced race deck only.
    // Property is carried on the plank, so perspective and curves cannot
    // slide these details against the physical board or its original paint.
    if (visual_quality >= 0.5 && abs(deck_code.a-0.625) < 0.018) {
        // The shared chamfered board has opposite face winding in GLES.
        // Match both horizontal crowns without changing its mesh/culling.
        float top = smoothstep(0.255,0.314,abs(local_pos.y));
        float ax = abs(local_pos.x);
        float az = abs(local_pos.z);
        float footprint_x = fwidth(local_pos.x)*0.66;
        float footprint_z = fwidth(local_pos.z)*0.66;
        float aa_x = clamp(footprint_x,0.009,0.105);
        float aa_z = clamp(footprint_z,0.012,0.26);
        float clarity = 1.0-smoothstep(0.057,0.27,footprint_x+footprint_z*0.44);
        float lane = deck_code.r;
        float border = step(0.93,abs(lane*2.0-1.0));
        float outside = local_pos.x*(lane < 0.5 ? -1.0 : 1.0);
        float station = deck_code.g;
        float stagger = deck_code.b;
        float faded = top*(0.66+0.34*clarity);
        float join_z = (stagger-0.36)*3.1 +
            (lane > 0.5 ? 2.92 : -2.96) + local_pos.x*0.18;
        float seam = seam_ink(abs(local_pos.z-join_z),0.025,aa_z) *
            (1.0-smoothstep(0.44,0.59,ax))*clarity;
        float cut_edge = smoothstep(0.46,0.65,ax);
        float lips = smoothstep(4.98,5.98,az);
        float interrupted = 1.0-smoothstep(0.19,0.25,
            abs(fract((local_pos.z+station)*0.57+stagger)-0.5));
        vec3 face = ALBEDO;
        float face_roughness = ROUGHNESS;
        if (surface_finish == 0) {
            // Routed wooden edges, staggered end grain and short brass
            // mortises on the two outermost planks. Clear inner wheel paths.
            float lacquer = seam_ink(abs(outside-0.46),0.122,aa_x)*border;
            float brass = seam_ink(abs(outside-0.45),0.042,aa_x) *
                (0.50+interrupted*0.50)*border*clarity;
            float shoulders = smoothstep(0.31,0.54,outside)*border;
            face *= 1.0-cut_edge*0.20-seam*0.33-lips*0.09-shoulders*0.19
                +stagger*0.05;
            face = mix(face,vec3(0.12,0.062,0.036),lacquer*0.77);
            face = mix(face,vec3(0.60,0.36,0.146),brass*0.87);
            face_roughness -= 0.11*brass;
        } else if (surface_finish == 1) {
            // Satin-blue dry plates. Silvery edges are deliberately not
            // emissive like the distinct darker slick slab and its cues.
            float enamel = seam_ink(abs(outside-0.465),0.118,aa_x)*border;
            float flange = seam_ink(abs(outside-0.50),0.035,aa_x)*border*clarity;
            float cross_join = seam_ink(abs(local_pos.z-(stagger*1.9-0.64)),0.052,aa_z) *
                smoothstep(0.21,0.43,outside)*border*clarity;
            face = mix(face,vec3(0.34,0.47,0.49),0.22+stagger*0.032);
            face *= 1.0-cut_edge*0.13-seam*0.25-lips*0.12;
            face = mix(face,vec3(0.08,0.18,0.23),enamel*0.84);
            face = mix(face,vec3(0.54,0.71,0.75),max(flange,cross_join)*0.72);
            face_roughness = max(face_roughness,0.43+0.10*cut_edge);
        } else {
            // Darker machined plate with inset copper shoulder sockets.
            float spine = seam_ink(abs(outside-0.45),0.111,aa_x)*border;
            float sockets = seam_ink(abs(outside-0.46),0.049,aa_x) *
                seam_ink(abs(fract(local_pos.z*0.46+stagger)-0.5),
                    0.077,aa_z*0.46)*border*clarity;
            float joint = seam_ink(abs(local_pos.z-join_z-0.08),0.059,aa_z) *
                (1.0-smoothstep(0.42,0.59,ax))*clarity;
            face *= 0.96-seam*0.24-joint*0.11-cut_edge*0.22-lips*0.11
                +stagger*0.13;
            face = mix(face,vec3(0.30,0.154,0.098),spine*0.80);
            face = mix(face,vec3(0.65,0.37,0.20),sockets*0.81);
            face_roughness -= sockets*0.11;
        }
        ALBEDO = mix(ALBEDO,face,faded);
        ROUGHNESS = mix(ROUGHNESS,clamp(face_roughness,0.31,0.92),faded);
    }
}
