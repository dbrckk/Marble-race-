shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

// Authored COLOR_0 controls the lens. The casing retains its own material;
// it never flashes, even when the signal turns red or the gate awards a pass.
uniform vec4 live_tint : source_color = vec4(1.0,0.65,0.32,1.0);
uniform float signal_strength : hint_range(0.0,1.0) = 0.6;
varying vec3 baked_glass;

void vertex() {
    baked_glass = COLOR.rgb;
}

void fragment() {
    vec3 neutral = clamp(baked_glass,vec3(0.0),vec3(1.0));
    vec3 swatch = mix(neutral*12.92,1.055*pow(neutral,vec3(0.416667))-0.055,
        step(vec3(0.0031308),neutral));
    vec3 base = OUTPUT_IS_SRGB ? swatch : neutral;
    float lens = 0.36+0.64*max(base.r,max(base.g,base.b));
    ALBEDO = mix(base*0.52,live_tint.rgb*lens,0.74);
    EMISSION = live_tint.rgb*lens*signal_strength*0.52;
    METALLIC = 0.12;
    ROUGHNESS = 0.35;
}
