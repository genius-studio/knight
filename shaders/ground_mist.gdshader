shader_type canvas_item;
render_mode blend_add;

uniform vec4 mist_color : source_color = vec4(0.28, 0.88, 0.84, 0.24);
uniform vec4 mist_accent : source_color = vec4(0.55, 0.94, 0.82, 0.18);
uniform float scroll_speed : hint_range(0.0, 0.5) = 0.032;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * noise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * scroll_speed;
	float n1 = fbm(vec2(uv.x * 6.5 - t * 1.8, uv.y * 2.2 + sin(t * 2.0) * 0.15));
	float n2 = fbm(vec2(uv.x * 4.2 + t * 1.1, uv.y * 2.8 - t * 0.35));
	float wispy = smoothstep(0.28, 0.84, n1 * 0.62 + n2 * 0.38);

	// Hug the floor warmly, fade softly upward
	float vert = smoothstep(0.0, 0.55, uv.y) * smoothstep(1.0, 0.72, uv.y);
	float side_fade = smoothstep(0.0, 0.06, uv.x) * smoothstep(1.0, 0.94, uv.x);
	vec3 col = mix(mist_color.rgb, mist_accent.rgb, n2);
	float alpha = wispy * vert * side_fade * mist_color.a;
	COLOR = vec4(col, alpha);
}
