shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform int theme = 0;
uniform vec4 resonance : source_color;
varying vec3 model_pos;
varying vec3 model_normal;
varying vec3 vertex_paint;
varying flat vec2 spring_data;

void vertex() {
    model_pos = VERTEX;
    model_normal = NORMAL;
    vertex_paint = COLOR.rgb;
    spring_data = INSTANCE_CUSTOM.rg;
}

float ring(float x, float center, float width, float feather) {
    return 1.0-smoothstep(max(width-feather,0.0),width+feather,abs(x-center));
}

void fragment() {
    vec3 n = normalize(model_normal);
    float top = smoothstep(0.55,0.92,n.y);
    float wall = 1.0-smoothstep(0.30,0.88,abs(n.y));
    float r = length(model_pos.xz);
    float h = model_pos.y;
    float polar = atan(model_pos.z,model_pos.x+0.00001);
    float angle_foot = max(0.006,length(fwidth(model_pos.xz))/max(0.16,r));
    float radial_foot = clamp(fwidth(r)*0.82,0.006,0.090);
    float vertical_foot = clamp(fwidth(h)*0.82,0.006,0.075);
    float distant = 1.0-smoothstep(0.09,0.24,angle_foot);
    float segments = theme == 0 ? 8.0 : (theme == 1 ? 6.0 : 10.0);
    float repeating = cos(polar*segments);
    float ticks = smoothstep(0.70,0.91,repeating)*distant;
    float dais = ring(r,0.48,0.035,radial_foot)*top;
    float dial = ring(r,0.21,0.110,radial_foot)*top;
    float engraved = ring(r,0.33,0.020,radial_foot)*top*ticks;
    float flange = ring(abs(h),0.237,0.057,vertical_foot)*wall;
    float gasket = ring(abs(h),0.132,0.029,vertical_foot)*wall;
    float spring = ring(h+0.027*sin(polar*segments),0.0,0.102,vertical_foot)*wall;
    float tier = clamp(spring_data.g,0.0,1.0);
    float trim = (0.50+0.30*tier)*(0.42*dais+0.19*engraved+0.21*flange);

    // glTF COLOR_0 is linear and multiplies the existing instance brightness.
    vec3 paint = clamp(vertex_paint,vec3(0.0),vec3(1.0));
    vec3 srgb = mix(12.92*paint,1.055*pow(paint,vec3(0.416667))-0.055,
        step(vec3(0.0031308),paint));
    paint = OUTPUT_IS_SRGB ? srgb : paint;
    float panel = smoothstep(-0.15,0.35,repeating)*distant;
    paint *= 0.95-0.18*gasket-0.13*dial+0.07*panel*spring;
    paint = mix(paint,resonance.rgb,trim);
    float hit = clamp(spring_data.r,0.0,1.0);
    float resonance_band = ring(abs(h),0.13+0.31*(1.0-hit),0.053,vertical_foot)*wall;
    float rebound = hit*(0.62*resonance_band+0.24*spring+0.24*dais+0.09*dial);
    ALBEDO = mix(paint,resonance.rgb,0.34*rebound);
    EMISSION = paint*0.040+resonance.rgb*(0.16*spring+0.43*rebound);
    ROUGHNESS = clamp((theme == 0 ? 0.61 : (theme == 1 ? 0.38 : 0.48))-
        0.19*max(flange,dais)+gasket*0.17,0.24,0.76);
    METALLIC = (theme == 2 ? 0.37 : 0.12)+0.23*max(flange,dais);
    SPECULAR = 0.33;
}
