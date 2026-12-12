shader_type canvas_item;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float lifetime = 2.5;
uniform vec2 rect_size = vec2(1280.0, 720.0);
uniform vec2 origin = vec2(640.0, 480.0);
uniform float seed = 0.0;

uniform int count : hint_range(1, 200) = 110;
uniform float speed_min = 400.0;
uniform float speed_max = 1000.0;
uniform float spread_degrees = 55.0;
uniform float gravity = 1100.0;
uniform float drag = 2.2;
uniform float piece_size = 10.0;

float hash(float n) {
	return fract(sin(n * 12.9898 + seed * 78.233) * 43758.5453);
}

vec3 hsv2rgb(vec3 c) {
	vec4 K = vec4(1.0, 2.0 / 3.0, 1.0 / 3.0, 3.0);
	vec3 p = abs(fract(c.xxx + K.xyz) * 6.0 - K.www);
	return c.z * mix(K.xxx, clamp(p - K.xxx, 0.0, 1.0), c.y);
}

void fragment() {
	vec2 p = UV * rect_size;
	float t = progress * lifetime;
	float life_fade = 1.0 - smoothstep(0.75, 1.0, progress);
	vec4 res = vec4(0.0);

	for (int i = 0; i < count; i++) {
		float fi = float(i);

		// Tiny random delay so the burst isn't perfectly uniform.
		float ti = t - hash(fi + 11.0) * 0.08;
		if (ti < 0.0) continue;

		// Launch velocity: a cone pointing up.
		float ang = -PI * 0.5 + (hash(fi + 1.0) - 0.5) * 2.0 * radians(spread_degrees);
		float spd = mix(speed_min, speed_max, hash(fi + 2.0));
		vec2 v0 = vec2(cos(ang), sin(ang)) * spd;

		// Motion with drag and gravity (closed form, no simulation needed).
		vec2 vt = vec2(0.0, gravity) / drag;
		float e = exp(-drag * ti);
		vec2 pos = origin + vt * ti + (v0 - vt) * (1.0 - e) / drag;
		pos.x += sin(ti * (3.0 + hash(fi + 3.0) * 4.0) + fi) * 12.0 * (1.0 - e);

		float hx = piece_size * mix(0.5, 1.0, hash(fi + 4.0));
		float hy = hx * mix(0.4, 0.8, hash(fi + 5.0));

		vec2 d = p - pos;
		if (dot(d, d) > hx * hx * 4.0) continue;

		// Spin.
		float rot = hash(fi + 6.0) * TAU + ti * (hash(fi + 7.0) - 0.5) * 16.0;
		float cs = cos(rot);
		float sn = sin(rot);
		vec2 q = vec2(cs * d.x + sn * d.y, -sn * d.x + cs * d.y);

		// Fake 3D flip by squeezing the width.
		float flip = cos(ti * (6.0 + hash(fi + 8.0) * 8.0) + fi);
		float fw = max(abs(flip), 0.15);

		float edge = min(hx * fw - abs(q.x), hy - abs(q.y));
		float a = clamp(edge + 0.5, 0.0, 1.0) * life_fade;
		if (a <= 0.0) continue;

		vec3 col = hsv2rgb(vec3(hash(fi + 9.0), 0.75, 1.0));
		col *= 0.65 + 0.35 * abs(flip);

		res.rgb = col * a + res.rgb * (1.0 - a);
		res.a = a + res.a * (1.0 - a);
	}

	COLOR = vec4(res.rgb / max(res.a, 0.0001), res.a);
}