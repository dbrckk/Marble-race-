shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

uniform int theme = 0;
uniform vec4 bezel : source_color;
uniform vec4 panel_color : source_color;
uniform vec4 accent : source_color;
uniform vec4 arrival_tint : source_color = vec4(1.0,0.76,0.40,1.0);
uniform float arrival : hint_range(0.0,1.0) = 0.0;
uniform float reveal : hint_range(0.0,1.0) = 0.0;
uniform bool gallery_detail = false;
uniform bool relief_mode = false;

float stamp(float d, float aa) {
    return 1.0-smoothstep(-aa,aa,d);
}

float profile(vec2 p,vec2 size,float chamfer) {
    vec2 gap = abs(p)-size;
    return max(max(gap.x,gap.y),gap.x+gap.y+chamfer);
}

void fragment() {
    vec2 p = (UV-vec2(0.5))*vec2(3.0,1.0);
    float aa = max(0.002,max(fwidth(p.x),fwidth(p.y)));
    // A deeply inset pit wall, not a second finish surface or a white
    // backdrop. The shallow bevels are baked into the existing wall pass.
    float shell = stamp(profile(p,vec2(1.45,0.455),0.108),aa);
    float pocket = stamp(profile(p,vec2(1.395,0.397),0.115),aa);
    float steel = stamp(profile(p,vec2(1.342,0.354),0.109),aa);
    float core = stamp(profile(p,vec2(1.280,0.298),0.129),aa);
    float outside_glance = smoothstep(-0.49,0.42,p.y);
    vec3 surface = bezel.rgb*(0.62+outside_glance*0.39);
    surface = mix(surface,mix(panel_color.rgb*0.74,accent.rgb,0.18)*(
        0.71+0.32*outside_glance),shell);
    surface = mix(surface,bezel.rgb*0.69,pocket);
    surface = mix(surface,mix(panel_color.rgb*0.72,accent.rgb,0.13),steel);
    float falloff = 1.0-smoothstep(0.25,1.28,length(p*vec2(0.83,1.19)));
    surface = mix(surface,panel_color.rgb*(0.50+0.48*falloff),core);
    float hair = (stamp(profile(p,vec2(1.358,0.365),0.110),aa)-
        stamp(profile(p,vec2(1.342,0.350),0.108),aa));

    float detail = 1.0-smoothstep(0.014,0.061,aa);
    vec3 painted;
    float glyph = 0.0;
    if (theme == 2 && gallery_detail) {
        // Forge's finish opens onto a deep furnace hall. The tapering
        // intrados and nested portal carry the depth, not small surface noise.
        // On this QuadMesh negative p.y is visually up.
        float x = abs(p.x);
        float depth = smoothstep(0.35,1.20,x);
        float upper = p.y + depth*0.153 + 0.071;
        float lower = p.y - depth*0.104 - 0.074;
        float roof = stamp(upper,aa);
        float hearth = stamp(-lower,aa);
        float hot_span = 1.0-smoothstep(0.35,1.20,x);
        float cold_iron = smoothstep(0.15,0.95,x);
        vec3 distance_tone = mix(panel_color.rgb*0.86,accent.rgb*0.78,hot_span*0.56);
        vec3 furnace = mix(distance_tone,bezel.rgb*0.77,roof*(0.78+cold_iron*0.14));
        furnace = mix(furnace,panel_color.rgb*(0.51+0.12*hot_span),hearth);
        float throat = stamp(profile(vec2(p.x,p.y+0.025),vec2(0.43,0.215),0.109),aa);
        float throat_inner = stamp(profile(vec2(p.x,p.y+0.016),vec2(0.339,0.173),0.098),aa);
        furnace = mix(furnace,bezel.rgb*0.58,throat);
        furnace = mix(furnace,mix(panel_color.rgb,accent.rgb*0.71,
            smoothstep(-0.15,0.15,p.y)*0.46),throat_inner);
        // Long, edge-lit ribs converge behind the centre trophy. Nothing
        // on this static wall uses the high contrast race-checker palette.
        float roof_edge = stamp(abs(upper)-0.011,aa);
        float hearth_edge = stamp(abs(lower)-0.008,aa);
        float near_post = stamp(abs(x+max(-p.y-0.09,0.0)*0.69-0.99)-0.064,aa);
        float near_edge = near_post - stamp(abs(x+max(-p.y-0.09,0.0)*0.69-0.964)-0.043,aa);
        furnace = mix(furnace,accent.rgb,roof_edge*0.33+hearth_edge*0.18);
        furnace = mix(furnace,bezel.rgb*0.53,near_post*0.85);
        furnace = mix(furnace,accent.rgb,near_edge*0.26);
        painted = mix(surface,furnace,core);
        painted = mix(painted,accent.rgb,hair*0.36);
    } else {
        // Recessed service louvers at both sides. Texture density tapers to
        // broad tonal plates under mip-sized derivatives.
        vec2 louver = vec2(abs(p.x)-0.936,p.y);
        float wing = stamp(profile(louver,vec2(0.317,0.205),0.075),aa);
        float fin = stamp(abs(fract(p.y*20.0+louver.x*0.85)-0.50)/20.0-0.008,aa);
        float vent_ink = wing*(0.36+0.20*fin*detail);
        surface = mix(surface,bezel.rgb*0.63,vent_ink);

        // Calm illuminated badge in the central timing shield. Each world
        // keeps its own mark, with higher contrast than the side louvers but
        // lower contrast than the actual FINISH lettering and checkers.
        float badge = stamp(profile(p,vec2(0.485,0.263),0.140),aa);
        float badge_inner = stamp(profile(p,vec2(0.458,0.243),0.129),aa);
        surface = mix(surface,bezel.rgb*0.64,badge);
        surface = mix(surface,panel_color.rgb*0.78,badge_inner);
        float badge_line = max(badge-badge_inner,0.0);
        float r = length(p);
        if (theme == 0) {
            float ring = stamp(abs(r-0.157)-0.032,aa);
            float theta = atan(p.y,p.x+0.00001);
            float teeth = stamp(abs(r-0.204)-0.020,aa)*smoothstep(0.05,0.23,cos(theta*10.0));
            float needle = stamp(max(abs(p.x*0.64-p.y)-0.014,r-0.128),aa) *
                smoothstep(-0.04,0.03,p.x);
            glyph = max(max(ring,teeth),max(needle,stamp(r-0.041,aa)));
        } else if (theme == 1) {
            float facet = abs(p.x)*0.94+abs(p.y)*0.64;
            float crystal_rim = stamp(abs(facet-0.149)-0.023,aa);
            float branch = min(abs(p.x),abs(abs(p.x)*0.72-abs(p.y)));
            glyph = max(crystal_rim,stamp(branch-0.012,aa)*stamp(r-0.133,aa));
        } else {
            float horn = stamp(profile(p-vec2(0.0,0.076),vec2(0.241,0.046),0.023),aa);
            float neck = stamp(max(abs(p.x)-0.079,abs(p.y+0.023)-0.102),aa);
            float base = stamp(profile(p-vec2(0.0,-0.133),vec2(0.155,0.037),0.017),aa);
            glyph = max(max(horn,neck),base);
        }
        // A real 3D crest overlays this pocket in the detailed presentation.
        // Avoid a printed duplicate behind the relief. The Economy badge stays.
        if (relief_mode) {
            glyph = 0.0;
        }
        float pin_mid = max(abs(abs(p.x)-1.22)-0.039,abs(abs(p.y)-0.074)-0.014);
        float pins = stamp(pin_mid,aa);
        painted = mix(surface,accent.rgb,
            clamp(glyph*0.63 + hair*0.39 + badge_line*0.26 + wing*fin*detail*0.11 +
                pins*0.31,0.0,1.0));

        if (gallery_detail) {
            // Engraving lives behind the actual FINISH signs. Keep the thin
            // medallion and its frame below the contrast of the racing paint.
            vec2 q = p*vec2(0.55,1.0);
            float radius = length(q);
            float a = atan(q.y,q.x+0.00001);
            float track = stamp(abs(radius-0.236)-0.011,aa);
            float open_ring = smoothstep(0.12,0.42,abs(sin(a)));
            float ridges = smoothstep(0.29,0.60,cos(a*(theme == 1 ? 12.0 : 16.0)));
            float relief = track*open_ring*(0.39+0.61*ridges)*badge_inner;
            float core_shade = 1.0-smoothstep(0.0,0.32,radius);
            vec3 recess = painted*(1.0-badge_inner*core_shade*0.075);
            painted = mix(recess,accent.rgb,relief*(relief_mode ? 0.0 : 0.36)*detail);
            float wing_frame = stamp(abs(profile(louver,vec2(0.295,0.185),0.065))-0.013,aa);
            painted = mix(painted,accent.rgb,wing_frame*0.18*detail);
        }
    }

    // Keep the existing authoritative timing and gentle reveal. Ribbon
    // illumination is limited to the wall's two narrow header plates.
    if (arrival > 0.0) {
        float strips = stamp(abs(abs(p.y)-0.322)-0.037,aa);
        vec2 tile = floor((p+vec2(1.38,0.42))*vec2(10.0,17.0));
        float check = step(0.5,mod(tile.x+tile.y,2.0));
        float opened = 1.0-smoothstep(reveal*1.35-0.10,reveal*1.35+0.07,abs(p.x));
        float ceremony = arrival*(glyph*0.25+hair*0.16+
            strips*opened*steel*mix(0.37,0.18+0.40*check,detail));
        painted = mix(painted,arrival_tint.rgb,clamp(ceremony,0.0,0.54));
    }
    ALBEDO = painted;
}
