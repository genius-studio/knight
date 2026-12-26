shader_type canvas_item;
render_mode blend_mix;

uniform vec4 portal_color : source_color = vec4(0.36, 0.96, 0.86, 1.0);
uniform vec4 core_color : source_color = vec4(0.86, 0.99, 0.98, 1.0);
uniform float unlocked_mix : hint_range(0.0, 1.0) = 1.0;
uniform float speed = 1.4;

float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash21(i);
	float b = hash21(i + vec2(1.0, 0.0));
	float c = hash21(i + vec2(0.0, 1.0));
	float d = hash21(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void fragment() {
	vec2 p = (UV - 0.5) * 2.0;
	// Arch-shaped elliptical distance (taller interior inside stone portal)
	vec2 ep = vec2(p.x * 1.18, p.y * 0.92 + 0.04);
	float r = length(ep);
	float mask = smoothstep(1.0, 0.36, r);

	float angle = atan(ep.y, ep.x);
	float t = TIME * speed * mix(0.55, 1.0, unlocked_mix);
	float twist = r * 4.4 - t;

	// 2-octave swirling mist wisps
	vec2 w1_uv = vec2(cos(angle + twist) * r, sin(angle + twist) * r) * 2.4 + vec2(t * 0.18, -t * 0.24);
	vec2 w2_uv = vec2(cos(angle - twist * 0.65) * r, sin(angle - twist * 0.65) * r) * 4.2 + vec2(-t * 0.28, t * 0.16);
	float wisp = vnoise(w1_uv) * 0.62 + vnoise(w2_uv) * 0.38;
	float swirl_band = 0.5 + 0.5 * sin(angle * 3.0 + twist * 1.8 + wisp * 3.2);

	vec3 base_col = mix(vec3(0.46, 0.14, 0.42), portal_color.rgb, unlocked_mix);
	vec3 inner_col = mix(vec3(0.76, 0.36, 0.68), core_color.rgb, unlocked_mix);

	float core_glow = smoothstep(0.68, 0.0, r);
	float rim_shimmer = smoothstep(0.92, 0.68, r) * smoothstep(0.42, 0.72, r) * (0.45 + 0.55 * swirl_band);

	vec3 col = mix(base_col * (0.42 + 0.78 * wisp), inner_col, core_glow * 0.52 + swirl_band * 0.22);
	col += base_col * rim_shimmer * 0.42;

	float alpha = mask * (0.58 + 0.34 * wisp + 0.18 * core_glow) * mix(0.65, 0.94, unlocked_mix);
	alpha *= smoothstep(1.0, 0.84, r);
	COLOR = vec4(col, clamp(alpha, 0.0, 0.96));
}
