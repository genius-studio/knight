shader_type canvas_item;

uniform vec4 zenith_color : source_color = vec4(0.016, 0.047, 0.095, 1.0);
uniform vec4 mid_color : source_color = vec4(0.035, 0.145, 0.215, 1.0);
uniform vec4 horizon_color : source_color = vec4(0.085, 0.305, 0.345, 1.0);
uniform vec4 aurora_color : source_color = vec4(0.28, 0.92, 0.80, 0.26);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(
		mix(hash(i + vec2(0.0, 0.0)), hash(i + vec2(1.0, 0.0)), u.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x),
		u.y
	);
}

void fragment() {
	vec2 uv = UV;
	float t = TIME * 0.06;
	vec3 sky = mix(zenith_color.rgb, mid_color.rgb, smoothstep(0.0, 0.58, uv.y));
	sky = mix(sky, horizon_color.rgb, smoothstep(0.42, 1.0, uv.y));

	// Soft diagonal moonlit mist & aurora ribbons
	float wave = sin(uv.x * 5.2 + t * 2.2) * 0.04 + sin(uv.x * 2.3 - t * 1.4) * 0.05;
	float n1 = noise(vec2(uv.x * 3.8 + t, uv.y * 2.4 - t * 0.4));
	float n2 = noise(vec2(uv.x * 7.0 - t * 0.8, uv.y * 3.5 + t * 0.3));
	float mist = smoothstep(0.2, 0.85, n1 * 0.65 + n2 * 0.35);
	float band = exp(-pow((uv.y - (0.34 + wave)) * 4.5, 2.0));
	sky += aurora_color.rgb * band * mist * (0.6 + 0.4 * sin(t * 2.0 + uv.x * 3.0));

	// Horizon bioluminescent glow pool
	float pool = exp(-pow((uv.y - 0.82) * 3.8, 2.0)) * (0.55 + 0.45 * mist);
	sky += vec3(0.10, 0.42, 0.44) * pool * 0.55;

	// Subtle distant twinkling stars in upper canopy
	vec2 star_grid = floor(uv * vec2(110.0, 60.0));
	float star_seed = hash(star_grid);
	if (star_seed > 0.992 && uv.y < 0.55) {
		vec2 cell_uv = fract(uv * vec2(110.0, 60.0)) - 0.5;
		float d = length(cell_uv);
		float twinkle = 0.5 + 0.5 * sin(TIME * (1.8 + star_seed * 4.0) + star_seed * 40.0);
		float spark = smoothstep(0.26, 0.0, d) * twinkle * (1.0 - uv.y * 1.6);
		sky += vec3(0.75, 0.98, 1.0) * spark * 0.9;
	}

	COLOR = vec4(sky, 1.0);
}
