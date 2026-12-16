shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform int kind = 0;
uniform float detail_tier = 1.0;
uniform float surface_event = 0.0;
uniform bool vent_is_hot = false;
uniform vec4 highlight : source_color;
varying vec3 local_position;
varying vec3 local_normal;
varying vec3 linear_paint;

void vertex() {
    local_position = VERTEX;
    local_normal = NORMAL;
    linear_paint = COLOR.rgb;
}

void fragment() {
    vec3 input_paint = clamp(linear_paint,vec3(0.0),vec3(1.0));
    vec3 display_paint = mix(input_paint*12.92,
        1.055*pow(input_paint,vec3(0.416667))-0.055,step(vec3(0.0031308),input_paint));
    vec3 paint = OUTPUT_IS_SRGB ? display_paint : input_paint;
    float face = smoothstep(0.27,0.93,local_normal.y);
    float bright = smoothstep(0.20,0.56,dot(input_paint,vec3(0.2126,0.7152,0.0722)));
    float aa = max(0.012,fwidth(local_position.x)*0.84);
    if (kind == 0) {
        float rails = (1.0-smoothstep(0.04,0.14+aa,abs(abs(local_position.x)-1.39)))*face;
        // A short paired streak runs with the accepted physical boost, in
        // the driving direction, and never paints a false steering arrow.
        float head = mix(-3.25,3.25,surface_event);
        float sweep = (1.0-smoothstep(0.20,1.05,abs(local_position.z-head)))*rails*surface_event;
        ALBEDO = mix(paint,highlight.rgb,0.12*rails+0.29*sweep);
        EMISSION = paint*0.055+highlight.rgb*(0.075*rails+0.63*sweep);
        ROUGHNESS = 0.57-0.18*bright;
        METALLIC = 0.32+0.20*bright;
    } else if (kind == 1) {
        float facets = face*bright;
        // The GLB runs from -3.25 to +3.25 metres. Local -Z is the
        // physical down-course lip; the ice remains slick up to that edge.
        // Freeze-whiten the last piece of ice, never paint a fake grip lane.
        float depth = clamp(local_position.z+3.25,0.0,6.50);
        float edge_aa = clamp(fwidth(depth)*0.68,0.014,0.19);
        float scratch_aa = clamp(fwidth(local_position.x)*2.65,0.026,0.28);
        float crust = 0.0;
        float rim = 0.0;
        float abrasion = 0.0;
        // Beyond 1.2m the bounded masks are exactly zero. Keep the
        // derivatives uniform, but skip frost work on the rest of the plate.
        if (depth < 1.2 && face > 0.0) {
            float cleave = 0.74+0.10*sin(local_position.x*6.5)
                +0.04*sin(local_position.x*16.0+1.6);
            crust = (1.0-smoothstep(cleave-0.075,cleave+0.11+edge_aa,depth))*face;
            rim = (1.0-smoothstep(0.083,0.132+edge_aa,depth))*face;
            // Scuffs are embedded in the frosted edge, with broad anti-
            // aliasing and no temporal shimmer or flashing hazard color.
            float scratch = abs(fract((local_position.x+0.037*depth)*2.65)-0.5);
            abrasion = (1.0-smoothstep(0.061,0.104+scratch_aa,scratch))
                *crust*smoothstep(0.045,0.22,depth)*(1.0-0.66*rim);
        }
        // A dark trapped-ice band behind the existing cyan rim makes
        // the break readable. Cyan hairlines stay inside that material;
        // the signaled way around the shutter remains separate and amber.
        ALBEDO = mix(paint,paint*vec3(0.35,0.55,0.76),0.84*crust);
        ALBEDO = mix(ALBEDO,highlight.rgb,0.19*rim+0.32*abrasion);
        EMISSION = paint*(0.064+0.055*facets)+highlight.rgb*(0.022*crust+0.095*rim+0.054*abrasion);
        ROUGHNESS = clamp(0.49-0.16*facets+0.28*crust-0.09*abrasion,0.0,1.0);
        METALLIC = 0.07;
        CLEARCOAT = detail_tier > 1.5 ? 0.25*(1.0-0.84*crust) : 0.0;
    } else {
        float radius = length(local_position.xz);
        float core = (1.0-smoothstep(0.25,1.22,radius))*face;
        float convection = core*surface_event*(0.22+0.78*(1.0-bright));
        vec3 heat = (vent_is_hot ? highlight.rgb : mix(highlight.rgb,vec3(0.95,0.60,0.30),0.52));
        ALBEDO = mix(paint,heat,convection*0.20);
        EMISSION = paint*0.068+heat*convection*(vent_is_hot ? 0.66 : 0.27);
        ROUGHNESS = 0.57-0.21*bright;
        METALLIC = 0.40+0.19*bright;
    }
    SPECULAR = 0.31;
}
