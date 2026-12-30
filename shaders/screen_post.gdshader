shader_type canvas_item;
render_mode unshaded;

// Final lens pass for the 3D view only. It lives on a CanvasLayer below the
// HUD (layer 0 vs the HUD layer), so interface text stays pixel-crisp.
// One backbuffer screen read (plus two tiny chromatic taps): filmic S-curve,
// per-biome tint + split tone, a radial vignette that tightens with boost and
// a subtle grain reserved for the Ultra tier. `pulse` (0..1) is driven by
// boost/top speed to widen the chromatic split and shade the edges.
uniform sampler2D screen_texture : hint_screen_texture, filter_linear, repeat_disable;
uniform float exposure = 1.0;
uniform float contrast = 1.08;
uniform float saturation = 1.10;
uniform vec3 tint : source_color = vec3(1.0);
uniform vec3 shadow_tone : source_color = vec3(0.0);
uniform float vignette_inner = 0.50;
uniform float vignette_outer = 1.04;
uniform float vignette_strength = 0.36;
uniform vec3 vignette_color : source_color = vec3(0.02, 0.02, 0.02);
uniform float aberration = 0.0010;
uniform float aa_strength = 0.0;
uniform float grain = 0.0;
uniform float pulse = 0.0;
uniform float sharpen = 0.0;
uniform float dither = 0.0;
uniform float bloom = 0.0;
uniform float bloom_threshold = 0.80;
uniform float bloom_knee = 0.16;
uniform float bloom_wide = 0.0;
uniform float bloom_streak = 0.0;
uniform vec3 streak_tint : source_color = vec3(0.78, 0.90, 1.0);
uniform vec3 highlight_tone : source_color = vec3(0.0);
uniform float finish_flash = 0.0;
uniform vec3 bloom_tint : source_color = vec3(1.0, 0.93, 0.86);

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

// Standard ordered 2x2 and 4x4 Bayer thresholds. The previous nested
// fractional expression did not generate sixteen distinct thresholds and
// biased the fog gradient. These functions run only when dither is enabled.
float bayer2(vec2 a) {
    vec2 cell = mod(floor(a), 2.0);
    return cell.y < 0.5
        ? (cell.x < 0.5 ? 0.0 : 2.0)
        : (cell.x < 0.5 ? 3.0 : 1.0);
}
float bayer4(vec2 a) {
    vec2 cell = mod(floor(a), 4.0);
    return (4.0 * bayer2(cell) + bayer2(floor(cell * 0.5))) / 16.0;
}

vec3 bloom_bright(vec2 uv_c, vec2 offset_px, vec2 px) {
    vec3 c = texture(screen_texture, clamp(uv_c + offset_px * px, vec2(0.0), vec2(1.0))).rgb;
    float l = dot(c, LUMA);
    float w = smoothstep(max(bloom_threshold - bloom_knee, 0.0), bloom_threshold + bloom_knee, l);
    return c * (w * w);
}

vec3 bloom_hot(vec2 uv_c, vec2 offset_px, vec2 px) {
    // Only the hottest cores seed the anamorphic streak; normal cyan glow
    // stays in the soft bloom rings instead of drawing a hard horizontal bar.
    vec3 c = texture(screen_texture, clamp(uv_c + offset_px * px, vec2(0.0), vec2(1.0))).rgb;
    float l = dot(c, LUMA);
    float hot = bloom_threshold + 0.10;
    float w = smoothstep(max(hot - bloom_knee * 0.6, 0.0), hot + bloom_knee * 0.6, l);
    return c * (w * w);
}

