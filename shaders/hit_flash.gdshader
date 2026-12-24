shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.97, 0.85, 1.0);
uniform float chill_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 chill_color : source_color = vec4(0.45, 0.85, 1.0, 1.0);

void fragment() {
	vec4 base = COLOR;
	vec3 rgb = mix(base.rgb, chill_color.rgb * 1.15, chill_amount * 0.55);
	rgb = mix(rgb, flash_color.rgb * 1.35, flash_amount);
	COLOR = vec4(rgb, base.a);
}
