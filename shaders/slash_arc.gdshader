shader_type canvas_item;
render_mode blend_add;

uniform vec4 core_color : source_color = vec4(0.95, 1.0, 1.0, 1.0);
uniform vec4 edge_color : source_color = vec4(0.25, 0.92, 0.95, 1.0);
uniform float progress : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	float alpha = (1.0 - progress) * (1.0 - progress * 0.35);
	vec3 col = mix(edge_color.rgb, core_color.rgb, clamp(UV.x * 1.1, 0.0, 1.0));
	COLOR = vec4(col * 1.4, COLOR.a * alpha);
}
