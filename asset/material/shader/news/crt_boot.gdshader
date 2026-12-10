shader_type canvas_item;
render_mode unshaded;

uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 center_distance = abs(UV * 2.0 - 1.0);
	float width = mix(0.012, 1.03, smoothstep(0.04, 0.36, progress));
	float height = mix(0.006, 1.03, smoothstep(0.32, 0.94, progress));
	vec2 edge = max(fwidth(UV) * 2.0, vec2(0.001));
	vec2 inside = 1.0 - smoothstep(vec2(width, height) - edge,
			vec2(width, height) + edge, center_distance);
	float aperture = inside.x * inside.y;
	float glow = smoothstep(0.03, 0.14, progress)
			* (1.0 - smoothstep(0.32, 0.70, progress));
	float light = aperture * glow;
	float alpha = 1.0 - aperture + light;
	COLOR = vec4(vec3(0.85, 0.96, 1.0) * light / max(alpha, 0.0001), alpha);
}
