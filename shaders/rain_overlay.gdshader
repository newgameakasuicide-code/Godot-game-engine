shader_type canvas_item;

uniform float time_sec = 0.0;
uniform float speed_ratio = 0.0;
uniform float nitro_amount = 0.0;
uniform float beat_pulse = 0.0;
uniform vec4 tint_primary : source_color = vec4(0.0, 0.92, 1.0, 1.0);
uniform vec4 tint_secondary : source_color = vec4(1.0, 0.18, 0.62, 1.0);

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 19.19);
	return fract(p.x * p.y);
}

void fragment() {
	vec2 uv = UV;
	vec3 out_col = vec3(0.0);
	float alpha = 0.0;

	// Crisp diagonal midnight rain sweeping left as you rocket right!
	vec2 r_uv = vec2(uv.x * 26.0 + uv.y * 8.0 + time_sec * (3.2 + speed_ratio * 4.2), uv.y * 16.0 - time_sec * 4.6);
	vec2 r_id = floor(r_uv);
	vec2 r_f = fract(r_uv);
	float rnd = hash21(r_id);
	float drop_x = smoothstep(0.042, 0.0, abs(r_f.x - (0.15 + rnd * 0.7)));
	float drop_y = smoothstep(0.0, 0.14, r_f.y) * smoothstep(0.86, 0.22, r_f.y);
	float rain = drop_x * drop_y * step(0.68, rnd);
	out_col += vec3(0.50, 0.78, 1.0) * rain * 0.20;
	alpha += rain * 0.16;

	// Horizontal anime speed streaks during high velocity / Nitro Boost!
	float streak_int = clamp((speed_ratio - 0.62) * 1.4, 0.0, 1.0) * 0.42 + nitro_amount * 0.92;
	if (streak_int > 0.02) {
		float lane = floor(uv.y * 34.0);
		float lrnd = hash21(vec2(lane, floor(time_sec * 20.0)));
		float edge_mask = smoothstep(0.28, 0.0, uv.y) + smoothstep(0.72, 1.0, uv.y);
		float x_mask = smoothstep(0.0, 0.22, fract(uv.x * 1.8 + lrnd + time_sec * 5.0)) * smoothstep(0.85, 0.25, fract(uv.x * 1.8 + lrnd + time_sec * 5.0));
		float on = step(0.74 - nitro_amount * 0.24, lrnd);
		vec3 s_col = mix(tint_primary.rgb, tint_secondary.rgb, hash21(vec2(lane, 4.1)));
		float amt = on * x_mask * clamp(edge_mask + 0.18 * nitro_amount, 0.0, 1.0) * streak_int * 0.32;
		out_col += s_col * amt;
		alpha += amt;
	}

	// Clean subtle vignette framing the midnight action.
	vec2 centered = (uv - 0.5) * vec2(1.45, 1.0);
	float dist = length(centered);
	float vig = smoothstep(0.58, 1.12, dist);
	vec3 vig_col = mix(vec3(0.005, 0.006, 0.018), tint_primary.rgb * 0.22 + tint_secondary.rgb * 0.18, nitro_amount * 0.55 + beat_pulse * 0.12);
	out_col = mix(out_col, vig_col, vig * 0.45);
	alpha = clamp(alpha + vig * (0.34 + nitro_amount * 0.12), 0.0, 0.65);

	COLOR = vec4(out_col, alpha);
}
