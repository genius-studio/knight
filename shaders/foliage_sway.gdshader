shader_type canvas_item;

uniform float sway_amount : hint_range(0.0, 24.0) = 6.0;
uniform float sway_speed : hint_range(0.0, 5.0) = 1.8;
uniform float hang_down : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	float weight = mix(clamp(1.0 - UV.y, 0.0, 1.0), clamp(UV.y, 0.0, 1.0), hang_down);
	VERTEX.x += sin(TIME * sway_speed + VERTEX.x * 0.04 + VERTEX.y * 0.015) * sway_amount * weight * weight;
}
