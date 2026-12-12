
shader_type canvas_item;
render_mode unshaded;

group_uniforms Display;
uniform float brightness : hint_range(0.5, 1.5) = 1.0;
uniform vec4 ambient_tint : source_color = vec4(0.85, 0.82, 0.95, 1.0);
uniform float tint_strength : hint_range(0.0, 1.0) = 0.04;

group_uniforms Room_Lighting;
uniform vec4 light_color : source_color = vec4(0.65, 0.45, 0.85, 1.0);
uniform float light_strength : hint_range(0.0, 1.0) = 0.06;
uniform float light_angle : hint_range(-180.0, 180.0) = 45.0;

group_uniforms Lamp_Reflection;
uniform vec4 lamp_color : source_color = vec4(0.15, 0.80, 0.65, 1.0);
uniform vec2 lamp_position = vec2(0.12, -0.08);
uniform vec2 lamp_size = vec2(0.20, 0.28);
uniform float lamp_strength : hint_range(0.0, 1.0) = 0.06;

group_uniforms Bezel;
uniform float bezel_shadow : hint_range(0.0, 1.0) = 0.12;
uniform float bezel_width : hint_range(0.001, 0.1) = 0.012;

group_uniforms Surface;
uniform float reflection_strength : hint_range(0.0, 1.0) = 0.035;
uniform float reflection_angle : hint_range(-180.0, 180.0) = 35.0;
uniform float reflection_width : hint_range(0.01, 1.0) = 0.30;
uniform float reflection_offset : hint_range(-1.0, 1.0) = -0.30;
group_uniforms;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 uv = UV;
	vec4 original = texture(TEXTURE, uv);
	vec3 col = original.rgb;

	// Preserve the monitor's own brightness.
	col *= brightness;
	col = mix(
		col,
		col * ambient_tint.rgb,
		tint_strength
	);

	// Flat directional ambient lighting.
	float angle = radians(light_angle);
	vec2 direction = vec2(cos(angle), sin(angle));

	float lighting = clamp(
		0.5 - dot(uv - 0.5, direction),
		0.0,
		1.0
	);

	col += light_color.rgb * lighting * light_strength;

	// Subtle reflection from the lava lamp.
	vec2 lamp_uv = (uv - lamp_position)
		/ max(lamp_size, vec2(0.001));

	float lamp = exp(-dot(lamp_uv, lamp_uv) * 2.0);

	col += lamp_color.rgb * lamp * lamp_strength;

	// Straight reflection across the flat glass.
	float reflection_rad = radians(reflection_angle);

	vec2 reflection_dir = vec2(
		cos(reflection_rad),
		sin(reflection_rad)
	);

	float reflection_dist = abs(
		dot(uv - 0.5, reflection_dir)
		- reflection_offset
	);

	float reflection = 1.0 - smoothstep(
		0.0,
		reflection_width,
		reflection_dist
	);

	col += light_color.rgb
		* reflection
		* reflection_strength;

	// Narrow rectangular bezel shadow.
	vec2 edges = min(uv, 1.0 - uv);

	float shadow = 1.0 - smoothstep(
		0.0,
		bezel_width,
		min(edges.x, edges.y)
	);

	col *= 1.0 - shadow * bezel_shadow;

	COLOR = vec4(
		clamp(col, 0.0, 1.0),
		original.a
	) * tint;
}
