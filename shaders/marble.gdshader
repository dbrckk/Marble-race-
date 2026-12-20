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
uniform sampler2D env_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float env_strength : hint_range(0.0, 1.5) = 0.0;
uniform float inner_depth : hint_range(0.0, 0.25) = 0.0;
uniform float iridescence : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D patina_map : hint_default_white, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float patina_strength = 0.0;
varying vec3 marble_local;
varying flat vec3 rival_base;
varying flat vec3 rival_accent;
varying flat float rival_id;
varying flat vec3 studio_key;
varying flat vec3 studio_fill;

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
}

// One optical band sample at a 3D marble-space direction: main color layer,
// milk/vein layer and the raw swirl used by the inner glow. Both layers fade to
// their cycle averages when sub-pixel (same constants as the original inline code).
vec3 marble_bands(vec3 q, float radial, float theta, float stripes, float seed) {
    float polar_fade = smoothstep(0.0, 0.24, radial);
    float winding = 3.0 + stripes * 1.2;
    float low_winding = floor(winding);
    float wave = mix(sin(theta * low_winding + seed),
        sin(theta * (low_winding + 1.0) + seed), fract(winding));
    float swirl = q.y * (10.0 + stripes * 2.0) + wave * 1.6 * polar_fade
        + sin(q.x * 16.0 + q.z * 12.0 + seed * 4.2) * 0.43;
    float main_phase = swirl * 1.85 + seed * 3.2;
    float vein_phase = swirl * 3.2 + sin(theta * 7.0 + q.y * 9.0) * 0.55 * polar_fade + seed * 2.3;
    float layer = smoothstep(-0.18, 0.58, sin(main_phase)) * 0.79;
    float milk = pow(smoothstep(0.38, 0.92, sin(vein_phase)), 2.1);
    layer = mix(layer, 0.34355, smoothstep(1.1, 4.2, fwidth(main_phase)));
    milk = mix(milk, 0.23893, smoothstep(0.85, 3.8, fwidth(vein_phase)));
    return vec3(layer, milk, swirl);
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
    vec3 patina = vec3(0.5, 0.5, 0.0);
    if (patina_strength > 0.0001 && visual_quality >= 0.5) {
        // Tileable handling patina: diagonal micro-scratches (R), dust clouds
        // (G) and sparse pits (B), triplanar in object space on the glass shell.
        vec3 q = marble_local * 1.6 + vec3(seed * 0.13);
        vec3 qx = dFdx(q);
        vec3 qy = dFdy(q);
        vec3 aw = pow(abs(p), vec3(6.0));
        aw /= max(aw.x + aw.y + aw.z, 1e-4);
        patina = aw.z * textureGrad(patina_map, q.xy, qx.xy, qy.xy).rgb
            + aw.y * textureGrad(patina_map, q.xz, qx.xz, qy.xz).rgb
            + aw.x * textureGrad(patina_map, q.zy, qx.zy, qy.zy).rgb;
    }
    // Use whole angular harmonics: fractional winding counts split the
    // pattern at the atan seam. Blend adjacent harmonics for variation.
    float radial = length(p.xz);
    float theta = 0.0;
    if (radial > 0.0001) {
        theta = atan(p.z,p.x);
    }
    float polar_fade = smoothstep(0.0,0.24,radial);
    vec3 bands = marble_bands(p, radial, theta, stripes, seed);
    float layer = bands.x;
    float milk = bands.y;
    float swirl = bands.z;
    // Core seems to float just under a polished shell.
    vec3 glass = mix(paint_base,paint_accent,layer);
    glass = mix(glass,paint_vein,milk*0.71);
    if (inner_depth > 0.0001 && visual_quality >= 0.5) {
        // Second inner band along the refracted view: the core sits inside the
        // glass shell instead of being painted on its surface.
        vec3 world_view = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
        vec3 local_view = normalize(transpose(mat3(MODEL_MATRIX)) * world_view);
        vec3 q = normalize(p - local_view * inner_depth);
        float q_radial = length(q.xz);
        float q_theta = q_radial > 0.0001 ? atan(q.z, q.x) : theta;
        vec3 refr = marble_bands(q, q_radial, q_theta, stripes, seed);
        vec3 core_refr = mix(mix(paint_base, paint_accent, refr.x), paint_vein, refr.y * 0.71);
        float shell_facing = clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0);
        glass = mix(glass, core_refr, (1.0 - shell_facing) * 0.55);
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
            stardust*skin_radiance*0.52);
    }
    float inner_glow = 0.84+0.13*sin(swirl*0.37 + theta*2.0)*polar_fade;
    glass *= inner_glow;
    glass *= 1.0 - patina.g * 0.08 * patina_strength;
    // Economy uses the smooth glass layers without subpixel micrograin.
    // The branch is uniform for the whole draw, so derivatives stay valid.
    if (visual_quality >= 0.5) {
        vec3 grain = p*(68.0+visual_quality*14.0)+seed*7.0;
        float grain_coverage = 1.0-smoothstep(0.50,1.45,length(fwidth(grain)));
        if (grain_coverage > 0.0) {
            // Soft round sparkle dots instead of blocky voxel glints: hash gives a
            // per-cell centre and sparse mask, smoothstep keeps circular falloff.
            vec3 cell = floor(grain);
            vec3 offs = vec3(hash_13(cell), hash_13(cell + 7.1), hash_13(cell + 13.7)) - 0.5;
            float d = length(fract(grain) - 0.5 - offs * 0.5);
            float sparkle = smoothstep(0.24, 0.05, d) * step(0.88, hash_13(cell + 3.3));
            glass += paint_vein * sparkle * grain_coverage * 0.09;
        }
    }
    // Fake optical Fresnel: helps spheres read as glass without expensive transparency.
    vec3 glass_normal = normalize(NORMAL);
    vec3 glass_view = normalize(VIEW);
    float facing = clamp(dot(glass_normal,glass_view),0.0,1.0);
    float fresnel = pow(1.0-facing,3.1);
    vec3 rim_color = mix(vec3(0.65,0.86,1.0),paint_vein,0.40);
    if (iridescence > 0.0001) {
        // Thin-film interference: hue drifts along the grazing Fresnel ramp.
        float film = pow(1.0 - facing, 1.55);
        vec3 phase = vec3(0.0, 0.33, 0.67) + film * 1.35 + seed * 0.07;
        vec3 spectrum = 0.5 + 0.5 * cos(6.28318 * phase);
        rim_color = mix(rim_color, rim_color * (0.45 + 1.15 * spectrum), film * iridescence * 0.75);
    }
    // World-anchored optical studio lights stay stable under camera motion.
    vec3 reflected = reflect(-glass_view,glass_normal);
    float softbox_a = pow(max(dot(reflected,normalize(studio_key)),0.0),18.0);
    float softbox_b = 0.0;
    if (visual_quality >= 0.5) {
        softbox_b = pow(max(dot(reflected,normalize(studio_fill)),0.0),42.0);
    }
    // Long studio strip reflection: a recognizable polished-glass signature.
    // Compute only on Balanced/Ultra; Economy keeps the original two-light path.
    float strip_reflection = 0.0;
    float edge_caustic = 0.0;
    if (visual_quality >= 0.5) {
        vec3 strip_axis = normalize(studio_key + vec3(0.17,0.0,-0.09));
        float longitudinal = dot(reflected,strip_axis);
        float transverse = dot(reflected,normalize(cross(strip_axis,vec3(0.0,1.0,0.01))));
        float strip_mask = 1.0-smoothstep(0.055,0.18,abs(transverse));
        strip_reflection = pow(max(longitudinal,0.0),5.0)*strip_mask;
        // Narrow edge light without transparency or an extra draw pass.
        edge_caustic = pow(1.0-facing,6.0)*(0.5+0.5*max(dot(p,vec3(0.0,1.0,0.0)),0.0));
    }
    vec3 chrome_luster = vec3(0.98,0.94,0.84)*softbox_a*0.25
                         + vec3(0.78,0.91,1.0)*softbox_b*0.16
                         + vec3(0.94,0.97,1.0)*strip_reflection*0.19;
    float shell = 1.0-facing;
    vec3 optical_core = glass*(1.0-0.18*shell*shell);
    ALBEDO = clamp(mix(optical_core,rim_color,fresnel*0.50)+chrome_luster+
        rim_color*edge_caustic*0.10,vec3(0.0),vec3(1.0));
    float exclusive_roughness = 0.0;
    float coat_strength = 0.80;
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
    ROUGHNESS = clamp(mix(0.12,0.056,boost_strength) + layer*0.028 + exclusive_roughness
        + (patina.r - 0.5) * 0.14 * patina_strength + patina.b * 0.04 * patina_strength, 0.05, 0.38);
    METALLIC = 0.03;
    SPECULAR = 0.84;
    CLEARCOAT = coat_strength * (1.0 - patina.g * 0.22 * patina_strength);
    RIM = 0.23 + boost_strength*0.18;
    RIM_TINT = 0.26;
    EMISSION = glass*(0.015+boost_strength*0.075+skin_radiance*(0.19+stardust*0.30));
    if (env_strength > 0.0001) {
        // Studio reflection: equirect lookup around the reflected view
        // direction, roughness-blurred by mip level, Fresnel-weighted.
        vec3 wn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
        vec3 wv = normalize((INV_VIEW_MATRIX * vec4(VIEW, 0.0)).xyz);
        vec3 rdir = reflect(-wv, wn);
        vec2 euv = vec2(atan(rdir.z, rdir.x) * 0.15915494 + 0.5,
            acos(clamp(rdir.y, -1.0, 1.0)) * 0.31830989);
        vec3 env = textureLod(env_map, euv, clamp(ROUGHNESS * 6.0, 0.0, 6.0)).rgb;
        float fres = pow(1.0 - clamp(dot(wn, wv), 0.0, 1.0), 4.0);
        EMISSION += env * env_strength * (0.07 + 0.42 * fres);
    }
}
