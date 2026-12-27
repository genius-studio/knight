shader_type canvas_item;

uniform float flash_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 flash_color : source_color = vec4(1.0, 0.96, 0.84, 1.0);
uniform float chill_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 chill_color : source_color = vec4(0.42, 0.86, 1.0, 1.0);
uniform vec4 rim_color : source_color = vec4(0.48, 0.98, 1.0, 1.0);
uniform float rim_strength : hint_range(0.0, 2.0) = 0.34;
uniform float rim_width : hint_range(0.0, 6.0) = 2.2;
uniform float emissive_boost : hint_range(0.5, 2.0) = 1.00;
uniform float breathe_amp : hint_range(0.0, 0.08) = 0.0;
uniform float breathe_speed : hint_range(0.0, 6.0) = 2.4;
uniform float rage_tint : hint_range(0.0, 1.0) = 0.0;
uniform vec4 rage_color : source_color = vec4(1.0, 0.32, 0.48, 1.0);
uniform float recolor_amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 recolor_dark : source_color = vec4(0.06, 0.08, 0.18, 1.0);
uniform vec4 recolor_mid : source_color = vec4(0.18, 0.42, 0.78, 1.0);
uniform vec4 recolor_bright : source_color = vec4(0.84, 0.94, 1.0, 1.0);

void vertex() {
	if (breathe_amp > 0.0001) {
		float b = sin(TIME * breathe_speed) * breathe_amp;
		// Subtle organic vertical chest swell anchored near bottom
		float weight = clamp(1.0 - UV.y, 0.0, 1.0);
		VERTEX.y *= 1.0 + b * weight;
		VERTEX.x *= 1.0 - b * 0.45 * weight;
	}
}

void fragment() {
	vec4 base = COLOR;
	if (base.a < 0.01 && rim_strength <= 0.001) {
		discard;
	}

	vec2 px = TEXTURE_PIXEL_SIZE * rim_width;
	float edge = 0.0;
	if (rim_strength > 0.001 && base.a > 0.15) {
		float a_l = texture(TEXTURE, UV + vec2(-px.x, 0.0)).a;
		float a_r = texture(TEXTURE, UV + vec2(px.x, 0.0)).a;
		float a_u = texture(TEXTURE, UV + vec2(0.0, -px.y)).a;
		float a_d = texture(TEXTURE, UV + vec2(0.0, px.y)).a;
		edge = clamp(1.0 - min(min(a_l, a_r), min(a_u, a_d)), 0.0, 1.0);
	}

	vec3 rgb = base.rgb * emissive_boost;
	if (recolor_amount > 0.001) {
		float luma = dot(base.rgb, vec3(0.299, 0.587, 0.114));
		vec3 ramp = (luma < 0.48)
			? mix(recolor_dark.rgb, recolor_mid.rgb, smoothstep(0.04, 0.48, luma))
			: mix(recolor_mid.rgb, recolor_bright.rgb, smoothstep(0.48, 0.92, luma));
		rgb = mix(rgb, ramp * emissive_boost, recolor_amount);
	}
	rgb += rim_color.rgb * edge * rim_strength * base.a;
	rgb = mix(rgb, rgb * rage_color.rgb * 1.45, rage_tint * 0.65);
	rgb = mix(rgb, chill_color.rgb * 1.2, chill_amount * 0.55);
	float flash_rim = clamp(edge * 1.35 + 0.20, 0.0, 1.0);
	rgb = mix(rgb, mix(rgb * 1.24, flash_color.rgb * 1.12, 0.55), flash_amount * flash_rim);

	COLOR = vec4(rgb, base.a);
}
