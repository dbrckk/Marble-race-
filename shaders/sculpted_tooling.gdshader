shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Geometry is authored once in the existing bank, roof and crest batches.
uniform vec4 tint : source_color;
uniform vec4 accent : source_color;
uniform int theme = 0;
uniform int part = 0; // 0 bank plate; 1 gallery rib; 2 light housing; 3 canopy.
uniform float gallery_width = 1.0;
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
    } else if (part == 1 || part == 3) {
        // Large-scale joinery, fractures and stiffeners read at racing distance.
        // Narrower marks fade through derivatives instead of flickering in motion.
        bool canopy = part == 3;
        float u = canopy ? model_pos.x : model_pos.z;
        float v = canopy ? model_pos.z : model_pos.x;
        float s = canopy ? abs(u)/max(0.1,gallery_width*0.5) : abs(u)/0.31;
        float t = canopy ? abs(v)/1.50 : abs(v)/max(0.1,gallery_width*0.5);
        float du = max(0.006,fwidth(u));
        float dv = max(0.006,fwidth(v));
        float ds = max(0.009,fwidth(s));
        float dt = max(0.009,fwidth(t));
        float fade = 1.0-smoothstep(0.055,0.22,max(du,dv));
        float rim = line(s,0.82,0.047,ds);
        float foot = line(t,0.86,0.052,dt);
        float seam = line(t,0.72,0.014,dt);
        float broad = (1.0-smoothstep(0.56-ds,0.63+ds,s))
            *(1.0-smoothstep(0.68-dt,0.76+dt,t));
        float face = 0.79+0.15*top.y+0.055*top.z;
        vec3 base = tint.rgb*COLOR.rgb*face;
        paint = base*(0.9+0.14*broad-0.18*seam);
        if (theme == 0) {
            // Alternating wood panels, dark rebates and broad brass cross straps.
            float knot = sin(v*7.0+sin(u*8.5)*1.3);
            float plank = sin(u*29.0+knot*0.26);
            float pin = (1.0-smoothstep(0.08,0.125+ds,length(
                vec2((s-0.65)*1.6,(t-0.865)*4.0))))*fade;
            paint *= 0.98+0.105*plank*fade+0.04*knot*fade;
            paint = mix(paint,accent.rgb,0.36*rim+0.56*foot+0.25*pin);
            ROUGHNESS = 0.65-0.27*max(rim,foot);
            METALLIC = 0.06+0.34*max(rim,foot);
        } else if (theme == 1) {
            // Aligned opaque ice strata with prismatic cyan seams and frost lips.
            float layer = s+t*0.7+0.12*sin(v*4.0);
            float fracture = line(fract(layer*3.1),0.38,0.049,clamp((ds+dt)*3.1,0.013,0.23));
            float slab = 0.5+0.5*cos(layer*14.1);
            paint *= mix(vec3(0.76,0.91,1.04),vec3(1.05,1.10,1.10),slab);
            paint = mix(paint,accent.rgb,0.24*rim+0.28*foot+0.37*fracture*fade);
            ROUGHNESS = 0.34+0.23*max(foot,fracture);
            METALLIC = 0.10;
        } else {
            // Recessed panel, folded copper flanges and regularly stamped rivets.
            float pitch = v*3.2;
            float stud = 1.0-smoothstep(0.09,0.16+(dv+ds)*2.1,
                length(vec2((s-0.80)*3.0,fract(pitch+0.5)-0.5)));
            float flute = line(s,0.49,0.039,ds)*broad;
            paint *= 1.0-0.32*flute+0.14*broad;
            paint = mix(paint,accent.rgb,0.58*rim+0.30*foot+0.55*stud*fade);
            ROUGHNESS = 0.47-0.13*max(rim,foot)+0.17*flute;
            METALLIC = 0.33+0.19*rim;
        }
        // Tiny ambient lift only on the authored marks, no extra light node.
        EMISSION = paint*(0.045+0.055*max(rim,foot));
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
