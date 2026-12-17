shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

// The original off-track machine batch, with working-material cues confined
// to the collars and plates painted in the Blender model.
uniform vec4 accent : source_color;
uniform bool furnace = false;
uniform int station = 0;
varying vec3 model_pos;
varying vec3 model_n;
varying vec3 baked_paint;

void vertex() {
    model_pos = VERTEX;
    model_n = NORMAL;
    baked_paint = COLOR.rgb;
}

float belt(float x, float center, float width, float feather) {
    return 1.0-smoothstep(max(width-feather,0.0),width+feather,abs(x-center));
}

void fragment() {
    vec3 n = normalize(model_n);
    vec3 c = clamp(baked_paint,vec3(0.0),vec3(1.0));
    vec3 srgb = mix(12.92*c,1.055*pow(c,vec3(0.416667))-0.055,
        step(vec3(0.0031308),c));
    vec3 paint = OUTPUT_IS_SRGB ? srgb : c;
    float pigment_strength = dot(c,vec3(0.2126,0.7152,0.0722));
    float face = abs(n.z);
    float slope = abs(n.y);
    float ay = clamp(fwidth(model_pos.y)*0.82,0.01,0.18);
    float ax = clamp(fwidth(model_pos.x)*0.82,0.008,0.17);
    float field = smoothstep(0.22,0.56,pigment_strength);
    float bolts = belt(abs(model_pos.x),0.94,0.055,ax)*
        belt(mod(model_pos.y+0.12,0.72),0.20,0.060,ay)*face;
    float trim = smoothstep(0.65,0.94,slope)*field;
    float vent = belt(mod(model_pos.y+0.04,0.46),0.16,0.037,ay)*face;
    float seams = (furnace ? 0.19 : 0.10)*vent*
        smoothstep(0.39,0.71,model_pos.y)*(1.0-smoothstep(0.07,0.19,ay));
    paint *= 0.93+0.10*slope-seams;
    paint = mix(paint,accent.rgb,0.12*trim+0.25*bolts);
    ALBEDO = paint;
    float work = (0.50+0.50*sin(TIME*(furnace ? 1.4 : 0.9)+float(station)*1.57));
    float lamp = field*(0.38+0.62*face)*smoothstep(0.55,0.85,model_pos.y);
    // Small local response. No shadow or illumination of the actual track.
    EMISSION = paint*0.037+accent.rgb*lamp*(0.082+0.065*work);
    ROUGHNESS = (furnace ? 0.56 : 0.43)-0.16*field+0.08*seams;
    METALLIC = (furnace ? 0.30 : 0.13)+0.23*field;
    SPECULAR = 0.31;
}
