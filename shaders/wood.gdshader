shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 timber_color : source_color = vec4(0.75,0.53,0.33,1);
uniform sampler2D oak_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D oak_normal : hint_normal, repeat_enable, filter_linear_mipmap;
// A linear packed tile replaces both wood reads on non-timber courses.
uniform sampler2D road_surface : repeat_enable, filter_linear_mipmap;
// Blender bake: linear R pigment, signed tangent normal XY in G and B.
// Only main road materials bind it; Economy retains the legacy source.
uniform sampler2D baked_deck : repeat_enable, filter_linear_mipmap;
uniform bool has_baked_deck = false;
// Linear Cycles-baked R material relief, G broad keyline, B metal shoulder.
// Only marked main-road instances bind the optional outer-edge atlas.
uniform sampler2D race_edge_map : repeat_enable, filter_linear_mipmap;
uniform bool has_race_edge = false;
uniform vec4 race_edge_ink : source_color;
uniform float race_edge_centers[18];
// Bypass side, fork center, merge center and actual finish crossing.
uniform vec4 race_edge_protection = vec4(1.0,-52.0,-104.0,-185.0);
// Cycles-baked diffuser shadows in linear grayscale. Only the matching
// track uses this texture, and never in Economy or on showroom wood.
uniform sampler2D pendant_projection : filter_linear_mipmap, repeat_disable;
uniform bool has_pendant_projection = false;
uniform vec4 pendant_tint : source_color = vec4(1.0);
uniform vec3 pendant_stations = vec3(7.5,25.0,7.0);
uniform float grain_offset = 0.0;
// Road finish: timber (0), frost lacquer (1), brushed alloy (2).
// The showroom's original timber remains independent of the selected road.
uniform int surface_finish = 0;
uniform float visual_quality = 1.0;
uniform vec4 grid_row_centers = vec4(0.0);
uniform float grid_line_center = 0.0;
uniform int grid_signal_stage = -1;
varying vec3 local_pos;
varying flat vec4 deck_code;
varying vec2 deck_world;

void vertex() {
    local_pos = VERTEX;
    deck_code = INSTANCE_CUSTOM;
    deck_world = vec2(0.0);
    if (abs(deck_code.a-0.625) < 0.018 &&
            (deck_code.g < 0.024 || (visual_quality >= 0.5 &&
                (has_pendant_projection || has_race_edge)))) {
        deck_world = (MODEL_MATRIX*vec4(VERTEX,1.0)).xz;
    }
}

// Width is measured against the actual 1.315m deck panel. Soft derivatives
// fade small details before the pole of a mobile chase view aliases.
float seam_ink(float distance, float width, float footprint) {
    return 1.0-smoothstep(width-footprint, width+footprint, distance);
}
// Signed rounded/chamfered tile silhouette; no texture or added draw.
float grid_plate(vec2 p, vec2 r, float cut) {
    vec2 d = abs(p)-r;
    return max(max(d.x,d.y),dot(d,vec2(0.707107))+cut);
}

// Release is a solid, forward chevron in each socket. During the
// countdown the same area shows a straight bar, so hue is not the cue.
float start_release_mark(vec2 at, vec2 fw) {
    float station = abs(at.x);
    vec2 tile = vec2(mod(station,1.76)-0.88,at.y);
    float arms = seam_ink(abs(tile.y+0.094-abs(tile.x)*0.43),0.047,fw.y);
    return arms*(1.0-smoothstep(0.39-fw.x,0.51+fw.x,abs(tile.x)));
}

