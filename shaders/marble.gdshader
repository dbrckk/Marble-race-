shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

// Procedural multilayer optical glass. Opaque on purpose: stable with GL Compatibility
// and dozens of simultaneously overlapping marbles on mobile GPUs.
uniform vec4 base_color : source_color = vec4(0.95, 0.37, 0.15, 1.0);
uniform vec4 accent_color : source_color = vec4(0.07, 0.47, 0.71, 1.0);
uniform vec4 vein_color : source_color = vec4(1.0, 0.94, 0.72, 1.0);
uniform float pattern_seed = 0.0;
uniform float stripe_scale = 1.0;
uniform float boost_strength : hint_range(0.0,1.0) = 0.0;
uniform float visual_quality : hint_range(0.0,2.0) = 1.0;
// Exclusive cosmetics only: zero preserves every original marble unchanged.
uniform float skin_radiance : hint_range(0.0,1.0) = 0.0;
uniform float skin_signature = 0.0;
uniform bool instanced_rivals = false;
// Opt-in only on the local racer's live glass, not a menu preview material.
uniform bool race_hero = false;
varying vec3 marble_local;
varying flat vec3 rival_base;
varying flat vec3 rival_accent;
varying flat float rival_id;
varying flat vec3 studio_key;
varying flat vec3 studio_fill;
varying flat vec3 studio_across;

float hash_13(vec3 p) {
    p = fract(p * 0.1031);
    p += dot(p, p.yzx + 33.33);
    return fract((p.x+p.y)*p.z);
}

void vertex() {
    marble_local = VERTEX;
    rival_base = COLOR.rgb;
    rival_accent = INSTANCE_CUSTOM.rgb;
    rival_id = INSTANCE_CUSTOM.a;
    studio_key = mat3(VIEW_MATRIX)*vec3(0.42,0.8,0.36);
    studio_fill = mat3(VIEW_MATRIX)*vec3(-0.68,0.23,0.62);
    // Axis across the overhead strip, nearly orthogonal to its key vector.
    studio_across = mat3(VIEW_MATRIX)*vec3(0.65,-0.50,0.36);
}

