shader_type spatial;

uniform vec2 yard_center;
uniform vec2 yard_radius;
uniform sampler2D soil_texture : source_color, filter_linear_mipmap, repeat_enable;

void fragment() {
	vec2 local = (UV - yard_center) / yard_radius;
	float angle = atan(local.y, local.x);
	float lobe = 0.065 * sin(angle * 3.0 + 0.6)
		+ 0.045 * sin(angle * 7.0 - 1.2) + 0.024 * cos(angle * 13.0);
	float edge_grain = texture(soil_texture, UV * 0.9).g - 0.3;
	float edge = length(local) - lobe + edge_grain * 0.18;
	vec3 soil = texture(soil_texture, UV * 0.41).rgb;
	float wear = 1.0 - smoothstep(0.13, 0.91, length(local));
	ALBEDO = soil * mix(vec3(0.87, 0.91, 0.81), vec3(1.14, 1.08, 0.98), wear);
	ROUGHNESS = 0.96;
	ALPHA = 1.0 - smoothstep(0.81, 0.99, edge);
}
