shader_type spatial;
render_mode unshaded, cull_disabled, blend_add, depth_draw_never;

// One shared instanced batch. Distinct trajectories and silhouettes,
// with no CPU particle simulation or extra light sources.
uniform vec4 mote_color : source_color = vec4(0.9,0.8,0.5,0.6);
uniform float drift_speed : hint_range(0.0,4.0) = 0.8;
uniform float drift_span : hint_range(0.0,1.2) = 0.35;
uniform int motion_style = 0;
// Stage time stops on pause (unlike the engine TIME uniform).
uniform float ambient_seconds = 0.0;
uniform float visual_quality : hint_range(0.0,1.0) = 0.0;
varying float luminosity;
varying float heat;
varying float individual_tint;

void vertex() {
    float seed = float(INSTANCE_ID);
    float variation = fract(seed * 0.6180339);
    float rate = drift_speed * mix(0.76,1.24,variation);
    float tick = ambient_seconds * rate + seed * 1.37;
    float phase = fract(ambient_seconds * rate * 0.18 + variation);
    individual_tint = variation;
    heat = 0.0;
    float size_factor = mix(0.72,1.18,variation);
    VERTEX *= size_factor;
    if (motion_style == 0) {
        // Little amber/green specks hover in a slow breeze. Two speeds
        // spread the rise and fall without ever switching a mote fully on.
        float breeze = sin(ambient_seconds*0.68 + seed*0.12);
        VERTEX.x += (0.72*sin(tick) + 0.28*breeze) * drift_span;
        VERTEX.y += sin(tick * 0.73 + seed * 0.31) * drift_span * 0.85;
        luminosity = 0.34 + 0.66 * pow(0.5 + 0.5 * sin(tick * 0.83 + seed),2.0);
    } else {
        float fade = smoothstep(0.0,0.16,phase) * (1.0-smoothstep(0.78,1.0,phase));
        if (motion_style == 1) {
            // Light crystalline flurries fall and drift with the breeze.
            VERTEX *= vec3(1.30,0.70,1.0);
            float spin = tick * 0.46;
            VERTEX.xz = mat2(vec2(cos(spin),sin(spin)),vec2(-sin(spin),cos(spin))) * VERTEX.xz;
            float gust = sin(ambient_seconds*0.83 + seed*0.17);
            VERTEX.x += (sin(tick * 0.68)*0.43 + gust*0.54) * drift_span;
            VERTEX.y -= (phase-0.5) * drift_span * 2.7;
            luminosity = fade * (0.79 + 0.21 * sin(tick * 1.3));
        } else {
            // Rising embers elongate, cool and shrink before disappearing.
            heat = 1.0-phase;
            VERTEX *= vec3(1.0-phase*0.42,1.1+heat*0.95,1.0-phase*0.42);
            // The hotter sparks climb straight; older ones peel away.
            float plume = sin(tick*0.88 + phase*2.7);
            VERTEX.x += plume * drift_span * mix(0.30,0.88,phase);
            VERTEX.y += (phase-0.5) * drift_span * 2.7;
            luminosity = fade * mix(0.34,1.0,heat);
        }
    }
    VERTEX.z += cos(tick * 0.52) * drift_span * 0.42;
}

void fragment() {
    vec3 tint = mote_color.rgb;
    if (motion_style == 0) {
        tint = mix(tint,vec3(1.0,0.83,0.43),individual_tint*0.34);
    } else if (motion_style == 1) {
        tint = mix(tint,vec3(0.96,0.99,1.0),individual_tint*0.45);
    } else {
        tint = mix(vec3(0.95,0.19,0.065),vec3(1.0,0.88,0.40),heat);
    }
    ALBEDO = tint;
    EMISSION = tint * mix(1.05,1.34,visual_quality);
    ALPHA = mote_color.a * luminosity * mix(0.78,1.0,visual_quality);
}
