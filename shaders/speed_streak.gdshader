shader_type canvas_item;
render_mode unshaded;

// The existing four strips remain outside the central racing line. No
// screen buffer reads, fullscreen pass, flash, or additional rectangles.
uniform float flow_phase = 0.0;
uniform float flow_pace : hint_range(0.0,1.0) = 0.0;
uniform float boost_shape : hint_range(0.0,1.0) = 0.0;
uniform int boost_room = -1;

void fragment() {
    float x = mix(UV.x,1.0-UV.x,step(0.5,SCREEN_UV.x));
    float sweep = smoothstep(0.05,0.94,UV.y);
    float center = mix(0.54,0.67-sweep*0.36,boost_shape);
    float width = mix(0.13,0.057+sweep*0.088,boost_shape);
    float aa = max(fwidth(x)*0.68,0.016);
    float distance_to_spine = abs(x-center);
    float spine = 1.0-smoothstep(max(width-aa,0.0),width+aa,distance_to_spine);
    float spill = (1.0-smoothstep(width,width+0.22,distance_to_spine))*0.23;
    float echo = (1.0-smoothstep(0.035,0.035+aa,abs(x-center-0.24)))*boost_shape*0.40;
    float envelope = smoothstep(0.0,0.29,UV.y)*(1.0-smoothstep(0.61,1.0,UV.y));
    float outer = step(0.37,abs(SCREEN_UV.x-0.5));
    float phase = fract(UV.y-flow_phase+outer*0.34);
    float packet = smoothstep(0.03,0.29,phase)*(1.0-smoothstep(0.49,0.91,phase));
    float flow = mix(0.63,mix(0.59,1.0,packet),flow_pace);
    vec3 shine = mix(COLOR.rgb,vec3(1.0,0.91,0.75),spine*boost_shape*0.32);
    float trace = max(max(spine,spill),echo);
    if (boost_room >= 0 && boost_shape > 0.001) {
        // Split the existing edge streak into two faint, tapered filaments.
        // Opacity stays bounded by the original HUD timing and viewport area.
        float gap = mix(0.25,0.11,sweep);
        float thread_at = (boost_room == 1 ? -1.0 : 1.0)*gap;
        float fiber = 1.0-smoothstep(0.021,0.021+aa,abs(x-center-thread_at));
        float ember = 1.0-smoothstep(0.013,0.013+aa,abs(x-center+thread_at*0.64));
        float head = smoothstep(0.03,0.24,phase)*(1.0-smoothstep(0.39,0.70,phase));
        float split = max(trace*0.76,max(fiber*(0.39+0.31*head),ember*0.26));
        float edge = smoothstep(0.0,0.14,x)*(1.0-smoothstep(0.84,1.0,x));
        trace = mix(trace,split*edge,boost_shape*0.82);
        vec3 foam = boost_room == 1 ? vec3(0.73,0.91,1.0) :
            (boost_room == 2 ? vec3(1.0,0.65,0.34) : vec3(1.0,0.87,0.50));
        shine = mix(shine,foam,boost_shape*(0.39+fiber*0.22));
    }
    COLOR = vec4(shine,COLOR.a*trace*envelope*flow);
}
