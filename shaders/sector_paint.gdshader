shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

// The Blender export supplies linear COLOR_0. A small material bounce
// keeps shaped copper, timber and enamel legible under the darker rooms'
// baked-in fill, without lights, textures or a second shading pass.
uniform float baked_roughness : hint_range(0.0,1.0) = 0.53;
uniform float baked_metallic : hint_range(0.0,1.0) = 0.14;
varying vec3 baked_paint;

void vertex() {
    baked_paint = COLOR.rgb;
}

void fragment() {
    vec3 paint = clamp(baked_paint,vec3(0.0),vec3(1.0));
    vec3 light_srgb = mix(paint*12.92,1.055*pow(paint,vec3(0.416667))-0.055,
        step(vec3(0.0031308),paint));
    vec3 pigment = OUTPUT_IS_SRGB ? light_srgb : paint;
    ALBEDO = pigment;
    EMISSION = pigment*0.045;
    METALLIC = baked_metallic;
    ROUGHNESS = baked_roughness;
    SPECULAR = 0.34;
}
