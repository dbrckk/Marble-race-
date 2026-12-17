shader_type canvas_item;
render_mode unshaded;

// A stamped optical-glass badge in the start panel. It is not a second
// viewport, screen sample, shadow or effect that runs during a race.
uniform vec4 metal : source_color = vec4(1.0,0.70,0.36,1.0);
uniform vec4 ink : source_color = vec4(0.18,0.11,0.11,1.0);
uniform int circuit = 0;

float line(float at,float width,float aa) {
    return 1.0-smoothstep(width-aa,width+aa,abs(at));
}

void fragment() {
    float edge = min(min(UV.x*3.4,(1.0-UV.x)*3.4),min(UV.y,1.0-UV.y));
    float mount = smoothstep(0.007,0.03,edge);
    float aspect = abs(dFdy(UV.y))/max(abs(dFdx(UV.x)),0.0001);
    vec2 p = (UV-vec2(0.882,0.435))*vec2(aspect,1.0)*1.13;
    float aa = max(abs(dFdy(UV.y))*0.77,0.006);
    float radius = length(p);
    float disc = 1.0-smoothstep(0.353-aa,0.353+aa,radius);
    float shell = 1.0-smoothstep(0.411-aa,0.411+aa,radius);
    float bezel = line(radius-0.387,0.010,aa);
    float washer = line(radius-0.365,0.006,aa);
    float background_lit = smoothstep(0.17,0.98,UV.x)*
        (0.25+0.75*(1.0-smoothstep(0.06,0.60,abs(UV.y-0.32))));
    float silk = 0.5+0.5*sin((UV.x*aspect+UV.y*0.95)*10.0);
    float etch = line(UV.y-0.10,0.006,aa)*smoothstep(0.53,0.85,UV.x);
    vec3 surface = mix(ink.rgb*0.72,mix(ink.rgb,metal.rgb,0.22),
        0.22+background_lit*(0.62+silk*0.16));
    surface = mix(surface,metal.rgb,etch*0.25);

    // Glass with a broad refracted ribbon, a soft lower facet and one
    // controlled window reflection, all painted under the brand words.
    vec2 q = p/0.354;
    float height = sqrt(max(1.0-dot(q,q),0.0));
    vec3 n = vec3(q,height);
    float key = clamp(dot(n,vec3(-0.49,-0.65,0.58)),0.0,1.0);
    float low = smoothstep(-0.40,0.68,q.y-0.21*q.x);
    float projected = q.x+q.y*0.72+q.x*q.y*0.42;
    if (circuit == 1) {
        projected = q.x*0.61-q.y+0.29*abs(q.x+q.y*0.28);
    } else if (circuit == 2) {
        projected = q.x+q.y*0.27-q.y*q.y*0.43;
    }
    float ribbon = 1.0-smoothstep(0.25,0.48,abs(projected));
    float vein = line(projected-0.30,0.027,aa*2.7);
    vec3 glass = mix(ink.rgb*0.43,metal.rgb,0.09+0.34*key+0.20*low);
    glass = mix(glass,mix(ink.rgb,metal.rgb,0.77),ribbon*(0.40+height*0.35));
    glass = mix(glass,mix(metal.rgb,vec3(1.0,0.97,0.89),0.43),vein*0.61);
    float highlight = 1.0-smoothstep(0.12,0.41,
        length((q-vec2(-0.30,-0.35))*vec2(1.22,0.50)));
    glass = mix(glass,vec3(1.0,0.98,0.94),highlight*key*0.61);
    float far_key = line(radius-0.33,0.011,aa)*smoothstep(0.18,0.76,q.y+q.x*0.20);
    glass += metal.rgb*far_key*0.19;

    vec3 surround = mix(ink.rgb*0.64,metal.rgb*0.36,0.29+0.44*low);
    surface = mix(surface,surround,shell);
    surface = mix(surface,metal.rgb,bezel*(0.27+0.44*key));
    surface = mix(surface,ink.rgb*0.56,washer);
    surface = mix(surface,glass,disc);
    COLOR = vec4(surface,mount*0.98);
}
