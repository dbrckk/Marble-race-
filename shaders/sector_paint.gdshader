shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

// The Blender export supplies linear COLOR_0. A small material bounce
// keeps shaped copper, timber and enamel legible under the darker rooms'
// baked-in fill, without lights, textures or a second shading pass.
uniform float baked_roughness : hint_range(0.0,1.0) = 0.53;
uniform float baked_metallic : hint_range(0.0,1.0) = 0.14;
// Only the Woodworks mill's original scenic material enables this.
uniform bool mill_water = false;
uniform float mill_water_phase = 0.0;
uniform vec4 mill_foam : source_color = vec4(0.63,0.93,0.92,1.0);
varying vec3 baked_paint;
varying vec3 local_point;

void vertex() {
    baked_paint = COLOR.rgb;
    local_point = VERTEX;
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
    if (mill_water) {
        // The GLB has a single surface. The original cyan vertex inks mark
        // its sloping spillway and pool, not surrounding oak/bronze faces.
        float water = min(step(paint.r+0.052,paint.g),step(paint.r+0.064,paint.b));
        vec3 p = local_point;
        float chute = water*step(2.90,p.y)*step(p.y,5.50)*step(1.38,p.z)*step(p.x,-0.63);
        float pool = water*step(0.60,p.y)*step(p.y,0.74)*step(0.80,p.z);
        float ribbon_u = 0.79*p.x-1.31*p.y;
        float transverse = p.z + p.x*0.12;
        float travel = radians(360.0)*(ribbon_u*0.84-mill_water_phase*32.0);
        float wave = 0.5+0.5*sin(travel+0.46*sin(transverse*17.0));
        float folds = 0.46+0.54*smoothstep(-0.75,0.71,sin(transverse*22.0-p.y*1.6));
        float pool_v = p.x*0.51+p.z*1.17;
        float rings = 0.5+0.5*sin(radians(360.0)*(pool_v-mill_water_phase*13.0));
        // Wide peaks and a faint depth band read as water instead of a
        // flashing sign. Taper where the camera can no longer resolve ripples.
        float resolve = 1.0-smoothstep(0.07,0.23,length(fwidth(p)));
        float froth = smoothstep(0.47,0.96,wave)*folds*resolve;
        float calm_ripple = smoothstep(0.65,0.99,rings)*resolve;
        float actual = max(chute,pool);
        vec3 flow = mix(pigment*(0.58+0.29*wave),mill_foam.rgb,0.19+0.68*froth);
        vec3 basin = mix(pigment*0.80,mill_foam.rgb,0.16+0.31*calm_ripple);
        ALBEDO = mix(pigment,mix(basin,flow,chute),actual);
        ROUGHNESS = mix(baked_roughness,0.29,actual);
        METALLIC = mix(baked_metallic,0.03,actual);
        SPECULAR = mix(0.34,0.40,actual);
        EMISSION = ALBEDO*(0.045+chute*(0.13+0.16*froth)+pool*0.037);
    }
}