void fragment() {
    vec2 uv = SCREEN_UV;
    // Use the actual Android render-target aspect ratio, not a hardcoded
    // 16:9 assumption. Ultra-wide and 4:3 screens keep circular lens effects.
    vec2 viewport_px = vec2(textureSize(screen_texture, 0));
    float aspect = viewport_px.x / max(viewport_px.y, 1.0);
    vec2 centered = (uv - vec2(0.5)) * vec2(aspect, 1.0);
    float radius = length(centered);
    vec2 radial = centered / max(radius, 1e-4);
    // Convert the aspect-space radial direction back to texture UVs.
    vec2 dir = vec2(radial.x / aspect, radial.y);
    float split = aberration + pulse * 0.0026;
    vec3 raw;
    raw.r = texture(screen_texture, clamp(uv + dir * split, vec2(0.0), vec2(1.0))).r;
    raw.g = texture(screen_texture, uv).g;
    raw.b = texture(screen_texture, clamp(uv - dir * split, vec2(0.0), vec2(1.0))).b;
    if (aa_strength > 0.001 || sharpen > 0.001) {
        // FXAA-lite + CAS-lite share the same four cross taps: the luma
        // spread decides the edge blend, then the high-pass of the raw centre
        // against the soft cross sharpens rail, beam and stripe edges.
        vec2 px = 1.0 / vec2(textureSize(screen_texture, 0));
        vec3 n = texture(screen_texture, clamp(uv + vec2(0.0, -px.y), vec2(0.0), vec2(1.0))).rgb;
        vec3 so = texture(screen_texture, clamp(uv + vec2(0.0, px.y), vec2(0.0), vec2(1.0))).rgb;
        vec3 e = texture(screen_texture, clamp(uv + vec2(px.x, 0.0), vec2(0.0), vec2(1.0))).rgb;
        vec3 w = texture(screen_texture, clamp(uv + vec2(-px.x, 0.0), vec2(0.0), vec2(1.0))).rgb;
        if (aa_strength > 0.001) {
            float lm = dot(raw, LUMA);
            float ln = dot(n, LUMA);
            float ls = dot(so, LUMA);
            float le = dot(e, LUMA);
            float lw = dot(w, LUMA);
            float lmin = min(lm, min(min(ln, ls), min(le, lw)));
            float lmax = max(lm, max(max(ln, ls), max(le, lw)));
            float blend = clamp((lmax - lmin - 0.045) * 3.1, 0.0, 0.72) * aa_strength;
            raw = mix(raw, (n + so + e + w) * 0.25, blend);
        }
        if (sharpen > 0.001) {
            vec3 soft = (n + so + e + w) * 0.25;
            vec3 high = raw - soft;
            float edge = clamp(length(high) * 3.0, 0.0, 1.0);
            raw = clamp(raw + high * (sharpen * (0.35 + 0.65 * edge)), vec3(0.0), vec3(1.0));
        }
    }
    vec3 color = max(raw, vec3(0.0)) * exposure * tint;
    // Gentle filmic S-curve followed by the contrast pivot; soft-clipped so
    // bright toy colours roll off instead of burning to white.
    color = clamp(color, vec3(0.0), vec3(1.0));
    color = mix(color, color * color * (3.0 - 2.0 * color), 0.42);
    color = (color - vec3(0.5)) * contrast + vec3(0.5);
    float luma = dot(color, vec3(0.2126, 0.7152, 0.0722));
    color = mix(vec3(luma), color, saturation + pulse * 0.14);
    // Split tone: tint the darks only; highlights already carry the biome
    // tint, which keeps hazards and pickups reading against the deck.
    color += shadow_tone * (1.0 - smoothstep(0.0, 0.55, clamp(luma, 0.0, 1.0)));
    // Highlight split tone: warm or icy gain on the highs only, mirroring the
    // shadow split so mid-tones keep the biome grade intact.
    color += highlight_tone * smoothstep(0.55, 0.98, clamp(luma, 0.0, 1.0));
    if (bloom > 0.001) {
        // Dual-scale soft-knee halation: a tight ring keeps emitters crisp and
        // a wide, horizontally biased ring adds atmospheric glow. One pass,
        // sixteen taps only above Economy; soft knee avoids a hard cut-off.
        vec2 bpx = 1.0 / vec2(textureSize(screen_texture, 0));
        vec3 tight = bloom_bright(uv, vec2(2.2, 0.0), bpx) + bloom_bright(uv, vec2(-2.2, 0.0), bpx)
            + bloom_bright(uv, vec2(0.0, 2.2), bpx) + bloom_bright(uv, vec2(0.0, -2.2), bpx)
            + bloom_bright(uv, vec2(3.3, 3.3), bpx) + bloom_bright(uv, vec2(-3.3, 3.3), bpx)
            + bloom_bright(uv, vec2(3.3, -3.3), bpx) + bloom_bright(uv, vec2(-3.3, -3.3), bpx);
        vec3 wide = bloom_bright(uv, vec2(13.0, 0.0), bpx) + bloom_bright(uv, vec2(-13.0, 0.0), bpx)
            + bloom_bright(uv, vec2(0.0, 10.0), bpx) + bloom_bright(uv, vec2(0.0, -10.0), bpx)
            + bloom_bright(uv, vec2(18.0, 13.0), bpx) + bloom_bright(uv, vec2(-18.0, 13.0), bpx)
            + bloom_bright(uv, vec2(18.0, -13.0), bpx) + bloom_bright(uv, vec2(-18.0, -13.0), bpx);
        vec3 halo = (tight * 0.125) * 0.58 + (wide * 0.125) * bloom_wide;
        color += halo * bloom * bloom_tint;
        if (bloom_streak > 0.001) {
            // Anamorphic streak: four horizontal taps add a cool lens flare
            // around lamps and emissives without a second pass.
            vec3 streak = bloom_hot(uv, vec2(24.0, 0.0), bpx)
                + bloom_hot(uv, vec2(-24.0, 0.0), bpx)
                + bloom_hot(uv, vec2(42.0, 0.0), bpx)
                + bloom_hot(uv, vec2(-42.0, 0.0), bpx)
                + bloom_hot(uv, vec2(64.0, 0.0), bpx)
                + bloom_hot(uv, vec2(-64.0, 0.0), bpx);
            color += (streak * 0.1667) * bloom * bloom_streak * streak_tint;
        }
    }
    // Radial vignette, a little tighter and darker while boosting.
    float vig = smoothstep(vignette_inner, vignette_outer, radius + pulse * 0.055);
    float strength = clamp(vignette_strength + pulse * 0.17, 0.0, 0.94);
    color = mix(color, vignette_color, vig * strength);
    color += vec3(0.045, 0.085, 0.12) * pulse * vig;
    if (finish_flash > 0.0001) {
        // Brief golden finish flash: a warm rim pulse on the existing single
        // lens pass. Never sampled when zero (Economy/menu keeps zero cost).
        float rim = smoothstep(0.32, 1.02, radius);
        color += vec3(1.0, 0.86, 0.58) * finish_flash * (0.05 + 0.18 * rim);
    }
    if (grain > 0.0001) {
        float n = hash12(FRAGCOORD.xy + vec2(floor(TIME * 24.0) * 37.0, floor(TIME * 24.0) * 17.0));
        color += (n - 0.5) * grain * (0.35 + 0.65 * (1.0 - vig));
    }
    if (dither > 0.0001) {
        // Bayer 4x4 ordonne : +/- 1 LSB, supprime les marches dans brume/vignette.
        vec2 cell = floor(mod(FRAGCOORD.xy, 4.0));
        float threshold = bayer4(cell) - 0.46875;
        color += vec3(threshold) * dither;
    }
    COLOR = vec4(clamp(color, vec3(0.0), vec3(1.0)), 1.0);
}
