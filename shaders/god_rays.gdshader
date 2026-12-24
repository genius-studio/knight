shader_type canvas_item;
render_mode blend_add;

uniform vec4 ray_color : source_color = vec4(0.65, 1.0, 0.92, 0.14);
uniform float sway_speed : hint_range(0.0, 2.0) = 0.35;
uniform float phase_offset : hint_range(0.0, 10.0) = 0.0;

void fragment() {
	vec2 uv = UV;
	float sway = sin(TIME * sway_speed + phase_offset) * 0.04;
	float x = abs(uv.x - 0.5 + sway * uv.y);
	float width = mix(0.22, 0.48, uv.y);
	float beam = smoothstep(width, 0.0, x);
	float vert = smoothstep(0.0, 0.14, uv.y) * smoothstep(1.0, 0.12, uv.y);
	float shimmer = 0.72 + 0.28 * sin(TIME * 0.9 + phase_offset + uv.y * 3.5);
	float alpha = beam * beam * vert * shimmer * ray_color.a;
	COLOR = vec4(ray_color.rgb * (1.0 + 0.25 * beam), alpha);
}
