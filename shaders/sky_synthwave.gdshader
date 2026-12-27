shader_type canvas_item;

uniform vec4 sky_top : source_color = vec4(0.008, 0.010, 0.032, 1.0);
uniform vec4 sky_mid : source_color = vec4(0.025, 0.012, 0.068, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.26, 0.04, 0.22, 1.0);
uniform vec4 sun_top : source_color = vec4(1.0, 0.65, 0.14, 1.0);
uniform vec4 sun_bottom : source_color = vec4(1.0, 0.10, 0.56, 1.0);
uniform vec4 primary_neon : source_color = vec4(0.0, 0.92, 1.0, 1.0);
uniform float time_sec = 0.0;
uniform float beat_energy = 0.0;
uniform float beat_pulse = 0.0;
uniform float scroll_x = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	// Deep velvet midnight sky gradient — stays genuinely dark so neon pops!
	float h = clamp(uv.y, 0.0, 1.0);
	vec3 col = mix(sky_top.rgb, sky_mid.rgb, smoothstep(0.0, 0.62, h));
	col = mix(col, horizon_color.rgb, pow(smoothstep(0.45, 0.92, h), 2.1));
	// Deep abyss fade at the very bottom beneath the elevated highway.
	col = mix(col, vec3(0.006, 0.008, 0.022), smoothstep(0.84, 1.0, h));

	// Subtle crisp twinkling starfield in upper sky.
	if (h < 0.72) {
		vec2 s_uv = vec2(uv.x * 92.0 + scroll_x * 0.0025, uv.y * 44.0);
		vec2 s_id = floor(s_uv);
		vec2 s_f = fract(s_uv) - 0.5;
		float rnd = hash21(s_id);
		if (rnd > 0.935) {
			float d = length(s_f);
			float twinkle = 0.55 + 0.45 * sin(time_sec * (2.5 + rnd * 4.0) + rnd * 62.0);
			float star = smoothstep(0.11, 0.01, d) * twinkle * (1.0 - smoothstep(0.42, 0.72, h));
			vec3 sc = mix(vec3(0.65, 0.85, 1.0), primary_neon.rgb, step(0.975, rnd));
			col += sc * star * 0.72;
		}
	}

	// Iconic sliced retrowave midnight sun low on the horizon.
	vec2 aspect_uv = vec2((uv.x - 0.64) * 1.777, uv.y - 0.56);
	float sun_r = 0.165 + beat_energy * 0.008 + beat_pulse * 0.005;
	float sd = length(aspect_uv);
	if (sd < sun_r * 2.1) {
		float sun_glow = exp(-sd * 6.5) * (0.34 + beat_energy * 0.22);
		col += mix(sun_bottom.rgb, sun_top.rgb, 0.45) * sun_glow;
	}
	if (sd < sun_r) {
		float grad = clamp(0.5 - aspect_uv.y / (sun_r * 2.0), 0.0, 1.0);
		float stripe_zone = smoothstep(0.46, 0.80, uv.y);
		float stripe_wave = sin((uv.y - 0.52) * 135.0 - time_sec * 1.2);
		float cut = step(-0.35 + stripe_zone * 0.85, stripe_wave);
		vec3 s_col = mix(sun_bottom.rgb, sun_top.rgb, grad);
		float edge = smoothstep(sun_r, sun_r - 0.004, sd);
		col = mix(col, s_col * 0.92, edge * mix(1.0, cut, stripe_zone * 0.95));
	}

	// Subtle horizontal neon horizon haze beam.
	float h_band = exp(-abs(uv.y - 0.78) * 32.0);
	col += mix(horizon_color.rgb, primary_neon.rgb * 0.65, 0.35) * h_band * (0.32 + beat_energy * 0.25);

	COLOR = vec4(col, 1.0);
}
