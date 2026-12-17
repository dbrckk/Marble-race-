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
// Exclusively enabled on the existing off-course Forge crucible.
uniform bool forge_molten = false;
uniform float forge_molten_phase = 0.0;
uniform vec4 forge_rim_heat : source_color = vec4(0.91,0.22,0.053,1.0);
uniform vec4 forge_hot_core : source_color = vec4(1.0,0.73,0.20,1.0);
varying vec3 baked_paint;
varying vec3 local_point;

void vertex() {
    // The UV flag marks the rotor only. The five rotations
    // complete exactly at the existing 32-second water-phase seam.
    if (mill_water && UV.x > 0.5) {
        float angle = mill_water_phase*31.4159265359;
        float c = cos(angle);
        float s = sin(angle);
        vec2 axle = vec2(0.38,2.96);
        mat2 turn = mat2(vec2(c,s),vec2(-s,c));
        VERTEX.xy = axle + turn*(VERTEX.xy-axle);
        NORMAL.xy = turn*NORMAL.xy;
    }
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
    } else if (forge_molten) {
        vec3 p = local_point;
        // The GLB is one draw. Original baked RGB and local extents
        // distinguish its liquid, bronze lip, and dark machine body.
        float stream = step(0.80,paint.r)*step(0.28,paint.g)*step(paint.g,0.65)*
            step(paint.b,0.16)*step(0.90,p.y)*step(p.y,5.50)*step(-0.25,p.x)*step(p.x,1.94);
        float glint_ink = step(0.77,paint.r)*step(paint.r,0.798)*step(0.31,paint.g)*
            step(paint.g,0.44)*step(paint.b,0.11);
        vec3 pool_ink = abs(paint-vec3(0.397,0.188,0.067));
        float pool_tint = glint_ink+step(max(pool_ink.x,max(pool_ink.y,pool_ink.z)),0.009);
        float pool = pool_tint*step(0.85,p.y)*step(p.y,0.95)*step(0.25,p.z)*step(p.z,1.88);
        vec3 lip_ink = abs(paint-vec3(0.716,0.397,0.178));
        float lip = step(max(lip_ink.x,max(lip_ink.y,lip_ink.z)),0.011)*
            smoothstep(4.85,5.21,p.y)*smoothstep(-1.07,0.17,p.x);
        float rise = clamp((p.y-0.95)/4.47,0.0,1.0);
        float curl = TAU*(p.y*0.53+p.z*0.12+forge_molten_phase*43.0);
        float surge = 0.5+0.5*sin(curl);
        float center = 1.38-0.27*rise-0.91*rise*rise*rise;
        float offset = abs(p.x-center+0.040*sin(curl*2.0));
        float spill = 1.0-smoothstep(0.035,0.36,offset);
        float resolve = 1.0-smoothstep(0.08,0.34,length(fwidth(p)));
        float folded = 0.5+0.5*sin(p.x*28.0+p.z*14.0+curl*2.0);
        float active = spill*(0.58+0.42*surge)*(0.81+0.19*folded*resolve);
        float impact = length((p.xz-vec2(1.38,1.65))*vec2(0.72,1.10));
        float wave = 0.5+0.5*sin(TAU*(impact*1.17-forge_molten_phase*23.0));
        float pool_glow = smoothstep(0.23,0.91,wave)*resolve*(1.0-smoothstep(0.23,1.44,impact));
        vec3 flowing = mix(forge_rim_heat.rgb,forge_hot_core.rgb,0.29+0.71*active);
        vec3 resting = mix(forge_rim_heat.rgb,forge_hot_core.rgb,0.21+0.56*pool_glow);
        ALBEDO = mix(pigment,mix(resting,flowing,stream),max(stream,pool)*0.82);
        ALBEDO = mix(ALBEDO,forge_rim_heat.rgb,lip*0.20);
        EMISSION = ALBEDO*0.045+flowing*stream*(0.37+0.44*active)+
            resting*pool*(0.15+0.33*pool_glow)+forge_rim_heat.rgb*lip*0.26;
        ROUGHNESS = mix(baked_roughness,0.31,max(stream,pool));
        METALLIC = mix(baked_metallic,0.05,max(stream,pool));
    }
}
