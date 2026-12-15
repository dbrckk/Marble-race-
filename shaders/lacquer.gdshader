shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 pigment : source_color = vec4(0.85,0.46,0.32,1.0);
uniform sampler2D micro_texture : repeat_enable, filter_linear_mipmap;
uniform float polish = 0.68;
uniform float visual_quality = 1.0;
uniform float metal_finish = 0.045;
varying vec3 local_p;
varying vec3 local_normal;

void vertex() {
    local_p = VERTEX;
    local_normal = NORMAL;
}

void fragment() {
    // One filtered sample on the dominant local face; vertical sides no
    // longer compress the paint grain into a thin horizontal strip.
    vec3 n = abs(local_normal);
    vec2 uv = local_p.xz;
    if (n.x > n.y && n.x > n.z) {
        uv = local_p.zy;
    } else if (n.z > n.y) {
        uv = local_p.xy;
    }
    // Fade unresolved micro-detail instead of shimmering in motion.
    // Evaluate derivatives before the uniform quality branch.
    vec3 footprint = fwidth(local_p);
    float detail = 1.0 - smoothstep(0.08,0.28,max(footprint.x,max(footprint.y,footprint.z)));
    vec3 micro = vec3(0.5);
    float flecks = 0.0;
    if (visual_quality > 0.5 && detail > 0.01) {
        vec3 sample_paint = texture(micro_texture,uv*5.0).rgb;
        micro = mix(micro,sample_paint,detail);
        flecks = smoothstep(0.88,0.98,sample_paint.g)*0.075*detail;
    }
    float fibers = (micro.r-0.5)*0.085;
    float facing = clamp(dot(normalize(NORMAL),normalize(VIEW)),0.0,1.0);
    float edge = 1.0-facing;
    float polish_edge = edge*edge*edge;

    vec3 paint = pigment.rgb*(0.96+fibers)+vec3(flecks);
    paint = mix(paint,paint*1.16+vec3(0.012),polish_edge*0.31);
    ALBEDO = clamp(paint,vec3(0.0),vec3(1.0));
    ROUGHNESS = clamp(0.43-polish*0.24+(micro.b-0.5)*0.084,0.14,0.52);
    METALLIC = metal_finish;
    SPECULAR = 0.86;
    CLEARCOAT = polish;
}
