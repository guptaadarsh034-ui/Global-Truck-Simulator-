shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform vec4 paint_color : source_color = vec4(0.025, 0.16, 0.42, 1.0);
uniform vec4 mud_color : source_color = vec4(0.12, 0.075, 0.035, 1.0);
uniform float metallic_amount : hint_range(0.0, 1.0) = 0.82;
uniform float clearcoat_amount : hint_range(0.0, 1.0) = 0.7;
uniform float dirt_amount : hint_range(0.0, 1.0) = 0.0;
uniform float mud_height : hint_range(0.0, 1.0) = 0.28;
uniform float rim_power : hint_range(0.5, 8.0) = 3.0;

void fragment() {
    vec3 view_dir = normalize(VIEW);
    float fresnel = pow(1.0 - max(dot(NORMAL, view_dir), 0.0), rim_power);
    float lower_body = 1.0 - smoothstep(mud_height - 0.08, mud_height + 0.08, UV.y);
    float procedural_grain = fract(sin(dot(floor(UV * 90.0), vec2(12.9898, 78.233))) * 43758.5453);
    float mud = clamp(dirt_amount * lower_body * (0.72 + procedural_grain * 0.28), 0.0, 1.0);
    ALBEDO = mix(paint_color.rgb, mud_color.rgb, mud);
    METALLIC = mix(metallic_amount, 0.08, mud);
    ROUGHNESS = mix(0.22, 0.92, mud);
    SPECULAR = 0.75;
    CLEARCOAT = clearcoat_amount * (1.0 - mud);
    CLEARCOAT_GLOSS = 0.92;
    EMISSION = paint_color.rgb * fresnel * 0.08;
}
