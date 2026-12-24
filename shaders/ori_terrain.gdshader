shader_type canvas_item;

uniform vec2 tile_scale = vec2(0.0022, 0.0022);
uniform vec4 tint_color : source_color = vec4(0.88, 0.96, 1.0, 1.0);
uniform float crevice_darken : hint_range(0.0, 1.0) = 0.34;
uniform float top_glow_strength : hint_range(0.0, 1.0) = 0.24;
uniform vec4 moss_rim_color : source_color = vec4(0.35, 0.96, 0.85, 1.0);
uniform float platform_height = 340.0;
uniform float top_y = 860.0;

varying vec2 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 tiled_uv = world_pos * tile_scale;
	vec4 tex = texture(TEXTURE, tiled_uv);

	// Subtle large-scale organic hue/luminance break so tiling never looks repetitive
	float macro = 0.90 + 0.14 * sin(world_pos.x * 0.0045 + world_pos.y * 0.003) * cos(world_pos.x * 0.0028 - world_pos.y * 0.005);
	float depth_t = clamp((world_pos.y - top_y) / max(platform_height, 1.0), 0.0, 1.0);

	// Gentle ambient occlusion deeper underground + moonlight kiss near top lip
	float ao = mix(1.06, 1.0 - crevice_darken, smoothstep(0.0, 0.72, depth_t));
	vec3 col = tex.rgb * tint_color.rgb * macro * ao;

	float top_lip = 1.0 - smoothstep(0.0, 26.0, max(0.0, world_pos.y - top_y));
	col += moss_rim_color.rgb * top_lip * top_glow_strength * (0.65 + 0.35 * tex.g);

	COLOR = vec4(col, tex.a * COLOR.a);
}
