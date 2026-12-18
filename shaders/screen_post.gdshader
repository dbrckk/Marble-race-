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

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

void fragment() {
    vec2 uv = SCREEN_UV;
    // Aspect-corrected radius: 0 at centre, ~0.89 at the side edges, ~1.02 in
    // the corners of a 16:9 frame.
    vec2 centered = (uv - vec2(0.5)) * vec2(1.7778, 1.0);
    float radius = length(centered);
    vec2 radial = centered / max(radius, 1e-4);
    // The split direction is stored in aspect space, so rescale x back to UV.
    vec2 dir = vec2(radial.x / 1.7778, radial.y);
    float split = aberration + pulse * 0.0026;
    vec3 raw;
    raw.r = texture(screen_texture, clamp(uv + dir * split, vec2(0.0), vec2(1.0))).r;
    raw.g = texture(screen_texture, uv).g;
    raw.b = texture(screen_texture, clamp(uv - dir * split, vec2(0.0), vec2(1.0))).b;
    if (aa_strength > 0.001) {
        // FXAA-lite on the raw centre: four luma taps decide whether this
        // pixel sits on a high-contrast edge, then the colour blends toward
        // the cross average. Cheaper than MSAA on a tile GPU and it hides
        // stick-shader stair-stepping on rails, beams and hazard stripes.
        vec2 px = 1.0 / vec2(textureSize(screen_texture, 0));
        vec3 n = texture(screen_texture, clamp(uv + vec2(0.0, -px.y), vec2(0.0), vec2(1.0))).rgb;
        vec3 so = texture(screen_texture, clamp(uv + vec2(0.0, px.y), vec2(0.0), vec2(1.0))).rgb;
        vec3 e = texture(screen_texture, clamp(uv + vec2(px.x, 0.0), vec2(0.0), vec2(1.0))).rgb;
        vec3 w = texture(screen_texture, clamp(uv + vec2(-px.x, 0.0), vec2(0.0), vec2(1.0))).rgb;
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
    // Radial vignette, a little tighter and darker while boosting.
    float vig = smoothstep(vignette_inner, vignette_outer, radius + pulse * 0.055);
    float strength = clamp(vignette_strength + pulse * 0.17, 0.0, 0.94);
    color = mix(color, vignette_color, vig * strength);
    color += vec3(0.045, 0.085, 0.12) * pulse * vig;
    if (grain > 0.0001) {
        float n = hash12(FRAGCOORD.xy + vec2(floor(TIME * 24.0) * 37.0, floor(TIME * 24.0) * 17.0));
        color += (n - 0.5) * grain * (0.35 + 0.65 * (1.0 - vig));
    }
    COLOR = vec4(clamp(color, vec3(0.0), vec3(1.0)), 1.0);
}
