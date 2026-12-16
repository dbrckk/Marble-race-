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
varying vec3 wall_position;

float round_box(vec2 p, vec2 half_size, float r) {
    vec2 d = abs(p)-half_size+vec2(r);
    return length(max(d,vec2(0.0)))+min(max(d.x,d.y),0.0)-r;
}

float fill(float sdf, float aa) {
    return 1.0-smoothstep(-aa,aa,sdf);
}

void vertex() {
    wall_position = VERTEX;
}

void fragment() {
    vec2 p = vec2(wall_position.z,wall_position.y);
    float aa = max(0.018,min(0.48,max(fwidth(p.x),fwidth(p.y))*0.72));
    float detail = (1.0-smoothstep(0.10,0.43,aa))*step(0.5,visual_quality);
    float led = 0.0;
    float airlight = 0.0;
    float phase = 0.0;
    float window_mask = 0.0;
    if (visual_quality >= 0.5) {
        // Start adjacent wall bays at different points without another
        // varying, material instance, draw, or texture lookup.
        phase = ambient_phase*TAU+MODEL_MATRIX[3].z*0.093+
            MODEL_MATRIX[3].x*0.12;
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
        plate_uv.x = mix(plate_uv.x,1.0-plate_uv.x,step(0.0,MODEL_MATRIX[3].x));
        plate_uv.x = plate_uv.x*0.9+0.05+0.038*sin(MODEL_MATRIX[3].z*0.17);
        vec2 plate_dx = dFdx(plate_uv);
        vec2 plate_dy = dFdy(plate_uv);
        if (window_mask > 0.001) {
            vec3 landscape = textureGrad(courtyard_view,plate_uv,plate_dx,plate_dy).rgb;
            // Color through glazing, not a practical light. Framing ribs,
            // safety paint and other materials stay intact.
            float glaze = theme == 1 ? 0.86 : 0.92;
            surface = mix(surface,landscape,window_mask*glaze);
            airlight = mix(airlight,airlight*0.38,window_mask);
            led = mix(led,led*0.40,window_mask);
            transmitted = landscape*window_mask*0.31;
        }
    }
    ALBEDO = surface;
    EMISSION = glow_color.rgb * (led+airlight)+transmitted;
    ROUGHNESS = theme == 2 ? 0.69 : (theme == 1 ? 0.65 : 0.82);
    SPECULAR = 0.26;
}