vec4 starting_grid(vec2 p, float top) {
    vec3 ivory = vec3(0.84,0.70,0.48);
    vec3 edge = vec3(0.56,0.34,0.159);
    vec3 socket = vec3(0.24,0.15,0.09);
    float cut = 0.036;
    if (surface_finish == 1) {
        ivory = vec3(0.67,0.87,0.91);
        edge = vec3(0.29,0.54,0.64);
        socket = vec3(0.13,0.23,0.28);
        cut = 0.064;
    } else if (surface_finish == 2) {
        ivory = vec3(0.90,0.63,0.44);
        edge = vec3(0.58,0.28,0.16);
        socket = vec3(0.19,0.126,0.15);
        cut = 0.052;
    }
    vec2 fw = clamp(fwidth(p)*0.66,vec2(0.006),vec2(0.139));
    float aa = max(fw.x,fw.y);
    // The thin authored racing line is separate from slot paint and
    // remains inside the initial board, at the existing tower station.
    if (p.y < 3.2) {
        vec2 at = vec2(p.x-grid_line_center,p.y-2.25);
        float rail = 1.0-smoothstep(-aa,aa,grid_plate(at,vec2(5.43,0.21),0.025));
        float bar = 1.0-smoothstep(0.115-fw.y,0.115+fw.y,abs(at.y));
        float spacing = surface_finish == 1 ? 0.54 : 0.39;
        float brick = (at.x+5.46)/spacing + (at.y < 0.0 ? 0.0 : 0.50);
        float grout = smoothstep(0.055,0.13,abs(fract(brick+0.5)-0.5));
        float checker = mod(floor(brick),2.0);
        float joint = max(grout*mix(0.69,1.0,checker),0.50);
        joint = mix(0.84,joint,1.0-smoothstep(0.043,0.12,fw.x));
        vec3 stripe = mix(edge,ivory*joint,bar);
        // GO replaces the amber rectangles with directional shapes,
        // including in Economy. Reuse the physical plank's shading pass.
        if (grid_signal_stage == 0) {
            float mark = start_release_mark(at,fw)*rail;
            stripe = mix(edge*0.40,vec3(0.78,1.0,0.90),mark);
        } else if (visual_quality >= 0.5) {
            float station = abs(at.x);
            float slot = floor(station/1.76);
            vec2 tile = vec2(mod(station,1.76)-0.88,at.y);
            float trim = 1.0-smoothstep(-aa,aa,grid_plate(tile,vec2(0.66,0.181),0.024));
            float lens = 1.0-smoothstep(-aa,aa,grid_plate(tile,vec2(0.58,0.150),0.034));
            float lit = step(slot+1.0,float(grid_signal_stage));
            vec3 core = vec3(1.0,0.67,0.29);
            float bevel = 0.83+0.17*smoothstep(-0.15,0.13,tile.y);
            stripe = mix(stripe,edge*0.68,trim*0.81);
            stripe = mix(stripe,mix(socket*1.35,core*bevel,lit),lens*0.88);
        }
        return vec4(stripe,top*rail);
    }

    int row = int(clamp(round((12.2-p.y)/1.12),0.0,3.0));
    float x = p.x-grid_row_centers[row];
    float lane = round(x/1.36+3.5);
    // Spawn IDs 24..29 occupy lanes 3,0,5,2,7,4 in the back row.
    if (lane < 0.0 || lane > 7.0 || (row == 3 && (lane == 1.0 || lane == 6.0))) {
        return vec4(0.0);
    }
    vec2 bay = vec2(x-(lane-3.5)*1.36,p.y-(12.2-float(row)*1.12));
    float case_dist = grid_plate(bay,vec2(0.503,0.402),cut);
    float board = 1.0-smoothstep(-aa,aa,case_dist);
    float hollow = 1.0-smoothstep(-aa,aa,grid_plate(bay,vec2(0.427,0.326),cut));
    float frame = max(0.0,board-hollow);
    // Distinct ceramic noses in front of the frozen marbles; short side
    // shoulders keep each slot legible when the central paint is hidden.
    float nose = 1.0-smoothstep(-fw.y,fw.y,abs(bay.y+0.356)-0.047);
    nose *= 1.0-smoothstep(0.35-fw.x,0.46+fw.x,abs(bay.x));
    float heels = (1.0-smoothstep(0.10,0.22,abs(bay.y-0.27)))*frame;
    float mark = max(nose,heels*0.56);
    vec3 plate = mix(socket,edge,frame*0.94);
    if (visual_quality >= 0.5) {
        float keyed = seam_ink(abs(abs(bay.x)-0.467),0.016,fw.x)*frame
            *(1.0-smoothstep(0.24,0.34,abs(bay.y)));
        float release_strip = seam_ink(abs(bay.y-0.18),0.024,fw.y)
            *(1.0-smoothstep(0.19,0.32,abs(bay.x)))*hollow;
        vec3 pit_metal = surface_finish == 1 ? vec3(0.27,0.46,0.53) :
            (surface_finish == 2 ? vec3(0.47,0.26,0.144) : vec3(0.37,0.26,0.145));
        plate = mix(plate,pit_metal,keyed*0.89+release_strip*0.48);
    }
    plate = mix(plate,ivory,mark*0.92);
    return vec4(plate,top*board*(0.58+max(frame,mark)*0.39));
}

