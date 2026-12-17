shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

// The single roof mesh retains its Blender inks, bounds and surface.
// Broad angled skylight is baked into the original oak, not a light or fog pass.
uniform float baked_roughness : hint_range(0.0,1.0) = 0.57;
uniform float baked_metallic : hint_range(0.0,1.0) = 0.11;
varying vec3 baked_paint;
varying vec3 beam_local;
varying vec3 beam_normal;

void vertex() {
    baked_paint = COLOR.rgb;
    beam_local = VERTEX;
    beam_normal = NORMAL;
}

void fragment() {
    vec3 paint = clamp(baked_paint,vec3(0.0),vec3(1.0));
    vec3 p = beam_local;
    vec3 n = abs(normalize(beam_normal));
    // Fibres run horizontally across rafters and along the longitudinal rails.
    // Wide hardwood grain survives the under-roof chase angle and minifies cleanly.
    float ax = smoothstep(0.33,0.78,n.z);
    float across = mix(p.z,p.x,ax);
    float along = mix(p.x,p.z,ax);
    float grain_u = across*13.7+sin(along*.71)*.4+sin(along*1.11+across*.9)*.26;
    float resolve = 1.0-smoothstep(.35,2.25,fwidth(grain_u));
    float grain = (.45*sin(grain_u)+.28*sin(grain_u*.43+along*.22))*resolve;
    // A wide band of warm daylight crosses successive trusses. The gap
    // between bands keeps the kingposts and inner edges separated by depth.
    float throw = p.z + p.x*.31 - p.y*.49;
    float pane = .5+.5*cos((throw-1.6)*.60);
    float penumbra = smoothstep(.33,.86,pane);
    float warm = penumbra*(.55+.45*smoothstep(-9.0,10.0,p.x));
    float honey = .59+.41*smoothstep(8.15,14.4,p.y);
    vec3 oak = paint * (1.01+grain*.19);
    vec3 sun = vec3(.34,.147,.044) * (warm*.54+honey*.17);
    vec3 color = min(vec3(.92),oak+sun);
    vec3 srgb = mix(color*12.92,1.055*pow(color,vec3(.416667))-.055,
        step(vec3(.0031308),color));
    ALBEDO = OUTPUT_IS_SRGB ? srgb : color;
    EMISSION = ALBEDO*(.045+warm*.077);
    METALLIC = baked_metallic;
    ROUGHNESS = clamp(baked_roughness+grain*.06,.42,.72);
    SPECULAR = .32;
}
