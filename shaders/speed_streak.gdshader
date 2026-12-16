shader_type canvas_item;
render_mode unshaded;

// The four existing strips are safely outboard of the racing line.
// No screen texture, lookup texture or fullscreen pass.
uniform float flow_phase = 0.0;
uniform float flow_pace : hint_range(0.0,1.0) = 0.0;
uniform float boost_shape : hint_range(0.0,1.0) = 0.0;

void fragment() {
    float mirrored_x = mix(UV.x,1.0-UV.x,step(0.5,SCREEN_UV.x));
    float outward = mix(0.53,0.20,UV.y);
    float center = mix(0.54,outward,boost_shape);
    float width = mix(0.125,mix(0.045,0.17,UV.y),boost_shape);
    float aa = max(fwidth(mirrored_x)*0.7,0.015);
    float distance_to_spine = abs(mirrored_x-center);
    float spine = 1.0-smoothstep(max(width-aa,0.0),width+aa,distance_to_spine);
    float halo = (1.0-smoothstep(width,width+0.20,distance_to_spine))*0.24*boost_shape;
    float envelope = smoothstep(0.0,0.24,UV.y)*(1.0-smoothstep(0.63,1.0,UV.y));
    // Opposite edges share a cadence, with an offset between inner and outer
    // ribbons. A soft trailing notch avoids a hard on/off flash.
    float outer = step(0.37,abs(SCREEN_UV.x-0.5));
    float phase = fract(UV.y-flow_phase+outer*0.34);
    float packet = smoothstep(0.03,0.29,phase)*(1.0-smoothstep(0.49,0.91,phase));
    float flow = mix(0.55,mix(0.41,1.0,packet),flow_pace);
    vec3 shine = mix(COLOR.rgb,vec3(1.0,0.91,0.75),spine*boost_shape*0.31);
    COLOR = vec4(shine,COLOR.a*max(spine,halo)*envelope*flow);
}