void fragment() {
    vec3 paint_base = base_color.rgb;
    vec3 paint_accent = accent_color.rgb;
    vec3 paint_vein = vein_color.rgb;
    float seed = pattern_seed;
    float stripes = stripe_scale;
    if (instanced_rivals) {
        paint_base = rival_base;
        paint_accent = rival_accent;
        paint_vein = mod(rival_id,3.0) == 0.0 ? vec3(0.98,0.94,0.82) : vec3(0.75,0.92,0.93);
        seed = rival_id*2.317;
        stripes = 0.3+mod(rival_id,7.0)*0.29;
    }
    vec3 p = normalize(marble_local);
    float radial = length(p.xz);
    float theta = 0.0;
    if (radial > 0.0001) {
        theta = atan(p.z,p.x);
    }
    // Premium skins retain the exact delivered cabinet pattern. Only
    // regular earned player styles and nearby rivals get the race glaze.
    bool race_glaze = visual_quality >= 0.5 &&
        (instanced_rivals || (race_hero && skin_radiance <= 0.001));
    float polar_fade = smoothstep(0.0,0.24,radial);
    float swirl = p.y * (10.0 + stripes * 2.0);
    float layer = 0.0;
    float ceramic_edge = 0.0;
    vec3 glass = paint_base;
    if (race_glaze) {
        // Kiln-painted bands use a skewed unit-sphere plane. No angular
        // seam, no pinched poles, broad markings before high-frequency grain.
        float angle = seed*0.43 + 0.51;
        vec2 turn = vec2(cos(angle),sin(angle));
        vec2 xz = vec2(dot(p.xz,turn),dot(p.xz,vec2(-turn.y,turn.x)));
        float latitude = 0.54*xz.x + 0.73*p.y + 0.40*xz.y;
        float bent = latitude + 0.25*xz.x*xz.y + 0.13*(p.y*p.y-0.39);
        float coverage = clamp(fwidth(bent)*0.63,0.016,0.17);
        if (race_hero) {
            // One thick glass ribbon and two bright enameled borders identify
            // the local racer at rolling scale regardless of the worn skin.
            float band = abs(bent+0.07);
            layer = 1.0-smoothstep(0.34-coverage,0.34+coverage,band);
            ceramic_edge = 1.0-smoothstep(0.036,0.036+coverage,
                abs(band-0.40));
            float glaze_seam = 1.0-smoothstep(0.012,0.012+coverage,abs(bent+0.22));
            vec3 slip = mix(paint_base*0.57,paint_accent,0.72);
            glass = mix(paint_base,slip,layer*0.94);
            glass = mix(glass,paint_vein,ceramic_edge*0.94);
            glass = mix(glass,mix(paint_base,paint_vein,0.40),glaze_seam*layer*0.52);
            // Deeper colored metal oxide on the two ends of the ribbon.
            glass *= 0.87+0.13*smoothstep(-0.54,0.34,bent);
        } else {
            // Rivals alternate between a single dipped band, a swept pair
            // and a large dyed cap. Same color/ID instance data and buffers.
            float family = mod(rival_id,3.0);
            float band = abs(bent);
            if (family < 0.5) {
                layer = 1.0-smoothstep(0.31-coverage,0.31+coverage,band);
                ceramic_edge = 1.0-smoothstep(0.020,0.020+coverage,abs(band-0.38));
            } else if (family < 1.5) {
                layer = 1.0-smoothstep(0.19-coverage,0.19+coverage,
                    min(abs(bent-0.37),abs(bent+0.31)));
            } else {
                layer = smoothstep(0.10-coverage,0.10+coverage,bent);
                ceramic_edge = 1.0-smoothstep(0.014,0.014+coverage,abs(bent-0.10));
            }
            glass = mix(paint_base,paint_accent,layer*0.71);
            glass = mix(glass,paint_vein,ceramic_edge*0.30);
            glass = mix(glass,vec3(dot(glass,vec3(0.20,0.70,0.10))),0.08);
        }
    } else {
        // Original glass for Economy and for materials outside the live race.
        float winding = 3.0 + stripes*1.2;
        float low_winding = floor(winding);
        float wave = mix(sin(theta*low_winding+seed),
            sin(theta*(low_winding+1.0)+seed),fract(winding));
        swirl += wave * 1.6 * polar_fade;
        swirl += sin(p.x * 16.0 + p.z * 12.0 + seed*4.2) * 0.43;
        float main_phase = swirl*1.85 + seed*3.2;
        float vein_phase = swirl*3.2 + sin(theta*7.0 + p.y*9.0)*0.55*polar_fade + seed*2.3;
        layer = smoothstep(-0.18,0.58,sin(main_phase))*0.79;
        float milk = pow(smoothstep(0.38,0.92,sin(vein_phase)),2.1);
        // Unresolved bands converge to their cycle averages.
        layer = mix(layer,0.34355,smoothstep(1.1,4.2,fwidth(main_phase)));
        milk = mix(milk,0.23893,smoothstep(0.85,3.8,fwidth(vein_phase)));
        glass = mix(paint_base,paint_accent,layer);
        glass = mix(glass,paint_vein,milk*0.71);
    }
    // Ten premium waveforms, retaining mobile GL compatibility: no
    // transparency sorting, secondary texture, geometry pass or extra mesh.
    // Default and opponent marbles have no premium skin. Skip its animated
    // trigonometry and power operation on their fragment shaders entirely.
    // The uniform branch is coherent for every fragment of a given marble.
    float stardust = 0.0;
    if (skin_radiance > 0.001) {
        float signature = skin_signature*0.71;
        float t = TIME*(0.45+mod(skin_signature,5.0)*0.15);
        float harmonic = 3.0+mod(skin_signature,4.0);
        float latitude_rate = 10.0+mod(skin_signature,3.0)*4.0;
        float phase = theta*harmonic+p.y*latitude_rate+t+signature;
        // Six coherent optical families, with per-skin palette and
        // harmonic variation. No discontinuity at the angular seam.
        if (skin_signature == 1.0 || skin_signature == 5.0) {
            phase += sin(p.y*8.0-t*2.0)*1.5;
            latitude_rate += 12.0;
        } else if (skin_signature == 2.0 || skin_signature == 8.0) {
            harmonic = 2.0;
            latitude_rate = 5.0;
            phase = theta*harmonic+p.y*5.0+t*0.45+signature;
        } else if (skin_signature == 3.0) {
            harmonic = 4.0;
            latitude_rate = 20.0;
            phase = theta*harmonic+p.y*8.0+sin(p.y*6.0+t)*2.0;
        } else if (skin_signature == 4.0 || skin_signature == 7.0) {
            harmonic = 6.0;
            latitude_rate = 13.0;
            phase = theta*harmonic+abs(p.y)*13.0+t;
        } else if (skin_signature == 6.0) {
            harmonic = 5.0;
            latitude_rate = 16.0;
            phase = theta*harmonic+sin(p.y*8.0)*2.0+t;
        }
        float aurora = sin(phase);
        // A raw derivative of atan-based phase jumps by whole cycles at
        // the longitude seam. Bound the local angular gradient from the
        // continuous unit sphere instead, and fade unresolved polar detail.
        vec3 px = dFdx(p);
        vec3 py = dFdy(p);
        float inv_radius2 = 1.0/max(radial*radial,0.008);
        float angular_width = (abs(p.x*px.z-p.z*px.x)+
            abs(p.x*py.z-p.z*py.x))*inv_radius2;
        float phase_width = harmonic*angular_width+
            latitude_rate*(abs(px.y)+abs(py.y));
        float resolved = 1.0-smoothstep(1.0,3.8,phase_width);
        float highlight = mix(0.169765,pow(max(0.0,aurora),5.0),resolved*polar_fade);
        stardust = highlight;
        glass = mix(glass,paint_vein,
            stardust*skin_radiance*(race_glaze ? 0.34 : 0.52));
    }
    float inner_glow = race_glaze ? 0.94 :
        (0.84+0.13*sin(swirl*0.37 + theta*2.0)*polar_fade);
    glass *= inner_glow;
    // Economy uses the smooth glass layers without subpixel micrograin.
    // The branch is uniform for the whole draw, so derivatives stay valid.
    if (visual_quality >= 0.5 && !instanced_rivals) {
        vec3 grain = p*(68.0+visual_quality*14.0)+seed*7.0;
        float grain_coverage = 1.0-smoothstep(0.50,1.45,length(fwidth(grain)));
        if (grain_coverage > 0.0) {
            float sparkle = step(0.994,hash_13(floor(grain)));
            glass += sparkle*grain_coverage*paint_vein*0.22;
        }
    }
    // Fake optical Fresnel: helps spheres read as glass without expensive transparency.
    vec3 glass_normal = normalize(NORMAL);
    vec3 glass_view = normalize(VIEW);
    float facing = clamp(dot(glass_normal,glass_view),0.0,1.0);
    float fresnel = pow(1.0-facing,3.1);
    vec3 rim_color = mix(vec3(0.65,0.86,1.0),paint_vein,0.40);
    // World-anchored optical studio lights stay stable under camera motion.
    vec3 reflected = reflect(-glass_view,glass_normal);
    float softbox_a = pow(max(dot(reflected,normalize(studio_key)),0.0),18.0);
    float softbox_b = 0.0;
    if (visual_quality >= 0.5) {
        softbox_b = pow(max(dot(reflected,normalize(studio_fill)),0.0),42.0);
    }
    // Long studio strip reflection: a recognizable polished-glass signature.
    // A restrained accent belongs to the player/showroom glass in
    // Balanced/Ultra only; rival batches retain their cheaper lobes.
    float strip_reflection = 0.0;
    float edge_caustic = 0.0;
    if (visual_quality >= 0.5 && !instanced_rivals) {
        vec3 strip_axis = normalize(studio_key + vec3(0.17,0.0,-0.09));
        float longitudinal = dot(reflected,strip_axis);
        float transverse = dot(reflected,normalize(cross(strip_axis,vec3(0.0,1.0,0.01))));
        float strip_mask = 1.0-smoothstep(0.055,0.18,abs(transverse));
        strip_reflection = pow(max(longitudinal,0.0),5.0)*strip_mask;
        // Narrow edge light without transparency or an extra draw pass.
        edge_caustic = pow(1.0-facing,6.0)*(0.5+0.5*max(dot(p,vec3(0.0,1.0,0.0)),0.0));
    }
    vec3 chrome_luster = vec3(0.98,0.94,0.84)*softbox_a*0.33
                         + vec3(0.78,0.91,1.0)*softbox_b*0.21;
    float shell = 1.0-facing;
    vec3 optical_core = glass*(1.0-0.18*shell*shell);
    if (!instanced_rivals) {
        // Shape the close-up reflection as a long pane, with a second
        // softer edge. Camera orientation cannot move the painted light.
        // Distant opponents retain their original two simple lobes.
        float across = dot(reflected,studio_across);
        float pane = 1.0-smoothstep(0.075,0.24,abs(across));
        float highlight = pow(max(dot(reflected,normalize(studio_key)),0.0),7.0);
        float pane_rim = 1.0-smoothstep(0.018,0.070,abs(across+0.27));
        chrome_luster = vec3(1.0,0.92,0.76)*highlight*(0.13+0.29*pane)
            + vec3(0.73,0.91,1.0)*(highlight*pane_rim*0.12+softbox_b*0.18)
            + vec3(0.94,0.97,1.0)*strip_reflection*0.085;
        // Keep the colored core strong, with a thin brighter outer edge.
        optical_core = glass*(0.98-0.23*shell*shell);
        float edge = shell*shell;
        rim_color = mix(rim_color,paint_base,0.26*(1.0-edge));
    }
    bool pack_glaze = race_glaze && instanced_rivals;
    if (pack_glaze) {
        chrome_luster *= 0.78;
    }
    float rim_weight = pack_glaze ? 0.43 : 0.58;
    ALBEDO = clamp(mix(optical_core,rim_color,fresnel*rim_weight)+chrome_luster+
        rim_color*edge_caustic*0.085,vec3(0.0),vec3(1.0));
    float exclusive_roughness = 0.0;
    float coat_strength = race_glaze && instanced_rivals ? 0.78 : 0.91;
    if (skin_radiance > 0.001) {
        // Obsidian/void are satin dark glass, ice/quantum sharper crystal.
        exclusive_roughness = (skin_signature == 2.0 || skin_signature == 8.0) ? 0.10 :
            ((skin_signature == 4.0 || skin_signature == 7.0) ? -0.035 : 0.0);
        // Dark smoke glass has a satin shell, while ice and quantum
        // retain a crisp polished shell. No change to ordinary rivals.
        if (skin_signature == 2.0 || skin_signature == 8.0) {
            coat_strength = 0.68;
        } else if (skin_signature == 4.0 || skin_signature == 7.0) {
            coat_strength = 0.98;
        }
    }
    float base_roughness = race_glaze ? (instanced_rivals ? 0.18 : 0.125) :
        (instanced_rivals ? 0.12 : 0.145);
    ROUGHNESS = clamp(mix(base_roughness,0.056,boost_strength) + layer*0.028+exclusive_roughness,0.05,0.30);
    METALLIC = 0.03;
    SPECULAR = instanced_rivals ? (pack_glaze ? 0.70 : 0.96) : 0.82;
    CLEARCOAT = coat_strength;
    RIM = (pack_glaze ? 0.16 : 0.23) + boost_strength*0.18;
    RIM_TINT = 0.26;
    EMISSION = glass*(0.022+boost_strength*0.09+skin_radiance*(0.21+stardust*0.34));
    if (race_glaze && race_hero) {
        EMISSION += paint_vein*ceramic_edge*0.055;
    }
}