float edge_center(float z, int module) {
    // At the two module lips both neighbors evaluate the same continuous
    // interpolation, inside the existing ±1.4m overlap skirt.
    float station_z = 8.0-float(module)*12.0;
    float dz = z-station_z;
    float center = race_edge_centers[module];
    if (dz > 4.65 && module > 0) {
        return mix(center,race_edge_centers[max(0,module-1)],smoothstep(4.65,7.35,dz));
    }
    if (dz < -4.65 && module < 17) {
        return mix(center,race_edge_centers[min(17,module+1)],smoothstep(4.65,7.35,-dz));
    }
    return center;
}

float protected_gap(float z,float far_lip,float near_lip) {
    return smoothstep(far_lip-2.0,far_lip,z)*(1.0-smoothstep(near_lip,near_lip+2.0,z));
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
    bool use_bake = has_baked_deck && visual_quality >= 0.5;
    if (surface_finish == 0 && use_bake) {
        vec3 tile = textureGrad(baked_deck,uv,uv_dx,uv_dy).rgb;
        if (detail > 0.0) {
            vec2 packed_xy = tile.gb*2.0-1.0;
            float nz = sqrt(max(1.0-dot(packed_xy,packed_xy),0.0));
            NORMAL_MAP = vec3(tile.gb,nz*0.5+0.5);
            NORMAL_MAP_DEPTH = detail*0.26;
        }
        // Broad amber/dark growth bands sit under a quiet satin coat.
        // They do not throw a white hotspot over thin warning paint.
        float grain = tile.r-0.58;
        ALBEDO = timber_color.rgb*(0.99+grain*0.86);
        ALBEDO = mix(ALBEDO,ALBEDO*vec3(1.10,0.93,0.77),
            clamp(0.18+grain*0.52,0.03,0.32));
        ROUGHNESS = clamp(0.72-grain*0.46,0.54,0.91);
        SPECULAR = 0.19;
    } else if (surface_finish == 0) {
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
        vec3 tile;
        if (use_bake) {
            tile = textureGrad(baked_deck,uv,uv_dx,uv_dy).rgb;
        } else {
            tile = textureGrad(road_surface,uv,uv_dx,uv_dy).rgb;
        }
        if (detail > 0.0) {
            vec2 xy = tile.gb*2.0-1.0;
            float nz = sqrt(max(1.0-dot(xy,xy),0.0));
            NORMAL_MAP = vec3(tile.gb,nz*0.5+0.5);
            NORMAL_MAP_DEPTH = detail * (surface_finish == 1 ?
                (use_bake ? 0.21 : 0.16) : (use_bake ? 0.26 : 0.20));
        }
        // Resolve main's polished/satin variation from the dedicated
        // packed pigment, never the timber sample. Fade it before mip
        // transitions can make distant specular highlights sparkle.
        float resolve = detail*(1.0-smoothstep(0.09,0.32,length(uv_dx)+length(uv_dy)));
        float center = surface_finish == 1 ? 0.562 : 0.566;
        float gain = surface_finish == 1 ? 1.65 : 1.51;
        float pigment = use_bake ? clamp(center+(tile.r-center)*gain,0.22,0.90) : tile.r;
        float polish_map = smoothstep(0.32,0.79,pigment);
        if (surface_finish == 1) {
            ALBEDO = timber_color.rgb * (0.72 + pigment*0.48);
            SPECULAR = 0.45;
            ROUGHNESS = clamp(mix(0.52,0.32,pigment)-polish_map*resolve*0.075,0.28,0.53);
            CLEARCOAT = 0.18+polish_map*resolve*0.10;
            if (use_bake) {
                // Darker blue for dense ice; pale, matte interiors for trapped
                // bubbles. Same packed pigment, never an extra texture read.
                // Keep all warning paint and the grip slab independently shaded.
                float cloudy = smoothstep(0.28,0.84,pigment);
                vec3 transmission = mix(vec3(0.55,0.80,1.02),vec3(1.20,1.18,1.09),cloudy);
                ALBEDO *= transmission;
                ROUGHNESS = mix(0.34,0.57,cloudy)-resolve*0.03;
                CLEARCOAT = mix(0.29,0.12,cloudy);
                SPECULAR = 0.42;
            }
        } else {
            ALBEDO = timber_color.rgb * (0.74 + pigment*0.48);
            METALLIC = 0.34;
            SPECULAR = 0.36;
            ROUGHNESS = clamp(mix(0.63,0.42,pigment)-(polish_map-0.5)*resolve*0.06,0.38,0.64);
            if (use_bake) {
                // Heat tone from the same packed pigment, never a second
                // sample. Blued shadows and soft bright roller paths stay
                // well below the separately-authored gate and edge paint.
                float burnish = smoothstep(0.33,0.82,pigment);
                vec3 temper = mix(vec3(0.86,0.93,1.02),vec3(1.08,1.00,0.94),burnish);
                ALBEDO *= temper*(0.91+0.19*burnish);
                METALLIC = 0.38;
                SPECULAR = 0.34;
                ROUGHNESS = clamp(0.69-0.24*burnish-polish_map*resolve*0.045,0.40,0.69);
            }
        }
    }
    vec3 inlay_bounce = vec3(0.0);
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
        // Instance-flat lane: the eight inner planks have no shoulder
        // hardware, so a whole primitive can skip this material work.
        bool outer_band = abs(lane*2.0-1.0) >= 0.93;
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

        vec3 face = ALBEDO;
        float face_roughness = ROUGHNESS;
        if (surface_finish == 0) {
            // Routed wooden edges, staggered end grain and short brass
            // mortises on the two outermost planks. Clear inner wheel paths.
            float shoulders = 0.0;
            if (outer_band) {
                shoulders = smoothstep(0.31,0.54,outside);
            }
            face *= 1.0-cut_edge*0.20-seam*0.33-lips*0.09-shoulders*0.19
                +stagger*0.05;
            if (outer_band) {
                float interrupted = 1.0-smoothstep(0.19,0.25,
                    abs(fract((local_pos.z+station)*0.57+stagger)-0.5));
                float lacquer = seam_ink(abs(outside-0.46),0.122,aa_x);
                float brass = seam_ink(abs(outside-0.45),0.042,aa_x) *
                    (0.50+interrupted*0.50)*clarity;
                face = mix(face,vec3(0.12,0.062,0.036),lacquer*0.77);
                face = mix(face,vec3(0.60,0.36,0.146),brass*0.87);
                face_roughness -= 0.11*brass;
            }
        } else if (surface_finish == 1) {
            // Satin-blue dry plates. Silvery edges are deliberately not
            // emissive like the distinct darker slick slab and its cues.
            face = mix(face,vec3(0.34,0.47,0.49),0.22+stagger*0.032);
            face *= 1.0-cut_edge*0.13-seam*0.25-lips*0.12;
            if (outer_band) {
                float enamel = seam_ink(abs(outside-0.465),0.118,aa_x);
                float flange = seam_ink(abs(outside-0.50),0.035,aa_x)*clarity;
                float cross_join = seam_ink(abs(local_pos.z-(stagger*1.9-0.64)),0.052,aa_z) *
                    smoothstep(0.21,0.43,outside)*clarity;
                face = mix(face,vec3(0.08,0.18,0.23),enamel*0.84);
                face = mix(face,vec3(0.54,0.71,0.75),max(flange,cross_join)*0.72);
            }
            face_roughness = max(face_roughness,0.43+0.10*cut_edge);
        } else {
            // Darker machined plate with inset copper shoulder sockets.
            float joint = seam_ink(abs(local_pos.z-join_z-0.08),0.059,aa_z) *
                (1.0-smoothstep(0.42,0.59,ax))*clarity;
            face *= 0.96-seam*0.24-joint*0.11-cut_edge*0.22-lips*0.11
                +stagger*0.13;
            if (use_bake) {
                // Quiet dark joints contrast broad stock-to-stock tone, not
                // a new race sign, light source or groove through the lane.
                face *= 1.0+(stagger-0.45)*0.16;
                face_roughness += cut_edge*0.040+joint*0.035;
            }
            if (outer_band) {
                float spine = seam_ink(abs(outside-0.45),0.111,aa_x);
                float sockets = seam_ink(abs(outside-0.46),0.049,aa_x) *
                    seam_ink(abs(fract(local_pos.z*0.46+stagger)-0.5),
                        0.077,aa_z*0.46)*clarity;
                face = mix(face,vec3(0.30,0.154,0.098),spine*0.80);
                face = mix(face,vec3(0.65,0.37,0.20),sockets*0.81);
                face_roughness -= sockets*0.11;
            }
        }
        if (outer_band && use_bake) {
            // Fixed hardware marks, not an arrow or a suggested route.
            // These stamped heads belong outside the steering corridor.
            float position_in_repeat = (fract(local_pos.z*0.47+stagger)-0.5)*2.12;
            vec2 stamp_at = vec2(outside-0.49,position_in_repeat);
            float stamp_width = aa_x+aa_z*0.42;
            float radius = length(stamp_at*vec2(1.0,0.81));
            float disk = 1.0-smoothstep(0.065-stamp_width,0.065+stamp_width,radius);
            float bezel = 1.0-smoothstep(0.093-stamp_width,0.093+stamp_width,radius);
            float pin = clarity*max(0.0,1.0-stamp_width*4.4);
            vec3 plate = surface_finish == 0 ? vec3(0.46,0.24,0.103) :
                (surface_finish == 1 ? vec3(0.43,0.59,0.65) : vec3(0.46,0.25,0.158));
            face = mix(face,face*0.59,bezel*pin*0.84);
            face = mix(face,plate*(0.83+0.17*smoothstep(-0.027,0.057,stamp_at.x-stamp_at.y)),
                disk*pin*0.82);
            face_roughness = mix(face_roughness,0.48,disk*pin*0.57);
        }
        if (has_race_edge && abs(lane*2.0-1.0) > 0.72) {
            int module = int(clamp(round(station*18.0),0.0,17.0));
            float z = deck_world.y;
            float across = deck_world.x-edge_center(z,module);
            float strip_v = (6.45-abs(across))/1.08;
            vec2 trim_uv = vec2(z/7.6,strip_v);
            vec2 trim_dx = dFdx(trim_uv);
            vec2 trim_dy = dFdy(trim_uv);
            float coverage = smoothstep(0.0,0.14,strip_v)*
                (1.0-smoothstep(0.87,1.0,strip_v));
            // No compositing over the grid, finish or the side that opens
            // to the bridge. The alternate lane's cues keep their priority.
            coverage *= (1.0-smoothstep(-5.4,-1.0,z))*
                smoothstep(race_edge_protection.w+4.0,race_edge_protection.w+8.0,z);
            if (sign(across) == race_edge_protection.x) {
                float fork = protected_gap(z,race_edge_protection.y-4.0,race_edge_protection.y+7.0);
                float join = protected_gap(z,race_edge_protection.z-4.0,race_edge_protection.z+11.5);
                coverage *= 1.0-max(fork,join);
            }
            if (coverage > 0.001) {
                vec3 marks = textureGrad(race_edge_map,trim_uv,trim_dx,trim_dy).rgb;
                float key = marks.g*coverage;
                vec3 inlay = race_edge_ink.rgb*(0.78+marks.r*0.21+marks.b*0.11);
                face = mix(face,face*0.53,coverage*(0.56+marks.b*0.22));
                face = mix(face,inlay,key*0.93);
                // A fixed material bounce holds neutral trim in deep casts.
                // Its brightness stays below the bloom and warning palette.
                inlay_bounce = inlay*key*0.10*top;
                face_roughness = mix(face_roughness,0.63,coverage*0.84);
            }
        }
        ALBEDO = mix(ALBEDO,face,faded);
        ROUGHNESS = mix(ROUGHNESS,clamp(face_roughness,0.31,0.92),faded);
    }
    vec3 bounced_light = inlay_bounce;
    if (visual_quality >= 0.5 && has_pendant_projection && abs(deck_code.a-0.625) < 0.018) {
        // Anchor to the actual fixture row, not each board's UV. The same
        // eight physical lamps remain shadowless; this is one optional read
        // on the already lit planks, with softly filtered distant edges.
        float station = clamp(round((pendant_stations.x-deck_world.y)/pendant_stations.y),
            0.0,pendant_stations.z);
        vec2 shift = vec2(deck_world.x,deck_world.y-pendant_stations.x+
            station*pendant_stations.y);
        vec2 stamp_uv = shift/vec2(11.6,13.4)+vec2(0.5);
        // Alternate physical fixture orientation without another asset.
        stamp_uv.x = mix(stamp_uv.x,1.0-stamp_uv.x,mod(station,2.0));
        vec2 gobo_dx = dFdx(stamp_uv);
        vec2 gobo_dy = dFdy(stamp_uv);
        float attenuation = (1.0-smoothstep(29.0,56.0,-VERTEX.z))*
            smoothstep(0.275,0.322,abs(local_pos.y));
        if (attenuation > 0.001 && all(lessThan(abs(stamp_uv-vec2(0.5)),vec2(0.5)))) {
            float irradiance = textureGrad(pendant_projection,stamp_uv,gobo_dx,gobo_dy).r;
            irradiance *= attenuation * mix(0.88,1.0,step(1.5,visual_quality));
            // Warm or cool bounce only adds light. No dark bands, specular
            // glare, emission geometry or markings that look like hazards.
            bounced_light += ALBEDO*pendant_tint.rgb*irradiance*0.40;
            ALBEDO += ALBEDO*pendant_tint.rgb*irradiance*0.36;
        }
    }
    // Section zero alone carries the real start grid. It remains opaque
    // and legible in Economy, without extending this work along the course.
    if (abs(deck_code.a-0.625) < 0.018 && deck_code.g < 0.024 &&
            abs(local_pos.y) > 0.30) {
        float crown = smoothstep(0.301,0.323,abs(local_pos.y));
        vec4 paint = starting_grid(deck_world,crown);
        ALBEDO = mix(ALBEDO,paint.rgb,paint.a);
        bounced_light *= 1.0-paint.a;
        if (visual_quality >= 0.5 && grid_signal_stage >= 0 && deck_world.y < 3.2) {
            // The finish area and danger markings cannot receive this glow.
            // Emission is restricted to the same start stripe's inset lenses.
            float from_center = abs(deck_world.x-grid_line_center);
            float slot = floor(from_center/1.76);
            float tile = abs(mod(from_center,1.76)-0.88);
            float light_mask = (1.0-smoothstep(0.51,0.61,tile))*
                (1.0-smoothstep(0.09,0.15,abs(deck_world.y-2.25)));
            float lit = step(slot+1.0,float(grid_signal_stage));
            if (grid_signal_stage == 0) {
                vec2 at = vec2(deck_world.x-grid_line_center,deck_world.y-2.25);
                vec2 fw = clamp(fwidth(deck_world)*0.66,vec2(0.006),vec2(0.139));
                light_mask = start_release_mark(at,fw);
                lit = 1.0;
            }
            bounced_light += paint.rgb*(0.39*paint.a*light_mask*lit);
        }
        ROUGHNESS = mix(ROUGHNESS,0.58,paint.a);
        METALLIC *= 1.0-paint.a;
        NORMAL_MAP_DEPTH *= 1.0-paint.a*0.75;
    }
    EMISSION = bounced_light;
}
