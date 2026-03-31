shader_type canvas_item;

uniform float radius = 0.0;
uniform float max_radius = 600.0;
uniform float alpha = 1.0;
uniform float half_size = 650.0;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv) * half_size * 2.0;
	float ring_width = 40.0;
	float ring = smoothstep(radius - ring_width, radius, dist) * smoothstep(radius + ring_width * 0.4, radius, dist);
	float inner_glow = smoothstep(radius * 0.9, 0.0, dist) * 0.35;
	float flicker = sin(TIME * 18.0 + dist * 0.05) * 0.12 + 0.88;
	vec3 fire_color = mix(vec3(1.0, 0.9, 0.1), vec3(1.0, 0.3, 0.0), dist / max(radius, 1.0));
	float total_alpha = (ring + inner_glow) * alpha * flicker;
	COLOR = vec4(fire_color, total_alpha);
}
