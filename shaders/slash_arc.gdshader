shader_type canvas_item;
render_mode blend_add, unshaded;

uniform float progress : hint_range(0.0, 1.0) = 0.0;
uniform float mist_strength : hint_range(0.0, 1.0) = 0.28;

float hash21(vec2 p) {
	p = fract(p * vec2(127.1, 311.7));
	p += dot(p, p + 34.5);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash21(i), hash21(i + vec2(1.0, 0.0)), u.x),
		mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.52;
	for (int i = 0; i < 3; i++) {
		v += a * vnoise(p);
		p *= 2.15;
		a *= 0.48;
	}
	return v;
}

void fragment() {
	float n = fbm(FRAGCOORD.xy * 0.032 + vec2(progress * 2.8, -TIME * 1.4));
	float dissolve = mix(1.0, smoothstep(progress * 0.90 - 0.42, progress * 0.90 + 0.22, n), mist_strength);
	COLOR = vec4(COLOR.rgb * 1.08, COLOR.a * dissolve);
}
