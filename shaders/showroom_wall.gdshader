shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Opaque stage paintings on the same wall meshes. The road and hazard
// materials are not affected by the new architectural silhouettes.
uniform int theme = 0;
uniform vec4 case_color : source_color;
uniform vec4 inset_color : source_color;
uniform vec4 trim_color : source_color;
uniform vec4 glow_color : source_color;
uniform sampler2D courtyard_view : source_color, filter_linear_mipmap, repeat_disable;
uniform float visual_quality = 1.0;
// Normalized periodic phase, advanced only with the live showroom.
uniform float ambient_phase = 0.0;
// Far lip, near lip and relative floor datum. Equal lips disable this set.
uniform vec3 chamber_frame = vec3(0.0);
varying vec3 wall_position;
varying flat vec3 bay_origin;
varying flat float scenery_focus;

float round_box(vec2 p, vec2 half_size, float r) {
    vec2 d = abs(p)-half_size+vec2(r);
    return length(max(d,vec2(0.0)))+min(max(d.x,d.y),0.0)-r;
}

float fill(float sdf, float aa) {
    return 1.0-smoothstep(-aa,aa,sdf);
}

void vertex() {
    wall_position = VERTEX;
    // In a MultiMesh the instance translation must travel from vertex to
    // fragment; the holder/model transform is common to the entire batch.
    bay_origin = MODEL_MATRIX[3].xyz;
    scenery_focus = 1.0;
    if (visual_quality >= 0.5) {
        // Art-directed shot sequence. Keep one backdrop quieter when the race
        // turns toward a hero view on the other flank. The chamber remains its
        // own continuous room, and the finish wall is a separate material.
        float lead_side = (theme == 1 ? -1.0 : 1.0) * sign(bay_origin.x);
        scenery_focus = 0.38;
        if (bay_origin.z > -22.0) {
            scenery_focus = lead_side > 0.0 ? 1.0 : 0.34;
        } else if (bay_origin.z > -47.0) {
            scenery_focus = 0.24;
        } else if (bay_origin.z < -97.0 && bay_origin.z > -135.0) {
            scenery_focus = lead_side < 0.0 ? 1.0 : 0.34;
        } else if (bay_origin.z < -164.0) {
            scenery_focus = 0.19;
        }
    }
}

