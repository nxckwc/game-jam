
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_texture : hint_screen_texture, filter_linear;
uniform sampler2D static_texture : source_color, filter_linear, repeat_disable;

uniform float progress : hint_range(0.0, 1.0) = 0.0;

group_uniforms Interference;
uniform float slice_count : hint_range(8.0, 160.0) = 48.0;
uniform float noise_speed : hint_range(1.0, 40.0) = 18.0;
uniform float distortion_strength : hint_range(0.0, 0.2) = 0.065;
uniform float idle_distortion : hint_range(0.0, 0.05) = 0.008;
uniform float rgb_split : hint_range(0.0, 0.02) = 0.003;
uniform float noise_strength : hint_range(0.0, 1.0) = 0.12;
uniform float scanline_strength : hint_range(0.0, 1.0) = 0.12;

group_uniforms Signal;
uniform float signal_tearing : hint_range(0.0, 0.3) = 0.18;
uniform float vertical_jitter : hint_range(0.0, 0.2) = 0.035;
uniform float signal_noise : hint_range(0.0, 1.0) = 0.65;
uniform float dropout_strength : hint_range(0.0, 1.0) = 0.75;
group_uniforms;

float random(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 uv = UV;
	float tick = floor(TIME * noise_speed);

	// Signal instability peaks during synchronization.
	float instability = sin(progress * 3.14159265);
	instability = pow(max(instability, 0.0), 0.65);

	// ------------------------------------------------
	// IDLE STATIC
	// ------------------------------------------------

	float row = floor(uv.y * slice_count);
	float row_noise = random(vec2(row, tick));

	float tear = step(0.78, row_noise);

	float shift = (
		random(vec2(row + 20.0, tick)) - 0.5
	) * idle_distortion * tear;

	uv.x += shift;

	float band = floor(uv.y * 12.0);
	float band_random = random(vec2(band, tick * 0.5));

	uv.x += (band_random - 0.5)
		* idle_distortion
		* step(0.85, band_random);

	float split = rgb_split * 0.3;

	vec3 idle;

	idle.r = texture(
		static_texture,
		clamp(uv + vec2(split, 0.0), vec2(0.0), vec2(1.0))
	).r;

	idle.g = texture(
		static_texture,
		clamp(uv, vec2(0.0), vec2(1.0))
	).g;

	idle.b = texture(
		static_texture,
		clamp(uv - vec2(split, 0.0), vec2(0.0), vec2(1.0))
	).b;

	float grain = random(vec2(
		floor(UV.x * 320.0) + tick,
		floor(UV.y * 240.0)
	));

	idle += (grain - 0.5) * noise_strength * 0.4;

	float streak = step(
		0.97,
		random(vec2(floor(UV.y * 180.0), tick))
	);

	idle += streak * 0.045;

	float scanline = sin(UV.y * 240.0 * 6.283185);

	idle *= 1.0 - scanline_strength
		* (scanline * 0.5 + 0.5);

	// ------------------------------------------------
	// BROADCAST SYNCHRONIZATION
	// ------------------------------------------------

	vec2 signal_uv = UV;

	float sync_tick = floor(TIME * 14.0);

	// The entire picture briefly jumps vertically.
	float vertical_offset = (
		random(vec2(sync_tick, 7.0)) - 0.5
	) * vertical_jitter * instability;

	signal_uv.y += vertical_offset;

	// Horizontal tearing across the actual broadcast.
	float signal_row = floor(UV.y * 65.0);

	float tear_random = random(
		vec2(signal_row, tick)
	);

	float tear_mask = step(
		1.0 - instability * 0.45,
		tear_random
	);

	signal_uv.x += (
		random(vec2(signal_row + 90.0, tick)) - 0.5
	) * signal_tearing * tear_mask * instability;

	// Larger groups of unstable scanlines.
	float large_row = floor(UV.y * 9.0);

	float large_tear = random(
		vec2(large_row, sync_tick)
	);

	signal_uv.x += (
		large_tear - 0.5
	) * distortion_strength * instability;

	signal_uv = clamp(
		signal_uv,
		vec2(0.0),
		vec2(1.0)
	);

	// Convert local TV coordinates into screen coordinates.
	vec2 screen_scale = vec2(
		length(dFdx(SCREEN_UV)) /
		max(length(dFdx(UV)), 0.00001),

		length(dFdy(SCREEN_UV)) /
		max(length(dFdy(UV)), 0.00001)
	);

	vec2 distorted_screen_uv = SCREEN_UV
		+ (signal_uv - UV) * screen_scale;

	// RGB misalignment while the signal is unstable.
	float chromatic = rgb_split * instability * 3.0;
	vec2 rgb_offset = vec2(chromatic * screen_scale.x, 0.0);

	vec3 broadcast;

	broadcast.r = texture(
		screen_texture,
		distorted_screen_uv + rgb_offset
	).r;

	broadcast.g = texture(
		screen_texture,
		distorted_screen_uv
	).g;

	broadcast.b = texture(
		screen_texture,
		distorted_screen_uv - rgb_offset
	).b;

	// ------------------------------------------------
	// SIGNAL ACQUISITION
	// ------------------------------------------------

	// Full-frame signal dropouts, not a spatial reveal.
	float reception = smoothstep(0.12, 0.82, progress);

	float frame_random = random(
		vec2(sync_tick, 38.0)
	);

	float signal_lock = step(
		frame_random,
		reception
	);

	// Analog snow over the unstable picture.
	float snow = random(vec2(
		floor(UV.x * 240.0) + tick * 17.0,
		floor(UV.y * 180.0) + tick
	));

	float snow_amount = instability
		* signal_noise
		* (0.25 + grain * 0.75);

	broadcast = mix(
		broadcast,
		vec3(snow),
		snow_amount
	);

	// Random horizontal dropout lines.
	float dropout_row = floor(UV.y * 95.0);

	float dropout = step(
		1.0 - instability * 0.2,
		random(vec2(dropout_row, tick))
	);

	broadcast = mix(
		broadcast,
		vec3(snow * 0.6),
		dropout * dropout_strength * instability
	);

	// Switch between no signal and unstable reception.
	vec3 result = mix(
		idle,
		broadcast,
		signal_lock
	);

	// Fade only the interference overlay as the signal locks.
	float alpha = 1.0 - smoothstep(
		0.82,
		1.0,
		progress
	);

	COLOR = vec4(clamp(result, 0.0, 1.0), alpha);
}
