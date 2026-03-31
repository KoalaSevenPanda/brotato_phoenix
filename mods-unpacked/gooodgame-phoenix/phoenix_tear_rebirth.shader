shader_type canvas_item;

uniform float radius : hint_range(0.0, 1300.0) = 0.0;
uniform float half_size : hint_range(1.0, 1300.0) = 650.0;
uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.0, 1.0) = 1.0;

void fragment() {
    vec2 uv = UV - vec2(0.5);
    float dist = length(uv) * 2.0 * half_size;

    float ring_r = radius;
    float ring_width = 40.0 + 60.0 * (1.0 - progress);
    float ring = smoothstep(ring_width, 0.0, abs(dist - ring_r));

    float inner_glow = smoothstep(ring_r * 0.9, 0.0, dist) * 0.35 * (1.0 - progress);

    float flicker = 0.85 + 0.15 * sin(TIME * 28.0 + dist * 0.04);

    vec3 core_color = vec3(1.0, 0.9, 0.3);
    vec3 ring_color = vec3(1.0, 0.35, 0.0);
    vec3 col = mix(ring_color, core_color, ring * 0.6) * flicker;

    float alpha = clamp((ring + inner_glow) * intensity, 0.0, 1.0);
    COLOR = vec4(col, alpha);
}
