shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Three ceilings, one existing opaque roof mesh and unchanged cutaway.
uniform int theme = 0;
uniform vec4 main_color : source_color;
uniform vec4 recess_color : source_color;
uniform vec4 band_color : source_color;
uniform float visual_quality = 0.0;
// Same normalized room phase as the wall panels.
uniform float ambient_phase = 0.0;
// Roof-local Z center, station spacing and last actual pendant index.
uniform vec3 fixture_layout = vec3(87.5,25.0,7.0);
varying vec3 roof_local;

void vertex() {
    roof_local = VERTEX;
}

float stripe(float v, float width, float aa) {
    return 1.0-smoothstep(width,width+aa,abs(v));
}

float coffer(vec2 p,vec2 size,float r) {
    vec2 d = abs(p)-size+vec2(r);
    return length(max(d,vec2(0.0)))+min(max(d.x,d.y),0.0)-r;
}

float ceiling_fill(float d,float aa) {
    return 1.0-smoothstep(-aa,aa,d);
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
    vec3 bounced = vec3(0.0);
    // Matches the eight existing pendants: local Z is world Z + 80.
    // These are static painted bounces, not shadowed lights or extra geometry.
    // Leave the original opaque surface untouched in Economy.
    if (visual_quality >= 0.5) {
        float station = clamp(round((fixture_layout.x-p.y)/fixture_layout.y),0.0,fixture_layout.z);
        float offset = abs(p.y-(fixture_layout.x-station*fixture_layout.y));
        float eave = smoothstep(13.0,18.3,x);
        float along = 1.0-smoothstep(1.4,11.0,offset);
        float spread = 1.0-smoothstep(1.3,14.2,x);
        float pool = spread*along;
        float contact = beam*0.11+eave*0.32;
        vec3 practical = mix(band_color.rgb,vec3(0.42,0.22,0.075),0.42);
        float phase = ambient_phase*TAU+p.y*0.051;
        float drift = sin(phase)*0.42;
        float wash = 0.69+0.29*sin(p.x*0.55+p.y*0.21+drift);
        if (theme == 1) {
            // Skylight spill resolves as two broad cyan washes, not neon.
            pool = along*(1.0-smoothstep(0.40,6.6,abs(x-5.8)));
            practical = mix(band_color.rgb,vec3(0.16,0.39,0.56),0.52);
            contact += stripe(abs(x-5.8)-2.15,0.18,aa_x)*0.14;
            wash = 0.61+0.39*sin(x*0.92+p.y*0.34+phase);
        } else if (theme == 2) {
            // Heat stains are caught under the central duct. The outer
            // shoulder stays dark and frames the moving silver marbles.
            pool = along*(1.0-smoothstep(1.6,8.4,x));
            practical = mix(band_color.rgb,vec3(0.54,0.17,0.047),0.50);
            contact += stripe(x-4.50,0.17,aa_x)*0.15;
            wash = 0.63+0.37*sin(x*1.17-p.y*0.23+phase*2.0);
        }
        // The large roof stays a single opaque surface. Cut the panel
        // recesses into its material rather than building shadowing boxes.
        float panel_z = fract((p.y+2.25)/12.0+0.5)*12.0-6.0;
        float coverage = mix(0.84,1.0,step(1.5,visual_quality));
        float aa = max(aa_x,aa_z);
        if (theme == 0) {
            // Deep oak coffers and narrow inset brass strips. A broad bevel
            // catches light on one edge and shades the opposite corner.
            float lane = round(p.x/6.62);
            vec2 cell = vec2(p.x-lane*6.62,panel_z);
            float well = coffer(cell,vec2(2.82,5.51),0.38);
            float surround = ceiling_fill(well,aa)*coverage;
            float cavity = ceiling_fill(well+0.28,aa);
            float inlay = stripe(well+0.23,0.047,aa)*distance_detail;
            float grain = sin(cell.x*11.3+0.4*sin(cell.y*0.52))*0.5+0.5;
            float lit_edge = 0.83+0.17*smoothstep(-0.2,0.4,cell.x+cell.y*0.12);
            vec3 wood = mix(recess_color.rgb,main_color.rgb,cavity*(0.74+grain*0.11*distance_detail));
            wood *= mix(lit_edge,1.0,cavity);
            wood = mix(wood,band_color.rgb,inlay*0.66);
            surface = mix(surface,wood,surround*0.93);
            float boss = length(vec2(abs(cell.x)-2.55,abs(cell.y)-5.20));
            surface = mix(surface,band_color.rgb,ceiling_fill(boss-0.108,aa)*distance_detail*0.62);
        } else if (theme == 1) {
            // Frosted skylights sit below an ice shelf. A smoked border
            // and an oblique seam read as depth at racing distance.
            vec2 pane = vec2(x-5.8,panel_z);
            float frame = coffer(pane,vec2(2.40,5.30),0.66);
            float frame_mask = ceiling_fill(frame,aa)*coverage;
            float glass = ceiling_fill(frame+0.29,aa);
            float gasket = ceiling_fill(frame+0.15,aa)-glass;
            float mullion = max(stripe(pane.x,0.082,aa_x),stripe(pane.y,0.15,aa_z));
            float bay_side = step(0.0,p.x)*2.0-1.0;
            float seam = pane.x+bay_side*0.26*pane.y;
            float deep = smoothstep(-1.85,1.85,seam);
            float prism = smoothstep(-0.31,0.25,seam+0.09*pane.y);
            float fractured = 1.0-smoothstep(0.23,0.42,abs(seam+0.46));
            float drift_snow = 1.0-smoothstep(0.16,1.95,abs(pane.x+bay_side*0.36*pane.y+0.49));
            vec3 frame_rgb = recess_color.rgb*0.67;
            vec3 sky = mix(vec3(0.145,0.27,0.47),vec3(0.36,0.70,0.80),deep);
            sky = mix(sky,vec3(0.66,0.79,0.91),fractured*0.40);
            sky = mix(sky,vec3(0.34,0.49,0.68),prism*0.22);
            vec3 frost = mix(mix(main_color.rgb,sky,0.79),frame_rgb,mullion*0.94);
            float glazing = glass*(1.0-mullion)*coverage;
            surface = mix(surface,mix(frame_rgb,frost,glass),frame_mask);
            surface = mix(surface,band_color.rgb,gasket*0.35);
            vec3 daylight = mix(vec3(0.17,0.32,0.58),vec3(0.35,0.68,0.78),deep);
            bounced += daylight*glazing*(0.14+0.084*drift_snow+0.065*fractured);
            reflected += glazing*(0.045+deep*0.037);
        } else {
            // Broad extraction trunk, real-looking louver blades and a
            // bolted copper saddle. Keep louvers broad enough for mobile.
            float duct_cut = coffer(vec2(p.x,panel_z),vec2(4.28,5.52),0.49);
            float trunk = ceiling_fill(duct_cut,aa)*coverage;
            float well = ceiling_fill(duct_cut+0.29,aa);
            float blade_pos = fract((panel_z+0.26)/0.82+0.5)-0.5;
            float blades = stripe(blade_pos,0.16,aa_z/0.82)*distance_detail;
            float split = stripe(p.x,0.09,aa_x);
            float housing = 0.75+0.20*smoothstep(0.2,3.8,x);
            vec3 duct = mix(recess_color.rgb*housing,band_color.rgb*0.48,
                blades*well*(1.0-split)*0.63);
            surface = mix(surface,duct,trunk);
            float brace = max(stripe(abs(panel_z)-4.96,0.108,aa_z),
                stripe(x-4.02,0.083,aa_x))*trunk;
            surface = mix(surface,band_color.rgb,brace*0.73);
            float stud = length(vec2(x-3.82,abs(panel_z)-4.95));
            surface = mix(surface,band_color.rgb,ceiling_fill(stud-0.105,aa)*distance_detail*0.58);
        }
        // Tie each room's coffer pattern into its physical mounting rail.
        float saddle = stripe(offset,0.36,aa_z)*distance_detail;
        float seat = (1.0-smoothstep(0.61,1.42,x))*saddle;
        surface = mix(surface,recess_color.rgb,saddle*0.68);
        surface = mix(surface,band_color.rgb,seat*0.62);
        surface *= 1.0-clamp(contact,0.0,0.44);
        surface = mix(surface,practical,pool*0.34);
        bounced += practical*pool*(0.080+0.020*min(visual_quality,2.0));
        bounced += practical*pool*wash*(1.0-beam)*0.073;
    }
    ALBEDO = surface;
    EMISSION = band_color.rgb*reflected+bounced;
    ROUGHNESS = 0.81;
    SPECULAR = 0.20;
}
