shader_type canvas_item;

uniform sampler2D screen_tex : hint_screen_texture, filter_linear_mipmap;
uniform vec2 center = vec2(0.5, 0.5);
uniform float radius = 0.0;
uniform float thickness = 0.08;
uniform float strength = 0.0;

void fragment() {
	if (strength <= 0.001) {
		COLOR = vec4(0.0);
	} else {
		vec2 aspect = vec2(1.777, 1.0);
		vec2 delta = (SCREEN_UV - center) * aspect;
		float dist = length(delta);
		float ring = smoothstep(radius - thickness, radius, dist) * (1.0 - smoothstep(radius, radius + thickness, dist));
		vec2 dir = dist > 0.0001 ? normalize(delta) : vec2(0.0);
		vec2 disp = dir * ring * strength * 0.032 / aspect;
		vec3 col = texture(screen_tex, clamp(SCREEN_UV - disp, vec2(0.0), vec2(1.0))).rgb;
		col += vec3(0.45, 0.96, 1.0) * ring * strength * 0.25;
		COLOR = vec4(col, ring * 0.95);
	}
}
