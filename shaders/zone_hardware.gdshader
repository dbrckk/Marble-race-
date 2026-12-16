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
        ALBEDO = paint;
        EMISSION = paint*(0.064+0.055*facets);
        ROUGHNESS = 0.49-0.16*facets;
        METALLIC = 0.07;
        CLEARCOAT = detail_tier > 1.5 ? 0.25 : 0.0;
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
