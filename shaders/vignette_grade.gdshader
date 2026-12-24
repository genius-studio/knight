shader_type canvas_item;

uniform float vignette_strength : hint_range(0.0, 1.0) = 0.36;
uniform float vignette_softness : hint_range(0.1, 1.0) = 0.62;
uniform vec4 edge_color : source_color = vec4(0.015, 0.055, 0.095, 1.0);

void fragment() {
	vec2 uv = UV - vec2(0.5);
	uv.x *= 1.18;
	float d = length(uv);
	float vig = smoothstep(0.38, 0.38 + vignette_softness, d) * vignette_strength;
	COLOR = vec4(edge_color.rgb, vig);
}
