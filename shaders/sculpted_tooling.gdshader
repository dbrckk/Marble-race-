shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Geometry is authored once in the existing bank, roof and crest batches.
uniform vec4 tint : source_color;
uniform vec4 accent : source_color;
uniform int theme = 0;
uniform int part = 0; // 0 bank plate; 1 architectural casing; 2 light housing.
uniform bool detail = false;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 model_pos;
varying vec3 model_normal;

void vertex() {
    model_pos = VERTEX;
    model_normal = NORMAL;
}

float line(float value, float center, float width, float feather) {
    return 1.0-smoothstep(max(0.0,width-feather),width+feather,abs(value-center));
}

void fragment() {
    vec3 n = normalize(model_normal);
    vec3 top = abs(n);
    float ax = max(0.007,fwidth(model_pos.x)*0.72);
    float az = max(0.007,fwidth(model_pos.z)*0.72);
    vec3 paint = tint.rgb;
    if (part == 0) {
        float deck = smoothstep(0.65,0.93,n.y);
        float edge = smoothstep(1.16-ax,1.49+ax,abs(model_pos.x));
        float bevel = line(abs(model_pos.x),1.25,0.048,ax);
        float rebate = line(abs(model_pos.x),1.36,0.049,ax);
        float shoulders = smoothstep(0.70,0.94,abs(model_pos.x));
        float tread_phase = fract(model_pos.z*3.1+(theme == 0 ? 0.0 : abs(model_pos.x)*0.30));
        float cuts = line(tread_phase,0.48,0.081,clamp(az*3.1,0.016,0.17));
        float antiglare = 1.0-smoothstep(0.034,0.11,az);
        float head = length(vec2(abs(model_pos.x)-1.44,abs(model_pos.z)-0.74));
        float fixings = (1.0-smoothstep(0.020,0.061+ax,head))*deck;
        if (detail) {
            vec2 uv = vec2(model_pos.x,model_pos.z)*vec2(0.52,0.37);
            float tooling = texture(grain,uv).r;
            paint *= (0.84+tooling*0.23);
        }
        paint *= 1.0-0.31*max(edge,1.0-deck)-0.15*cuts*shoulders*deck*antiglare;
        paint = mix(paint,accent.rgb,deck*(0.39*bevel+0.12*rebate)+0.29*fixings);
        ROUGHNESS = theme == 1 ? 0.34+0.11*edge : 0.62-0.12*bevel;
        METALLIC = theme == 2 ? 0.48 : 0.08;
    } else if (part == 1) {
        // Preserve the architecture mesh's hand-authored vertex colors.
        // Narrow folded lips and moving reflections stay off the race line.
        float panel_z = abs(model_pos.z);
        float cap = max(line(panel_z,0.27,0.035,az),line(panel_z,1.39,0.046,az));
        float join = line(abs(model_pos.x),0.73,0.036,ax);
        float face = 0.79+0.16*top.y+0.055*top.z;
        paint *= COLOR.rgb*face;
        paint = mix(paint,accent.rgb,0.22*cap+0.10*join*top.z);
        ROUGHNESS = theme == 0 ? 0.57 : 0.36;
        METALLIC = theme == 2 ? 0.54 : 0.12;
    } else {
        // Recessed diffuser within the original box, not a light or pass.
        float seam = line(model_pos.z,0.0,0.036,az);
        float lens = 1.0-smoothstep(0.21,0.35,abs(model_pos.z));
        lens *= (0.76+0.24*top.y)*(1.0-0.73*seam);
        paint = mix(tint.rgb*0.19,tint.rgb*0.92,lens);
        EMISSION = tint.rgb*lens*(theme == 1 ? 0.43 : 0.64);
        ROUGHNESS = 0.36;
        METALLIC = 0.22;
    }
    ALBEDO = paint;
}
