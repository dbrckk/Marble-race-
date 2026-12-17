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
uniform bool has_inclusion_atlas = false;
uniform sampler2D inclusion_atlas : repeat_enable, filter_linear_mipmap;
uniform int earned_finish : hint_range(0,4) = 0;
uniform bool has_room_reflection = false;
uniform sampler2D room_reflection : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 marble_local;
varying flat vec3 rival_base;
varying flat vec3 rival_accent;
varying flat float rival_id;
varying flat vec3 studio_key;
varying flat vec3 studio_fill;
varying flat vec3 studio_across;
varying flat vec3 body_axis_x;
varying flat vec3 body_axis_y;
varying flat vec3 body_axis_z;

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
    // View-space directions of the physically rolling marble's local axes.
    if (race_hero && has_inclusion_atlas && visual_quality >= 0.5 && skin_radiance <= 0.001) {
        body_axis_x = normalize(MODELVIEW_MATRIX[0].xyz);
        body_axis_y = normalize(MODELVIEW_MATRIX[1].xyz);
        body_axis_z = normalize(MODELVIEW_MATRIX[2].xyz);
    }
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
    float vitreous_relief = 0.0;
    float inclusion_roughness = 0.0;
    float optical_bubbles = 0.0;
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
            // Kiln finishes share a bold rolling-scale silhouette, but
            // each earned palette has a different construction in glass.
            float fold = bent + 0.07;
            float width = 0.335;
            if (earned_finish == 1) {
                // Azure: a bowed, slow wave under a polished surface.
                fold += 0.16*(xz.y*xz.y-0.31)-0.07*xz.x;
                width = 0.29;
            } else if (earned_finish == 2) {
                // Gold: a tighter pair of amber-glass ribbons.
                fold = 1.10*bent-0.065*xz.y;
                width = 0.32;
            } else if (earned_finish == 3) {
                // Amethyst: asymmetric geode bevels instead of a ring.
                fold += 0.13*abs(xz.x-0.25);
                width = 0.36;
            } else if (earned_finish == 4) {
                // Pearl: a wide dipped coat with a soft opaline split.
                fold = bent*0.89+0.12*xz.x*xz.x-0.10;
                width = 0.39;
            }
            float band = abs(fold);
            coverage = clamp(fwidth(fold)*0.68,0.013,0.19);
            layer = 1.0-smoothstep(width-coverage,width+coverage,band);
            float lip = abs(band-width-0.018);
            ceramic_edge = 1.0-smoothstep(0.029,0.029+coverage,lip);
            // Counter-curved screens reveal dense and translucent glass
            // at different points without actual alpha or a second shell.
            float ribbon_depth = 0.50+0.50*sin(fold*7.9+xz.y*3.1+0.85*xz.x*p.y);
            float inner_plane = fold+0.082*xz.x-0.045*xz.y;
            float inlay = 1.0-smoothstep(0.013,0.013+coverage,abs(inner_plane+0.175));
            float companion = 1.0-smoothstep(0.011,0.011+coverage,
                abs(inner_plane-(earned_finish == 2 ? 0.16 : 0.26)));
            float outer_key = 1.0-smoothstep(0.015,0.015+coverage,abs(band-width-0.105));
            float fine_resolve = 1.0-smoothstep(0.037,0.125,coverage);
            vec3 tint_depth = mix(paint_accent*0.51,paint_accent*1.25,ribbon_depth);
            float mineral_veil = 0.0;
            if (has_inclusion_atlas) {
                // Approximate a path into the glass, then sample the colored
                // core at a point *under* the rolling surface. The outer
                // highlights still use the real normal and room reflection.
                vec3 ray = refract(-normalize(VIEW),normalize(NORMAL),0.671);
                vec3 inward = vec3(dot(ray,body_axis_x),dot(ray,body_axis_y),dot(ray,body_axis_z));
                vec3 sub = normalize(p+inward*0.49);
                vec2 mapped = vec2(dot(sub.xz,turn),dot(sub.xz,vec2(-turn.y,turn.x)));
                float spin = atan(mapped.y,mapped.x+0.00001);
                vec2 atlas_uv = vec2(0.5+spin/TAU,
                    clamp(acos(clamp(sub.y,-1.0,1.0))/PI,0.004,0.996));
                vec2 dx = dFdx(atlas_uv);
                vec2 dy = dFdy(atlas_uv);
                dx.x -= round(dx.x);
                dy.x -= round(dy.x);
                vec3 channels = textureGrad(inclusion_atlas,atlas_uv,dx,dy).rgb;
                float resolve = 1.0-smoothstep(0.09,0.37,length(fwidth(p)));
                float cloud = smoothstep(0.23,0.79,channels.r);
                float body = mix(0.82,1.18,cloud);
                vec3 foil = mix(paint_accent,paint_vein,0.54);
                tint_depth = mix(tint_depth*body,foil,cloud*(0.14+0.24*resolve));
                optical_bubbles = smoothstep(0.105,0.54,channels.g)*resolve*layer;
                inclusion_roughness = (channels.b-0.50)*0.041*layer*resolve;
                mineral_veil = cloud*resolve*(1.0-layer)*(0.58+0.42*channels.b);
                tint_depth = mix(tint_depth,paint_vein,0.34*optical_bubbles);
            }
            vec3 undertone = mix(paint_base*0.78,paint_accent,0.20);
            vec3 slip = mix(undertone,tint_depth,0.84);
            glass = mix(paint_base*(0.91+0.09*ribbon_depth),slip,layer*0.94);
            glass = mix(glass,mix(paint_base,paint_vein,0.70),mineral_veil*0.23);
            glass = mix(glass,paint_vein,ceramic_edge*(0.71+0.17*ribbon_depth));
            float lines = (inlay*0.63+companion*(earned_finish == 2 ? 0.52 : 0.25))*layer;
            glass = mix(glass,mix(paint_base,paint_vein,0.75),lines*fine_resolve);
            glass = mix(glass,paint_vein,outer_key*fine_resolve*0.29);
            vitreous_relief = (ceramic_edge*0.71+lines*fine_resolve*0.29)*
                (0.50+0.50*ribbon_depth);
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
    // Existing ten exclusive palettes, each with its own paint silhouette.
    // The branch only runs on the equipped skin or its Gallery preview.
    float stardust = 0.0;
    if (skin_radiance > 0.001) {
        float a = skin_signature*0.57+0.38;
        vec2 axis = vec2(cos(a),sin(a));
        vec3 q = vec3(dot(p.xz,axis),p.y,dot(p.xz,vec2(-axis.y,axis.x)));
        float slant = q.y+0.43*q.x;
        float drift = sin(TIME*0.82+skin_signature*0.61);
        float field = 0.0;
        float seam = 0.0;
        float inclusion = 0.0;
        vec3 enamel = paint_accent;
        vec3 glint = paint_vein;
        if (skin_signature < 0.5) {
            // Nebula: two sweeping, thick atmospheric arms.
            float arm = slant+0.45*sin(3.2*q.z-1.6*q.x);
            field = 0.25-min(abs(arm-0.16),abs(arm+0.53)*1.25);
            seam = abs(arm-0.32);
            inclusion = q.z*3.0-q.x*3.1+q.y*2.7;
        } else if (skin_signature < 1.5) {
            // Solar: a molten cap with broad coronal scallops.
            float crest = slant+0.24*sin(4.0*q.x-2.6*q.z);
            field = crest-0.02;
            seam = abs(crest-0.27);
            inclusion = 4.3*q.x+3.1*q.z;
            glint = mix(paint_vein,paint_accent,0.65);
        } else if (skin_signature < 2.5) {
            // Void: one asymmetric eclipse ring; the dark field stays open.
            float halo = length(vec2(q.x*0.88+0.11,q.y+0.20))*0.89;
            field = 0.19-abs(halo-0.64);
            seam = abs(halo-0.67);
            inclusion = 4.0*slant+1.6*q.z;
            enamel *= 0.64;
        } else if (skin_signature < 3.5) {
            // Aurora: three ribbons of stained glass, pinched at one end.
            float tide = slant-0.48*sin(q.z*2.8+q.x*1.14);
            field = 0.16-min(abs(tide),min(abs(tide-0.40),abs(tide+0.49)*1.30));
            seam = min(abs(tide-0.10),abs(tide+0.48));
            inclusion = 3.4*q.z+q.x;
        } else if (skin_signature < 4.5) {
            // Ice: angular fracture planes and contrasting mineral faces.
            float cut_a = q.x+0.58*q.y-0.18*q.z;
            float cut_b = q.z-0.27*q.x-0.49*q.y;
            float corner = max(abs(cut_a),abs(cut_b+0.08));
            field = 0.59-corner;
            seam = min(abs(abs(cut_a)-0.58),abs(abs(cut_b+0.08)-0.60));
            inclusion = (cut_a-cut_b)*3.1;
            glint = paint_vein*0.82;
        } else if (skin_signature < 5.5) {
            // Dragonfire: layered, pointed scales with ember-lit seams.
            float scale = abs(q.z+0.38*q.x)*0.67+q.y*0.86;
            float row = cos(scale*9.1);
            field = row-0.15;
            seam = abs(row-0.62)*0.26;
            inclusion = 4.7*q.x-2.0*q.y+2.6*q.z;
        } else if (skin_signature < 6.5) {
            // Lotus: crossed, asymmetric petals with pearl-colored edges.
            float petals = min(abs(q.x+q.y*0.49),abs(q.z-q.y*0.45));
            float crown = petals+0.34*abs(q.y+0.31)-0.12*q.x*q.z;
            field = 0.30-crown;
            seam = abs(crown-0.22);
            inclusion = 2.9*q.y-3.1*q.x+q.z;
            enamel = mix(paint_accent,paint_vein,0.16);
        } else if (skin_signature < 7.5) {
            // Quantum: square, intersecting electric traces instead of swirls.
            vec2 grid = vec2(slant+q.z*0.19,q.z-q.x*0.43)*5.8;
            float buses = max(cos(grid.x),cos(grid.y));
            field = buses-0.49;
            seam = abs(buses-0.86)*0.55;
            inclusion = grid.x-grid.y;
        } else if (skin_signature < 8.5) {
            // Obsidian: black glass, a split cut and slim gold mineral veins.
            float fault = slant+0.26*abs(q.z+0.35*q.x)-0.21;
            field = 0.16-min(abs(fault),abs(fault+0.43)*1.5);
            seam = min(abs(fault-0.04),abs(fault+0.44));
            inclusion = 3.5*q.x+2.0*q.z;
            enamel = mix(paint_base,paint_accent,0.53);
        } else {
            // Royal: violet diagonal sash between polished gold filigree.
            float silk = slant+0.26*q.x*q.z+0.13*q.z;
            field = 0.35-abs(silk-0.08);
            seam = abs(abs(silk-0.08)-0.42);
            inclusion = 3.8*q.z-3.0*q.x+1.40*q.y;
            glint = mix(paint_base,paint_vein,0.55);
        }
        // Coverage from seamless 3D fields: distant bands broaden rather
        // than flicker. Only close, non-Economy glass gets lit inclusions.
        float field_width = max(fwidth(field)*0.70,0.019);
        float reserve = 1.0-smoothstep(0.12,0.39,field_width);
        float body = mix(0.42,smoothstep(-field_width,field_width,field),reserve);
        float seam_width = clamp(fwidth(seam)*0.65,0.012,0.24);
        float edge = (1.0-smoothstep(0.024,0.043+seam_width,seam))*
            (1.0-smoothstep(0.06,0.24,seam_width));
        vec3 mineral = mix(paint_base*(0.78+0.22*(0.5+0.5*q.y)),enamel,body*0.89);
        if (visual_quality >= 0.5) {
            // Lobes shift inside the colored stripe, never over the exterior
            // silhouette. Affected by local orientation, not screen UV.
            float vein = smoothstep(0.66,0.96,sin(inclusion+drift*0.94));
            float visible = (1.0-smoothstep(0.29,1.10,fwidth(inclusion)))
                *(1.0-smoothstep(0.14,0.22,field_width));
            stardust = edge*0.37+vein*visible*(0.19+body*0.30);
            mineral = mix(mineral,glint,vein*visible*body*0.18);
        }
        mineral = mix(mineral,glint,edge*0.57);
        glass = mix(glass,mineral,skin_radiance*0.90);
        layer = mix(layer,body,skin_radiance);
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
    vec3 room_sheen = vec3(0.0);
    if (visual_quality >= 0.5 && has_room_reflection && !instanced_rivals) {
        // Transform the geometric reflection to world space. Only the
        // painted inclusions spin with the sphere; the room stays put.
        vec3 ray = normalize(mat3(INV_VIEW_MATRIX)*reflected);
        float longitude = 0.0;
        if (length(ray.xz) > 0.0001) {
            longitude = atan(ray.x,-ray.z);
        }
        vec2 uv = vec2(0.5+longitude/TAU,
            clamp(acos(clamp(ray.y,-1.0,1.0))/PI,0.005,0.995));
        vec2 dx = dFdx(uv);
        vec2 dy = dFdy(uv);
        // The panorama wraps in longitude. Correct large derivatives at
        // its seam before roughness drives the actual mip selection.
        dx.x -= round(dx.x);
        dy.x -= round(dy.x);
        bool premium = skin_radiance > 0.001;
        bool crystal = premium ? (skin_signature == 4.0 || skin_signature == 7.0) :
            (earned_finish == 1 || earned_finish == 4);
        bool pearl = premium ? (skin_signature == 3.0 || skin_signature == 6.0) :
            earned_finish == 3;
        bool metal = premium ? (skin_signature == 1.0 || skin_signature == 9.0) :
            (earned_finish == 0 || earned_finish == 2);
        bool dark_glass = premium && (skin_signature == 2.0 || skin_signature == 8.0);
        float blur = crystal ? 1.20 : (pearl ? 2.50 : (dark_glass ? 2.65 : 1.72));
        vec3 environment = textureGrad(room_reflection,uv,dx*blur,dy*blur).rgb;
        float intensity = dot(environment,vec3(0.2126,0.7152,0.0722));
        // Replace the brightest analytic lobe rather than layering two full
        // sets of highlights. Deep parts of the room leave the pattern clear.
        float glaze = smoothstep(0.17,0.82,intensity);
        float response = crystal ? 0.51 : (pearl ? 0.34 : (metal ? 0.44 : 0.28));
        vec3 filter_color = metal ? mix(vec3(1.0),paint_base,0.27) :
            (pearl ? mix(vec3(1.0),paint_vein,0.23) : vec3(1.0));
        vec3 room_gloss = environment*filter_color*glaze*response*
            (0.50+fresnel*0.52+0.18*facing);
        chrome_luster = chrome_luster*0.49+room_gloss;
        room_sheen = room_gloss*(dark_glass ? 0.24 : 0.16);
    }
    if (race_glaze && race_hero) {
        // A broad absorption band separates the dyed core from the clear
        // shell. The opposite softbox lights its inner shoulder, like a
        // second reflection through the glass. Only the player's equipped
        // race glass uses it. No extra sample, transparency or render pass.
        float rim_depth = smoothstep(0.20,0.44,shell)*
            (1.0-smoothstep(0.74,0.96,shell));
        float resolved = 1.0-smoothstep(0.13,0.34,fwidth(facing));
        float fill = smoothstep(-0.45,0.70,dot(glass_normal,studio_fill));
        float depth = rim_depth*resolved;
        vec3 transmitted = mix(paint_base,paint_vein,0.31);
        optical_core *= 1.0-depth*(0.24-0.09*fill);
        chrome_luster += transmitted*depth*fill*(0.30-0.09*boost_strength);
        rim_color = mix(rim_color,paint_base,depth*0.19);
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
    if (race_glaze && race_hero) {
        // Raised-looking oxide laps, still a perfectly smooth collider
        // and no second reflection pass. Keep light from bleaching the hue.
        ROUGHNESS = clamp(ROUGHNESS + (1.0-layer)*0.025 - vitreous_relief*0.036
            + inclusion_roughness,0.055,0.28);
        METALLIC += vitreous_relief*0.14;
        coat_strength -= layer*0.035;
    }
    SPECULAR = instanced_rivals ? (pack_glaze ? 0.70 : 0.96) : 0.82;
    CLEARCOAT = coat_strength;
    RIM = (pack_glaze ? 0.16 : 0.23) + boost_strength*0.18;
    RIM_TINT = 0.26;
    EMISSION = glass*(0.022+boost_strength*0.09+skin_radiance*(0.21+stardust*0.34))+room_sheen;
    if (race_glaze && race_hero) {
        EMISSION += paint_vein*(ceramic_edge*0.055+optical_bubbles*0.062);
    }
    if (race_hero && !instanced_rivals && skin_radiance <= 0.001) {
        // A two-tone rim on the opaque surface itself, never a screen
        // overlay. Geometry in front still hides both glass and rim.
        // Use the physical normal, not the rolling optical perturbation,
        // so the neutral contour stays stable with every earned palette.
        float edge_view = clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
        float outer_ink = 1.0-smoothstep(0.35,0.54,edge_view);
        float inner_ivory = smoothstep(0.36,0.51,edge_view)*
            (1.0-smoothstep(0.65,0.78,edge_view));
        vec3 neutral_dark = vec3(0.047,0.050,0.061);
        vec3 neutral_light = vec3(0.89,0.89,0.86);
        ALBEDO = mix(ALBEDO,neutral_dark,outer_ink*0.92);
        ALBEDO = mix(ALBEDO,neutral_light,inner_ivory*0.78);
        // A little steady return holds the bright lip in deep shade, while
        // the shadow contour remains dark even when turbo lights the core.
        EMISSION = EMISSION*(1.0-outer_ink*0.87)+neutral_light*inner_ivory*0.21;
        ROUGHNESS = mix(ROUGHNESS,0.28,outer_ink*0.82);
        CLEARCOAT *= 1.0-outer_ink*0.68;
        SPECULAR *= 1.0-outer_ink*0.53;
    } else if (race_hero && !instanced_rivals &&
            skin_signature != 2.0 && skin_signature != 8.0) {
        // The rim identifies most equipped premium glass in a crowd.
        // Dark Void/Obsidian already separate better without a light lip.
        // Keep the distinctive core, color and garage look unchanged.
        float edge_view = clamp(dot(glass_normal,normalize(VIEW)),0.0,1.0);
        float ink = 1.0-smoothstep(0.31,0.49,edge_view);
        float lip = smoothstep(0.33,0.50,edge_view)*
            (1.0-smoothstep(0.62,0.72,edge_view));
        vec3 neutral_dark = vec3(0.052,0.056,0.066);
        vec3 local_ivory = mix(vec3(0.91,0.92,0.90),paint_vein,0.12);
        ALBEDO = mix(ALBEDO,neutral_dark,ink*0.86);
        ALBEDO = mix(ALBEDO,local_ivory,lip*0.74);
        EMISSION = EMISSION*(1.0-ink*0.82)+local_ivory*lip*0.23;
        ROUGHNESS = mix(ROUGHNESS,0.27,ink*0.78);
        CLEARCOAT *= 1.0-ink*0.64;
        SPECULAR *= 1.0-ink*0.53;
    }
}
