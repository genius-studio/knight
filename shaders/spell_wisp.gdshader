shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec4 color_edge : source_color = vec4(0.18, 0.56, 0.96, 1.0);
uniform vec4 color_core : source_color = vec4(0.76, 0.99, 1.0, 1.0);
uniform float scroll_speed : hint_range(-8.0, 8.0) = 2.8;
uniform float vertical_mode : hint_range(0.0, 1.0) = 0.0;
uniform float intensity : hint_range(0.1, 2.5) = 1.05;
uniform float dissolve : hint_range(0.0, 1.0) = 0.0;
uniform float phase : hint_range(0.0, 20.0) = 0.0;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.52;
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p *= 2.08;
		amp *= 0.48;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * scroll_speed + phase;

	float mask = 0.0;
	float n = 0.0;
	if (vertical_mode > 0.5) {
		// Ascending spectral flame plume (bottom-anchored, tapers smoothly toward top & sides)
		float cx = (uv.x - 0.5) * 2.0;
		float sway = sin(uv.y * 8.0 - t * 1.4) * 0.14 * (1.0 - uv.y);
		float width_env = mix(0.28, 0.92, pow(uv.y, 0.55));
		float side_fade = 1.0 - smoothstep(0.18, 1.0, abs(cx + sway) / max(width_env, 0.15));
		float vert_fade = smoothstep(0.0, 0.28, uv.y) * smoothstep(1.0, 0.62, uv.y);
		vec2 n_uv = vec2(uv.x * 3.8 + phase, uv.y * 4.2 + t * 0.65);
		n = fbm(n_uv + vec2(fbm(n_uv * 1.6) * 0.45, 0.0));
		mask = side_fade * vert_fade * smoothstep(0.22 + dissolve * 0.55, 0.78, n + 0.18 * (1.0 - abs(cx)));
	} else {
		// Horizontal tapered spectral comet (bright head on right x~0.76, wispy tail left x->0)
		float cy = (uv.y - 0.5) * 2.0;
		float head_taper = smoothstep(1.0, 0.72, uv.x);
		float tail_fade = smoothstep(0.0, 0.68, uv.x);
		float half_h = mix(0.20, 0.92, pow(uv.x, 0.55)) * smoothstep(1.0, 0.68, uv.x * 0.96 + 0.04);
		float y_fade = 1.0 - smoothstep(0.08, 1.0, abs(cy) / max(half_h, 0.12));
		vec2 n_uv = vec2(uv.x * 4.6 + t * 0.85, uv.y * 3.8 + phase);
		n = fbm(n_uv + vec2(0.0, fbm(n_uv * 1.5) * 0.35));
		float core_boost = exp(-pow((uv.x - 0.72) * 3.6, 2.0) - pow(cy * 1.9, 2.0));
		mask = (y_fade * tail_fade * head_taper * smoothstep(0.20 + dissolve * 0.5, 0.76, n + 0.20) + core_boost * 0.75 * (1.0 - dissolve));
	}

	float core_mix = clamp(pow(mask, 1.55) * 0.95 + max(0.0, n - 0.55) * 0.45, 0.0, 1.0);
	vec3 col = mix(color_edge.rgb, color_core.rgb, core_mix);
	float alpha = clamp(mask * COLOR.a * intensity, 0.0, 1.0);
	COLOR = vec4(col, alpha);
}