void fragment() {
    vec2 p = vec2(wall_position.z,wall_position.y);
    float aa = max(0.018,min(0.48,max(fwidth(p.x),fwidth(p.y))*0.72));
    float z = bay_origin.z+p.x;
    float h = bay_origin.y+p.y-chamber_frame.z;
    float room = 0.0;
    if (visual_quality >= 0.5 && chamber_frame.y > chamber_frame.x) {
        room = smoothstep(chamber_frame.x,chamber_frame.x+4.4,z)*
            (1.0-smoothstep(chamber_frame.y-4.4,chamber_frame.y,z));
    }
    float detail = (1.0-smoothstep(0.10,0.43,aa))*step(0.5,visual_quality);
    float led = 0.0;
    float airlight = 0.0;
    float phase = 0.0;
    float window_mask = 0.0;
    if (visual_quality >= 0.5) {
        // Start adjacent wall bays at different points without another
        // varying, material instance, draw, or texture lookup.
        phase = ambient_phase*TAU+bay_origin.z*0.093+
            bay_origin.x*0.12;
    }
    vec3 surface = case_color.rgb * (0.77+smoothstep(-6.0,8.0,p.y)*0.27);
    if (theme == 0) {
        // Timber hall: a three-pane amber clerestory set over wood panelling.
        float section = round_box(p-vec2(0.0,0.40),vec2(5.35,6.35),0.22);
        float inner = fill(section+0.22,aa);
        surface = mix(surface,trim_color.rgb,fill(section,aa)*0.62);
        surface = mix(surface,inset_color.rgb,inner);
        float rail = max(fill(abs(p.y-0.60)-0.20,aa),fill(abs(p.y+3.0)-0.13,aa));
        float planks = fill(abs(fract(p.x*0.84+0.5)-0.5)/0.84-0.052,aa);
        surface *= 1.0-inner*planks*detail*0.23;
        surface = mix(surface,trim_color.rgb,inner*rail*0.70);
        vec2 window = p-vec2(0.0,3.54);
        float arch = round_box(window,vec2(4.62,2.52),0.54);
        float glazed = fill(arch+0.19,aa);
        float edge = fill(arch,aa)-glazed;
        float muntin = max(fill(abs(abs(window.x)-1.48)-0.105,aa),
            fill(abs(window.y+0.37)-0.098,aa));
        float daylight = 0.65-smoothstep(-2.2,2.3,window.y)*0.30;
        surface = mix(surface,case_color.rgb,edge*0.78);
        surface = mix(surface,mix(inset_color.rgb,glow_color.rgb,daylight),glazed);
        surface = mix(surface,trim_color.rgb,glazed*muntin*0.79);
        if (visual_quality >= 0.5) {
            // Diagonal leadwork fades smoothly before it aliases at distance.
            float lead = fill(abs(abs(window.x)-abs(window.y)*0.78-2.7)-0.044,aa);
            surface = mix(surface,trim_color.rgb,glazed*lead*detail*0.45);
            // Soft, diagonal leaf shadows crossing the clerestory and
            // fading into the lower timber; never reaching track surfaces.
            float drift = sin(phase)*0.82;
            float leaf = sin(window.x*0.98+window.y*0.77+drift)+
                sin(window.x*1.78-window.y*0.43-phase)*0.40;
            float pane = glazed*(1.0-muntin)*smoothstep(-2.2,-0.45,window.y);
            float spill = inner*smoothstep(-3.9,-1.35,window.y)*
                (1.0-smoothstep(-2.35,-1.15,window.y))*(1.0-rail);
            airlight = smoothstep(-0.15,0.96,leaf)*(pane*0.098+spill*0.068);
        }
        led = glazed*(1.0-muntin)*0.043;
        window_mask = glazed*(1.0-muntin);
    } else if (theme == 1) {
        // Ice observatory: large chamfered aperture with blue glacier facets;
        // faceted glass is baked into the surface, never transparent.
        vec2 q = p-vec2(0.0,1.10);
        float chamfer = max(max(abs(q.x)-5.20,abs(q.y)-6.25),
            (abs(q.x)*0.87+abs(q.y)*0.57)-6.49);
        float inner = fill(chamfer+0.23,aa);
        surface = mix(surface,trim_color.rgb,fill(chamfer,aa)*0.80);
        float strata = q.y+abs(q.x)*0.41;
        vec3 ice = mix(inset_color.rgb,glow_color.rgb,
            0.10+0.39*smoothstep(-3.2,5.8,strata));
        float face_a = fill(q.x+q.y*0.54+1.25,aa);
        float face_b = fill(-q.x+q.y*0.67+2.03,aa);
        ice *= 0.72+face_a*0.15+face_b*0.20;
        float ridge = max(fill(abs(q.x+q.y*0.54+1.25)-0.065,aa),
            fill(abs(-q.x+q.y*0.67+2.03)-0.055,aa));
        if (visual_quality >= 0.5) {
            float frost = fill(abs(abs(q.x)-abs(q.y+1.20)*0.36-1.6)-0.042,aa);
            ice = mix(ice,glow_color.rgb,frost*detail*0.15);
            // Two slow refraction waves cross, but remain bounded by the
            // frozen aperture and resolve as broad bands from the road.
            float ribbon_a = sin(q.x*0.83+q.y*0.59+phase);
            float ribbon_b = sin(-q.x*0.48+q.y*0.91-phase*2.0);
            float caustic = smoothstep(0.35,1.52,ribbon_a+ribbon_b);
            airlight = inner*caustic*(0.050+face_a*0.041+face_b*0.029)*
                smoothstep(-5.6,-2.5,q.y);
        }
        surface = mix(surface,ice,inner);
        surface = mix(surface,glow_color.rgb,inner*ridge*0.29);
        led = inner*(0.039+ridge*0.058)*smoothstep(-5.3,3.8,q.y);
        window_mask = inner*(1.0-ridge*0.35);
    } else {
        // Foundry: armored cladding, a deep radiator grille and copper pipes.
        vec2 q = p-vec2(0.0,0.43);
        float armor = max(max(abs(q.x)-5.30,abs(q.y)-6.15),
            abs(q.x)+abs(q.y)*0.74-8.20);
        float inside = fill(armor+0.23,aa);
        surface = mix(surface,trim_color.rgb,fill(armor,aa)*0.54);
        surface = mix(surface,inset_color.rgb,inside);
        float vent = round_box(q-vec2(0.0,0.35),vec2(4.45,3.18),0.31);
        float grille = fill(vent+0.19,aa)*inside;
        float pipes = fill(abs(abs(q.y-0.5)-4.21)-0.20,aa)*inside;
        float flute = fill(abs(fract((q.x+0.14)*0.58+0.5)-0.5)/0.58-0.26,aa);
        float hot = smoothstep(-1.3,2.8,q.y)*(1.0-flute)*grille;
        surface = mix(surface,trim_color.rgb,fill(vent,aa)*0.36*inside);
        surface = mix(surface,mix(case_color.rgb,trim_color.rgb,flute*0.34),grille);
        surface = mix(surface,glow_color.rgb,hot*0.35);
        surface = mix(surface,trim_color.rgb,pipes*0.74);
        if (visual_quality >= 0.5) {
            float join = fill(abs(fract(q.y*0.95+0.5)-0.5)/0.95-0.036,aa);
            surface = mix(surface,case_color.rgb,grille*flute*join*detail*0.64);
            // Heat lifts through the radiator behind the ribs. Stagger
            // each broad plume, without blinking like the race signals.
            float belly = sin(q.x*0.76+phase)*0.58;
            float rising = sin(q.y*1.06-phase*2.0+belly);
            float convection = smoothstep(-0.12,0.91,rising);
            airlight = convection*grille*(1.0-flute)*
                smoothstep(-2.6,0.95,q.y)*0.109;
        }
        led = hot*0.12+pipes*0.035;
        // An observation slit above the machinery, keeping the radiator below.
        float slit = fill(round_box(p-vec2(0.0,2.52),vec2(4.44,2.21),0.23),aa);
        window_mask = slit*inside*(1.0-pipes);
    }
    if (visual_quality >= 0.5) {
        // Use the existing architecture as a lightwell: broad baked contact
        // shadows anchor the cladding at its seams and foot, not the road.
        float seam = smoothstep(4.44,6.05,abs(p.x));
        float upper = smoothstep(6.6,9.5,p.y);
        float plinth = 1.0-smoothstep(-9.5,-5.7,p.y);
        float lightwell = (1.0-smoothstep(1.4,5.5,abs(p.x)))*
            (1.0-smoothstep(0.0,5.3,abs(p.y-2.0)));
        surface *= 1.0-max(0.20*seam,max(0.20*upper,0.31*plinth));
        surface = mix(surface,surface*1.12+glow_color.rgb*0.026,lightwell);
    }
    vec3 transmitted = vec3(0.0);
    if (visual_quality >= 0.5) {
        // Keep the horizon upright. Mirror the view on the opposite wall
        // and vary its crop a little between bays, without time-based shimmer.
        vec2 origin = theme == 0 ? vec2(0.0,3.54) :
            (theme == 1 ? vec2(0.0,1.10) : vec2(0.0,2.52));
        vec2 span = theme == 0 ? vec2(9.24,-5.04) :
            (theme == 1 ? vec2(10.4,-12.5) : vec2(8.9,-4.58));
        vec2 plate_uv = (p-origin) / span+vec2(0.5);
        plate_uv.x = mix(plate_uv.x,1.0-plate_uv.x,step(0.0,bay_origin.x));
        plate_uv.x = plate_uv.x*0.9+0.05+0.038*sin(bay_origin.z*0.17);
        vec2 plate_dx = dFdx(plate_uv);
        vec2 plate_dy = dFdy(plate_uv);
        // On transition bays, leave a readable dark silhouette instead of
        // showing the panorama in every module. The backdrop has no race cues.
        float scenic_glaze = smoothstep(0.30,1.0,scenery_focus);
        // Glacier's chamber uses the alpha of this same panorama. Skip
        // this RGB fetch on that path, including the narrow blend region.
        if (window_mask > 0.001 && room < 0.995 && scenic_glaze > 0.0 &&
                !(theme == 1 && room > 0.001)) {
            vec3 landscape = textureGrad(courtyard_view,plate_uv,plate_dx,plate_dy).rgb;
            // Color through glazing, not a practical light. Framing ribs,
            // safety paint and other materials stay intact.
            float glaze = theme == 1 ? 0.86 : 0.92;
            surface = mix(surface,landscape,window_mask*glaze*scenic_glaze);
            airlight = mix(airlight,airlight*0.38,window_mask);
            led = mix(led,led*0.40,window_mask);
            transmitted = landscape*window_mask*0.31*scenic_glaze;
        }
    }
    if (visual_quality >= 0.5) {
        // The soft shoulder of the picture frame stays in both lit and
        // closed bays; keep the lower cladding and rail overlap untouched.
        float recess = window_mask * (1.0-scenery_focus);
        surface = mix(surface,case_color.rgb*0.69,recess*0.81);
        led *= 0.25+0.75*scenery_focus;
        airlight *= scenery_focus;
    }
    if (visual_quality >= 0.5 && chamber_frame.y > chamber_frame.x) {
        vec2 gallery_uv = vec2((z-chamber_frame.x)/max(1.0,chamber_frame.y-chamber_frame.x),
            0.81-h*0.075);
        if (bay_origin.x >= 0.0) {
            gallery_uv.x = 1.0-gallery_uv.x;
        }
        vec2 gallery_dx = dFdx(gallery_uv);
        vec2 gallery_dy = dFdy(gallery_uv);
        if (room > 0.001) {
            // The silhouette belongs to the architecture mesh. The back plane
            // now reads as a single room, not repeated 12 m illustrated plaques.
            float plinth = 1.0-smoothstep(-1.0,1.9,h);
            float falloff = smoothstep(5.4,13.7,h);
            vec3 chamber = case_color.rgb;
            vec3 pocket = vec3(0.0);
            if (theme == 0) {
                // A continuous view out from the timber mill gallery.
                float opening = smoothstep(0.9,1.6,h)*(1.0-smoothstep(8.7,10.4,h));
                vec3 forest = textureGrad(courtyard_view,gallery_uv,gallery_dx,gallery_dy).rgb;
                float slat = fill(abs(fract(z/2.1)-0.5)*2.1-0.037,aa)*detail;
                vec3 oak = mix(case_color.rgb,inset_color.rgb,0.42+0.29*plinth);
                oak *= 1.0-slat*0.16;
                vec3 outdoors = mix(inset_color.rgb*0.62,forest*0.77,0.87);
                chamber = mix(oak,outdoors,opening);
                pocket = forest*opening*0.14;
            } else if (theme == 1) {
                // Project the rolled strata across the existing wall
                // bays in metres. Only the linear alpha of the same
                // courtyard texture is read; the panorama RGB is unchanged.
                vec2 frost_uv = vec2(z/19.6+(bay_origin.x > 0.0 ? 0.31 : 0.0),h/8.6);
                vec2 grad = vec2(sign(-bay_origin.x)*(chamber_frame.y-chamber_frame.x)/19.6,
                    -1.0/(0.075*8.6));
                float compacted = textureGrad(courtyard_view,fract(frost_uv),
                    gallery_dx*grad,gallery_dy*grad).a;
                float strata = h+sin((z+68.0)*0.18)*1.45+z*0.087;
                float shelf = fill(strata+2.25,aa);
                float snow = smoothstep(-5.0,4.0,strata);
                float milky = smoothstep(0.31,0.72,compacted);
                vec3 dark = mix(case_color.rgb*0.73,inset_color.rgb,0.17+snow*0.43);
                vec3 frost = mix(trim_color.rgb*0.86,glow_color.rgb,0.28);
                chamber = mix(dark,frost,(0.18+0.64*milky)*(0.72+snow*0.21));
                chamber = mix(chamber,case_color.rgb*0.47,max(shelf*0.73,falloff*0.37));
                // No light or heat tell: only a small static blue bounce
                // in the pale strata, high enough to leave the road clear.
                pocket = glow_color.rgb*(0.012+milky*0.033)*snow;
            } else {
                // The existing three service bays read as open smelting
                // halls. Everything here is material on the original wall,
                // not a light, pass, transparent window or moving hazard.
                float bay = fract((z+61.9)/10.8+0.5)*10.8-5.4;
                vec2 casing = vec2(bay,h-5.1);
                float hull = round_box(casing,vec2(4.65,3.54),0.58);
                float facade = fill(hull,aa);
                float niche = fill(hull+0.51,aa);
                float surround = max(facade-niche,0.0);
                float near_face = smoothstep(-1.0,2.50,casing.y);
                // Oxide-black structure opens onto a luminous center. The
                // lower plinth and the outside shoulder frame the main lane.
                vec3 steel = mix(case_color.rgb*0.42,inset_color.rgb*0.76,0.37+0.16*plinth);
                vec3 cold_iron = mix(case_color.rgb*0.57,vec3(0.13,0.13,0.19),0.19);
                vec3 cast_bevel = mix(cold_iron,trim_color.rgb,0.27+near_face*0.51);
                chamber = mix(steel,cast_bevel,surround);
                float view_angle = clamp((CAMERA_POSITION_WORLD.z-z)/
                    max(9.0,abs(CAMERA_POSITION_WORLD.x-bay_origin.x)),-1.7,1.7);
                vec2 recess = casing+vec2(view_angle*0.43,-0.23);
                float interior = round_box(recess,vec2(3.84,2.68),0.41);
                float inner_plane = fill(interior,aa);
                float duct_slot = abs(fract((recess.x+0.11)/1.32+0.5)-0.5)*1.32;
                float fin = fill(duct_slot-0.18,aa)*inner_plane;
                float fin_highlight = fill(abs(duct_slot-0.13)-0.05,aa)*inner_plane;

                // Wide vaulted heat shafts climb from a radiant hearth.
                // Two broad, static phase offsets create contrast in motion
                // without flicker or anything resembling a directional cue.
                float open_height = smoothstep(-2.68,-2.25,recess.y)*
                    (1.0-smoothstep(1.95,2.70,recess.y));
                float core = 1.0-smoothstep(0.54,3.75,abs(recess.x+0.23*recess.y));
                float draw_up = smoothstep(-2.20,-0.60,recess.y);
                float tier = smoothstep(0.25,2.42,recess.y);
                float plug = sin((recess.x+0.31*recess.y)*1.45+bay_origin.x*0.115);
                float shafts = (0.50+0.50*smoothstep(-0.15,0.77,plug))*open_height;
                float heat = inner_plane*core*shafts*(0.39+0.61*draw_up)*(1.0-fin*0.87);
                float mouth = inner_plane*core*fill(abs(recess.y+2.01)-0.32,aa);
                vec3 copper_light = mix(glow_color.rgb,vec3(0.87,0.34,0.098),0.50);
                vec3 amber_light = mix(copper_light,vec3(0.98,0.65,0.26),tier*0.61);
                vec3 back = mix(case_color.rgb*0.28,inset_color.rgb*0.70,open_height*0.59);
                back *= 1.0-fin*0.47;
                back = mix(back,amber_light,heat*0.61+mouth*0.38);
                back = mix(back,copper_light,fin_highlight*(0.15+core*0.21));
                chamber = mix(chamber,back,niche);
                // Warm reflected hood above, quieter plinth below.
                float lip = max(fill(hull+0.10,aa)-fill(hull+0.22,aa),0.0);
                float hood = (1.0-smoothstep(1.4,5.3,abs(casing.x)))*
                    smoothstep(1.8,3.6,casing.y)*(1.0-smoothstep(3.8,4.7,casing.y));
                chamber = mix(chamber,trim_color.rgb,lip*(0.43+near_face*0.34));
                chamber = mix(chamber,copper_light,hood*0.22);
                float shoulder = smoothstep(-0.15,0.58,h)*(1.0-smoothstep(1.47,1.82,h));
                chamber = mix(chamber,trim_color.rgb*0.62,shoulder*(1.0-0.72*facade));
                pocket = amber_light*niche*(heat*0.47+mouth*0.21)+copper_light*hood*0.12;
            }
            surface = mix(surface,chamber,room);
            led *= 1.0-room;
            airlight *= 1.0-room;
            transmitted = mix(transmitted,pocket,room);
        }
    }
    if (theme == 1 && visual_quality >= 0.5) {
        // Painted daylight follows the continuous ice shelf across mesh
        // bays. Oblique blues/lavenders separate the wall from the roadway.
        // Leave the rail height and lamp/track materials alone.
        float side = sign(bay_origin.x);
        float above = smoothstep(-1.85,3.8,h)*(1.0-smoothstep(12.4,17.0,h));
        float bend = 1.65*sin(z*0.095+side*1.17);
        float sheet = h+side*0.11*z+bend;
        float glancing = 0.5+0.5*sin(sheet*0.48);
        float shoulder = 0.5+0.5*sin(z*0.20+side*0.97);
        float daylight = above*(0.25+glancing*0.53+shoulder*0.22);
        float cool = smoothstep(0.13,0.84,glancing*0.62+shoulder*0.38);
        vec3 sky = mix(vec3(0.30,0.34,0.57),vec3(0.19,0.52,0.67),cool);
        float visible = 1.0-window_mask*scenery_focus*(1.0-room)*0.58;
        surface = mix(surface,surface*0.69+sky*0.31,daylight*visible*0.66);
        transmitted += sky*daylight*visible*(0.07+glancing*0.062);
    }
    ALBEDO = surface;
    EMISSION = glow_color.rgb * (led+airlight)+transmitted;
    ROUGHNESS = theme == 2 ? 0.69 : (theme == 1 ? 0.65 : 0.82);
    SPECULAR = 0.26;
}
