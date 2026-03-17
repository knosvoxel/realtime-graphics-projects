shader_type spatial;
render_mode depth_draw_always, cull_disabled, blend_mix;

#include "util.gdshaderinc"

uniform sampler2D water_noise : repeat_enable, filter_linear;

uniform vec3 deep_water_color : source_color;

uniform float wave_speed = 0.01;
uniform float wave_height = 0.01;

uniform float roughness = 0.0;

uniform sampler2D depth_texture : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

uniform float depth_scale = 0.2;
uniform float beers_law = 12.0;
uniform float water_transparency : hint_range(0.0, 1.0, 0.01) = 0.0;

uniform float basic_fresnel = 0.5;

uniform sampler2D ripple_texture : repeat_enable, filter_linear;

varying vec3 _deep_water_color;

void vertex() {
	_deep_water_color = linear_to_sRGB(deep_water_color);

	vec3 water_tex = texture(water_noise, UV * 10. + TIME * .001).rgb;
	float water_height = water_tex.r + water_tex.g + water_tex.b;
	water_height *= water_height;
	water_height *= wave_height;
	VERTEX.y = water_height;
}

// vaguely based on https://www.youtube.com/watch?v=rX4I1SymD-k
void fragment() {
	vec4 screen_tex = texture(screen_texture, SCREEN_UV);
	vec4 depth_tex = texture(depth_texture, SCREEN_UV);

	float depth = depth_tex.r;
	depth = depth * 2.0 - 1.0;
	depth = PROJECTION_MATRIX[3][2] / (depth + PROJECTION_MATRIX[2][2]);
	depth = VERTEX.z + depth;
	depth = exp(-depth * beers_law) * depth_scale;

	vec3 water_color = texture(water_noise, UV * 10. + TIME * .001).rgb;

	vec3 depth_color = mix(_deep_water_color, water_color, depth).rgb;
	vec3 final_color = mix(depth_color, screen_tex.rgb, water_transparency);

	final_color = mix(final_color, water_color, 0.2);

	final_color = mix(final_color, texture(ripple_texture, UV * 10. + TIME * .001).rgb, depth);

	ALBEDO = mix(final_color, screen_tex.rgb, depth * (1.0 - basic_fresnel));
	ROUGHNESS = roughness;
}
