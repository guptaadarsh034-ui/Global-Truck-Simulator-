shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 dry_asphalt : source_color = vec4(0.075, 0.082, 0.09, 1.0);
uniform vec4 wet_asphalt : source_color = vec4(0.025, 0.035, 0.045, 1.0);
uniform float rain_wetness : hint_range(0.0, 1.0) = 0.0;
uniform float tire_track_strength : hint_range(0.0, 1.0) = 0.35;
uniform float ripple_scale : hint_range(0.5, 12.0) = 4.0;
uniform float ripple_speed : hint_range(0.0, 3.0) = 0.65;

float hash21(vec2 p) {
    p = fract(p * vec2(123.34, 456.21));
    p += dot(p, p + 45.32);
    return fract(p.x * p.y);
}

void fragment() {
    vec2 p = UV * vec2(18.0, 5.0);
    float tracks = exp(-pow((abs(UV.x - 0.34) - 0.105) * 26.0, 2.0));
    tracks += exp(-pow((abs(UV.x - 0.66) - 0.105) * 26.0, 2.0));
    float track_mask = clamp(tracks * tire_track_strength, 0.0, 0.75);
    float grain = hash21(floor(p * 9.0)) * 0.035;
    float ripple_phase = length(fract(UV * ripple_scale - TIME * ripple_speed) - vec2(0.5));
    float ripples = smoothstep(0.20, 0.17, abs(ripple_phase - 0.22)) * rain_wetness;
    float wet = clamp(rain_wetness * (1.0 - track_mask * 0.55), 0.0, 1.0);
    ALBEDO = mix(dry_asphalt.rgb, wet_asphalt.rgb, wet) + vec3(grain);
    ROUGHNESS = clamp(mix(0.94, 0.12, wet) + track_mask * 0.12 + ripples * 0.05, 0.08, 1.0);
    METALLIC = 0.02;
    SPECULAR = mix(0.22, 0.92, wet);
    NORMAL = normalize(vec3((dFdx(ripples) + dFdx(track_mask)) * 0.08, (dFdy(ripples) + dFdy(track_mask)) * 0.08, 1.0));
}
