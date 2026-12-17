shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

uniform sampler2D beam_mask : repeat_disable, filter_linear_mipmap;
uniform vec4 haze_tint : source_color;
uniform float strength : hint_range(0.0,0.5) = 0.16;
uniform float range_far = 66.0;
varying float camera_fade;

void vertex() {
    vec3 origin = MODEL_MATRIX[3].xyz;
    vec3 eye = INV_VIEW_MATRIX[3].xyz;
    vec3 axis = vec3(eye.x-origin.x,0.0,eye.z-origin.z);
    float horizontal_range = length(axis);
    vec3 facing = vec3(0.0,0.0,1.0);
    if (horizontal_range > 0.005) {
        facing = axis / horizontal_range;
    }
    vec3 right = vec3(facing.z,0.0,-facing.x);
    MODELVIEW_MATRIX = VIEW_MATRIX * mat4(vec4(right,0.0),vec4(0.0,1.0,0.0,0.0),
        vec4(facing,0.0),vec4(origin,1.0));
    // Keep near passes clear and limit distant transparent coverage. Outside
    // this band the two triangles collapse before rasterization.
    float station_fade = INSTANCE_ID % 3 == 1 ? 0.84 : (INSTANCE_ID % 3 == 2 ? 0.92 : 1.0);
    camera_fade = smoothstep(6.5,15.0,horizontal_range)
        *(1.0-smoothstep(range_far-15.0,range_far,horizontal_range))*station_fade;
    if (horizontal_range < 6.5 || horizontal_range >= range_far) {
        VERTEX.xy = vec2(0.0);
    }
}

void fragment() {
    // Measured scalar incident light from a Cycles volume render. Neither
    // screen nor depth textures are read; opaque surroundings occlude it.
    float scatter = texture(beam_mask,UV).r;
    float rim = smoothstep(0.0,0.055,UV.x)*(1.0-smoothstep(0.945,1.0,UV.x));
    float dissipate = 1.0-smoothstep(0.72,1.0,UV.y);
    ALBEDO = haze_tint.rgb;
    ALPHA = clamp(scatter * rim * dissipate * strength * camera_fade,0.0,0.34);
}
