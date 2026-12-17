shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_back;

uniform sampler2D baked_deck : source_color, repeat_disable, filter_linear_mipmap;
uniform vec4 bank_accent : source_color;
uniform vec4 bank_pulse = vec4(0.0);
uniform int theme = 0;
uniform bool use_relief = false;
varying vec3 model_pos;
varying vec3 model_normal;
varying flat int bank_index;

void vertex() {
    model_pos = VERTEX;
    model_normal = NORMAL;
    bank_index = INSTANCE_ID / 2;
}

void fragment() {
    // Match the exact BoxMesh half used by the physical bank, with no parallax.
    vec2 uv = model_pos.xz / vec2(3.10,2.44) + vec2(0.5);
    vec4 stock = texture(baked_deck,uv);
    float ax = max(0.006,fwidth(model_pos.x));
    float az = max(0.006,fwidth(model_pos.z));
    float deck = smoothstep(0.52,0.93,model_normal.y);
    float edge = smoothstep(1.11,1.52,abs(model_pos.x));
    vec3 surface = stock.rgb * mix(0.56,1.0,deck);
    if (theme == 2) {
        // Keep charcoal tread and muted copper legible under the warm forge rig.
        surface = surface*1.23 + bank_accent.rgb*(0.031+0.026*edge)*deck;
    }
    float rim = (1.0-smoothstep(0.035,0.080+ax,abs(abs(model_pos.x)-1.30))) * deck;
    float pulse = bank_pulse[clamp(bank_index,0,3)];
    float travel = abs(uv.y-(1.0-pulse));
    float sheen = (1.0-smoothstep(0.12,0.38,travel))*pulse*rim;
    ALBEDO = mix(surface,bank_accent.rgb,0.16*rim+0.19*sheen);
    EMISSION = surface * deck * 0.029 + bank_accent.rgb*sheen*0.43;
    ROUGHNESS = clamp((theme == 0 ? 0.66 : (theme == 1 ? 0.41 : 0.53))
        +0.18*(0.50-stock.a)+0.05*edge,0.22,0.84);
    METALLIC = (theme == 2 ? 0.40 : 0.06)+0.19*rim;
    SPECULAR = 0.34;
    // One packed sample: height derivatives perturb the view-space normal
    // without additional texture taps, silhouette changes or gameplay relief.
    if (use_relief && deck > 0.5) {
        vec3 dx = dFdx(VERTEX);
        vec3 dy = dFdy(VERTEX);
        vec3 a = cross(dy,NORMAL);
        vec3 b = cross(NORMAL,dx);
        float determinant = dot(dx,a);
        vec3 gradient = (a*dFdx(stock.a)+b*dFdy(stock.a))*sign(determinant);
        float distance_fade = 1.0-smoothstep(0.040,0.16,max(ax,az));
        vec3 displaced = normalize(max(abs(determinant),0.0000001)*NORMAL
            - gradient*0.015*distance_fade);
        NORMAL = displaced;
    }
}
