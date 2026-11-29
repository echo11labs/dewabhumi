shader_type spatial;
render_mode unshaded, fog_disabled, depth_draw_never, depth_test_disabled, cull_disabled;

uniform sampler2D scene_depth : hint_depth_texture, repeat_disable, filter_nearest;
uniform float map_size = 512.0;
uniform vec4 haze_color : source_color = vec4(0.52, 0.60, 0.56, 1.0);

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

void fragment() {
	float depth = texture(scene_depth, SCREEN_UV).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec3 ndc = vec3(SCREEN_UV, depth) * 2.0 - 1.0;
#else
	vec3 ndc = vec3(SCREEN_UV * 2.0 - 1.0, depth);
#endif
	vec4 view = INV_PROJECTION_MATRIX * vec4(ndc, 1.0);
	vec4 point = INV_VIEW_MATRIX * vec4(view.xyz / view.w, 1.0);
	vec2 outside = max(max(-point.xz, point.xz - vec2(map_size - 1.0)), vec2(0.0));
	float distance_from_map = length(outside);
	ALBEDO = haze_color.rgb;
	ALPHA = depth < 0.000001 ? 1.0 : smoothstep(0.0, 30.0, distance_from_map);
}
