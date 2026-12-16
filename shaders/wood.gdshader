shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec4 timber_color : source_color = vec4(0.75,0.53,0.33,1);
uniform sampler2D oak_albedo : source_color, repeat_enable, filter_linear_mipmap;
uniform sampler2D oak_normal : hint_normal, repeat_enable, filter_linear_mipmap;
// A linear packed tile replaces both wood reads on non-timber courses.
uniform sampler2D road_surface : repeat_enable, filter_linear_mipmap;
uniform float grain_offset = 0.0;
// Road finish: timber (0), frost lacquer (1), brushed alloy (2).
// The showroom's original timber remains independent of the selected road.
uniform int surface_finish = 0;
uniform float visual_quality = 1.0;
varying vec3 local_pos;

void vertex() {
    local_pos = VERTEX;
}
void fragment() {
    vec2 uv = vec2(local_pos.x*0.27+grain_offset, local_pos.z*0.16+grain_offset*0.4);
    if (surface_finish == 1) {
        uv *= vec2(0.72,1.08);
    } else if (surface_finish == 2) {
        uv *= vec2(1.16,0.55);
    }
    vec2 uv_dx = dFdx(uv);
    vec2 uv_dy = dFdy(uv);
    float detail = visual_quality < 0.5 ? 0.0 : 1.0-smoothstep(14.0,28.0,-VERTEX.z);
    NORMAL_MAP = vec3(0.5,0.5,1.0);
    NORMAL_MAP_DEPTH = 0.0;
    if (surface_finish == 0) {
        vec3 fibers = texture(oak_albedo,uv).rgb;
        ALBEDO = timber_color.rgb * mix(vec3(0.80),fibers*1.54,0.73);
        float phase_width = dot(abs(uv_dx)+abs(uv_dy),vec2(115.0,11.7));
        float filament_visibility = 1.0-smoothstep(0.65,3.141593,phase_width);
        float filament_roughness = 0.0;
        if (detail > 0.0) {
            NORMAL_MAP = textureGrad(oak_normal,uv,uv_dx,uv_dy).rgb;
            NORMAL_MAP_DEPTH = 0.27*detail;
            if (filament_visibility > 0.0) {
                float phase = uv.x * 115.0 + sin(uv.y * 9.0) * 1.3;
                filament_roughness = sin(phase)*0.045*detail*filament_visibility;
            }
        }
        ROUGHNESS = clamp(0.68 + filament_roughness + (1.0 - fibers.r) * 0.12, 0.53, 0.91);
        SPECULAR = 0.18;
    } else {
        vec3 tile = textureGrad(road_surface,uv,uv_dx,uv_dy).rgb;
        if (detail > 0.0) {
            vec2 xy = tile.gb*2.0-1.0;
            float nz = sqrt(max(1.0-dot(xy,xy),0.0));
            NORMAL_MAP = vec3(tile.gb,nz*0.5+0.5);
            NORMAL_MAP_DEPTH = detail * (surface_finish == 1 ? 0.16 : 0.20);
        }
        // Resolve main's polished/satin variation from the dedicated
        // packed pigment, never the timber sample. Fade it before mip
        // transitions can make distant specular highlights sparkle.
        float resolve = detail*(1.0-smoothstep(0.09,0.32,length(uv_dx)+length(uv_dy)));
        float polish_map = smoothstep(0.32,0.79,tile.r);
        if (surface_finish == 1) {
            ALBEDO = timber_color.rgb * (0.72 + tile.r*0.48);
            SPECULAR = 0.45;
            ROUGHNESS = clamp(mix(0.52,0.32,tile.r)-polish_map*resolve*0.075,0.28,0.53);
            CLEARCOAT = 0.18+polish_map*resolve*0.10;
        } else {
            ALBEDO = timber_color.rgb * (0.74 + tile.r*0.48);
            METALLIC = 0.34;
            SPECULAR = 0.36;
            ROUGHNESS = clamp(mix(0.63,0.42,tile.r)-(polish_map-0.5)*resolve*0.06,0.38,0.64);
        }
    }
}
