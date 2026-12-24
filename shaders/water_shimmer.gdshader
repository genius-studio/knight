shader_type canvas_item;
render_mode blend_add;

uniform vec4 shallow_color : source_color = vec4(0.28, 0.95, 0.90, 0.42);
uniform vec4 shimmer_color : source_color = vec4(0.92, 1.0, 0.85, 0.55);

void fragment() {
	vec2 uv = UV;
	float t = TIME * 1.4;
	float r1 = sin(uv.x * 26.0 + t * 2.2) * cos(uv.y * 8.0 - t * 1.6);
	float r2 = sin(uv.x * 42.0 - t * 1.8) * 0.5;
	float caustic = smoothstep(0.25, 0.95, 0.5 + 0.5 * (r1 + r2));
	float top_line = smoothstep(0.28, 0.0, uv.y) * (0.7 + 0.3 * sin(uv.x * 38.0 + t * 3.0));
	float side_fade = smoothstep(0.0, 0.08, uv.x) * smoothstep(1.0, 0.92, uv.x);
	float vert_fade = smoothstep(1.0, 0.15, uv.y);

	vec3 col = mix(shallow_color.rgb, shimmer_color.rgb, caustic * 0.55 + top_line * 0.65);
	float alpha = (shallow_color.a * 0.65 + caustic * 0.22 + top_line * 0.48) * side_fade * vert_fade;
	COLOR = vec4(col, alpha);
}
