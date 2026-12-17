shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Linear data: pigment, and the two tangent-space relief axes.
uniform sampler2D finish_map : filter_linear_mipmap, repeat_enable;
uniform int biome = 0;
uniform vec4 hardware_color : source_color;
uniform float metalness;
uniform float satin;
varying vec3 rail_point;
varying vec3 rail_normal;
varying vec3 longitudinal_view;
varying vec3 side_up_view;
varying vec3 crown_across_view;

void vertex() {
    rail_point = VERTEX;
    rail_normal = NORMAL;
    mat3 to_view = mat3(MODELVIEW_MATRIX);
    longitudinal_view = to_view*vec3(0.0,0.0,-1.0);
    side_up_view = to_view*vec3(0.0,1.0,0.0);
    crown_across_view = to_view*vec3(1.0,0.0,0.0);
}

float profile_line(float v,float center,float half_width,float aa) {
    return 1.0-smoothstep(half_width-aa,half_width+aa,abs(v-center));
}

void fragment() {
    // Match the existing procedural vertex palette in Compatibility and
    // linear renderers. This is not imported glTF COLOR_0.
    vec3 paint = COLOR.rgb;
    if (!OUTPUT_IS_SRGB) {
        paint = mix(pow((paint+0.055)/1.055,vec3(2.4)),
            paint/12.92,step(paint,vec3(0.04045)));
    }
    bool crown = abs(rail_normal.y) > 0.94;
    bool endcap = abs(rail_normal.z)>0.88;
    float height = clamp((rail_point.y+0.63)/1.26,0.0,1.0);
    float span = crown ? rail_point.x/0.57+0.5 : height;
    float u = (2.02-rail_point.z)/2.02;
    // End grain / cast end plates sample their actual cross-section.
    vec2 uv = vec2(endcap ? rail_point.x/0.57+0.5 : u,span);
    vec3 trim = texture(finish_map,uv).rgb;
    float aa = clamp(fwidth(span)*0.82,0.006,0.16);
    float silhouette = 1.0-smoothstep(0.028,0.15,aa);
    float panel = smoothstep(0.32,0.44,height)*
        (1.0-smoothstep(0.79,0.91,height));
    float face = endcap ? 0.0 : (crown ? 0.53 : 1.0);
    float dark_groove = profile_line(span,0.814,0.017,aa)*face;
    float bright_bevel = profile_line(span,0.777,0.012,aa)*face;

    // Real-sized pairs of countersunk screws inset into the broad web.
    // SDF coverage and derivatives keep the screw heads from twinkling.
    float station = abs(abs(rail_point.z)-1.62);
    float head_radius = length(vec2(station,abs(rail_point.y-0.18)));
    float head_aa = clamp(max(fwidth(rail_point.y),fwidth(rail_point.z))*0.72,0.008,0.12);
    float countersink = (1.0-smoothstep(0.075-head_aa,0.075+head_aa,head_radius))*
        silhouette*(crown || endcap ? 0.0 : panel);
    float bolt = (1.0-smoothstep(0.046-head_aa,0.046+head_aa,head_radius))*countersink;
    float slot = profile_line(rail_point.y+station*0.42,0.18,0.012,head_aa)*bolt;

    // Glaze the wood/brass, frosted alloy, or patinated black steel without
    // bleaching the top safety silhouette against the track.
    float register = (trim.r-0.49)*1.30;
    vec3 albedo = paint*(0.94+register*0.86 + bright_bevel*0.24-dark_groove*0.24);
    float crown_strip = profile_line(span,0.24,0.034,aa)+
        profile_line(span,0.76,0.034,aa);
    float safety_inlay = crown_strip*(crown ? 1.0 : 0.0)*silhouette;
    albedo = mix(albedo,hardware_color.rgb*(0.94+trim.r*0.12),safety_inlay*0.57);
    // A broad recessed band survives when the micro engraving has mip-faded.
    float liner = profile_line(height,0.585,0.070,aa)*face*(crown ? 0.0 : 1.0);
    float lip = profile_line(height,0.650,0.016,aa)*liner;
    albedo *= 1.0-liner*(biome == 1 ? 0.29 : 0.36);
    albedo = mix(albedo,hardware_color.rgb*(0.68+0.29*trim.r),lip*0.58);
    float temper_roughness = 0.0;
    if (biome == 2 && !crown && !endcap) {
        // Forge's baked oxide leaves the crown and safety edges alone.
        // On the recessed web, diffuse scale becomes polished bronze
        // where wear removes it; the small bounce is static, not a cue.
        float wear = smoothstep(0.39,0.72,trim.r);
        vec3 scale = paint*vec3(0.62,0.73,0.79);
        vec3 bronze = hardware_color.rgb*vec3(0.87,0.82,0.76);
        vec3 temper = mix(scale,bronze,wear);
        albedo = mix(albedo,temper,panel*0.69);
        temper_roughness = panel*(0.12-0.18*wear);
        EMISSION = temper*panel*0.033;
    } else if (biome == 2) {
        vec3 patina = paint*vec3(0.73,1.14,1.08);
        albedo = mix(albedo,patina,(1.0-smoothstep(0.30,0.50,trim.r))*panel*0.48);
    }
    albedo = mix(albedo,albedo*0.40,countersink*0.66);
    albedo = mix(albedo,hardware_color.rgb,bolt*(0.80-slot*0.65));
    ALBEDO = albedo;
    METALLIC = clamp(metalness+(crown ? 0.14 : bright_bevel*0.12)+bolt*0.15,0.0,0.9);
    ROUGHNESS = clamp(satin+(0.50-trim.r)*0.35+dark_groove*0.10-bolt*0.09+temper_roughness,0.23,0.86);
    SPECULAR = 0.37;
    if (!endcap) {
        vec3 t = normalize(longitudinal_view);
        vec3 b = crown ? crown_across_view : side_up_view;
        vec3 orthogonal = b-NORMAL*dot(b,NORMAL);
        b = orthogonal*inversesqrt(max(dot(orthogonal,orthogonal),0.0001));
        vec2 relief = (trim.gb-0.5)*2.0;
        NORMAL = normalize(NORMAL+(t*relief.x+b*relief.y)*0.39);
    }
}
