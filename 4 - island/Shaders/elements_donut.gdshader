// combined material of all 4 elements
// materials can be lerped between based on
// a gradient texture
shader_type spatial;
render_mode depth_draw_always, cull_disabled, blend_mix;

#include "util.gdshaderinc"

uniform sampler2D element_distribution_texture : source_color, repeat_enable, filter_linear;

uniform sampler2D depth_texture : hint_depth_texture, filter_linear_mipmap;
uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap;

varying vec3 uv1_triplanar_pos;

uniform float uv1_blend_sharpness : hint_range(0.0, 150.0, 0.001);
varying vec3 uv1_power_normal;

uniform vec3 uv1_scale;
uniform vec3 uv1_offset;

/// WATER ///
uniform sampler2D water_noise : repeat_enable, filter_linear;
uniform sampler2D water_normal_noise : hint_normal, repeat_enable, filter_linear_mipmap;

uniform vec3 deep_water_color : source_color;

uniform float wave_speed = 0.01;
uniform float wave_height = 0.01;

uniform float water_roughness = 0.0;

uniform float depth_scale = 0.2;
uniform float beers_law = 12.0;
uniform float water_transparency : hint_range(0.0, 1.0, 0.01) = 0.0;

uniform float basic_fresnel = 0.5;

uniform sampler2D ripple_texture : repeat_enable, filter_linear;

uniform sampler2D texture_refraction : filter_linear_mipmap, repeat_enable;
uniform float refraction : hint_range(-1.0, 1.0, 0.001);
uniform vec4 refraction_texture_channel;

varying vec3 _deep_water_color;
/////////////

//  MAGMA  //
uniform sampler2D magma_noise : source_color, filter_linear_mipmap, repeat_enable;

uniform float magma_roughness : hint_range(0.0, 1.0);
uniform sampler2D magma_roughness_texture : hint_roughness_r, filter_linear_mipmap, repeat_enable;

uniform float magma_specular : hint_range(0.0, 1.0, 0.01);
uniform float magma_metallic : hint_range(0.0, 1.0, 0.01);

uniform sampler2D magma_emission_texture : source_color, hint_default_black, filter_linear_mipmap, repeat_enable;
uniform vec4 magma_emission : source_color;
uniform float magma_emission_energy : hint_range(0.0, 100.0, 0.01);

uniform sampler2D magma_normal_noise : hint_roughness_normal, filter_linear_mipmap, repeat_enable;
uniform float magma_normal_scale : hint_range(-16.0, 16.0);

uniform float magma_displacement_scale = 1.0;
uniform float magma_time_scale = 0.05;
/////////////

//   ROCK  //
uniform sampler2D rock_noise : source_color, filter_linear_mipmap, repeat_enable;

uniform float rock_roughness : hint_range(0.0, 1.0);

uniform sampler2D rock_normal_noise : hint_roughness_normal, filter_linear_mipmap, repeat_enable;
uniform float rock_normal_scale : hint_range(-16.0, 16.0);

uniform float rock_displacement_scale = 1.0;
/////////////

//   AIR   //
uniform sampler2D air_noise_1 : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D air_noise_2 : source_color, filter_linear_mipmap, repeat_enable;

uniform float air_time_scale = 0.1;
uniform float air_displacement_scale = 0.1;
/////////////

void vertex() {
	_deep_water_color = linear_to_sRGB(deep_water_color);

	vec3 element_distribution = texture(element_distribution_texture, UV).rgb;

	vec3 normal = NORMAL;

	TANGENT = vec3(0.0, 0.0, -1.0) * abs(normal.x);
	TANGENT += vec3(1.0, 0.0, 0.0) * abs(normal.y);
	TANGENT += vec3(1.0, 0.0, 0.0) * abs(normal.z);
	TANGENT = normalize(TANGENT);

	BINORMAL = vec3(0.0, 1.0, 0.0) * abs(normal.x);
	BINORMAL += vec3(0.0, 0.0, -1.0) * abs(normal.y);
	BINORMAL += vec3(0.0, 1.0, 0.0) * abs(normal.z);
	BINORMAL = normalize(BINORMAL);

	// UV1 Triplanar: Enabled
	uv1_power_normal = pow(abs(NORMAL), vec3(uv1_blend_sharpness));

	// TODO: Triplanar pos

	uv1_power_normal /= dot(uv1_power_normal, vec3(1.0));

	if (element_distribution.r == 1.0){ // WATER
		vec3 water_tex = texture(water_noise, UV + TIME * .001).rgb;
		float water_height = water_tex.r + water_tex.g + water_tex.b;
		water_height *= water_height;
		water_height *= wave_height;
		VERTEX += VERTEX * water_height;
	}
	else if (element_distribution.g == 1.0){ // MAGMA
		uv1_triplanar_pos = VERTEX * uv1_scale + uv1_offset + TIME * magma_time_scale;

		VERTEX += VERTEX * texture(magma_roughness_texture, UV).r * magma_displacement_scale;
	}
	else if (element_distribution.b == 1.0){ // ROCK
		uv1_triplanar_pos = VERTEX * uv1_scale * 0.355 + uv1_offset;

		VERTEX = VERTEX * texture(rock_noise, UV).r * rock_displacement_scale;
	}
	else {
		VERTEX += VERTEX * texture(air_noise_2, texture(air_noise_1, UV + TIME * air_time_scale).xy * UV).r * air_displacement_scale;
	}

	uv1_triplanar_pos *= vec3(1.0, -1.0, 1.0);

}

vec4 triplanar_texture(sampler2D p_sampler, vec3 p_weights, vec3 p_triplanar_pos) {
	vec4 samp = vec4(0.0);
	samp += texture(p_sampler, p_triplanar_pos.xy) * p_weights.z;
	samp += texture(p_sampler, p_triplanar_pos.xz) * p_weights.y;
	samp += texture(p_sampler, p_triplanar_pos.zy * vec2(-1.0, 1.0)) * p_weights.x;
	return samp;
}

void fragment() {
	vec3 element_distribution = texture(element_distribution_texture, UV).rgb;

	vec4 screen_tex = texture(screen_texture, SCREEN_UV);
	vec4 depth_tex = texture(depth_texture, SCREEN_UV);


	if (element_distribution.r == 1.0){ // WATER
		float depth = depth_tex.r;
		depth = depth * 2.0 - 1.0;
		depth = PROJECTION_MATRIX[3][2] / (depth + PROJECTION_MATRIX[2][2]);
		depth = VERTEX.z + depth;
		depth = exp(-depth * beers_law) * depth_scale;

		vec3 water_color = texture(water_noise, UV + TIME * .01).rgb;

		vec3 depth_color = mix(_deep_water_color, water_color, depth).rgb;

		vec3 final_color = mix(depth_color, screen_tex.rgb, water_transparency);

		final_color = mix(final_color, water_color, 0.2);

		final_color = mix(final_color, texture(ripple_texture, UV + TIME * .01).rgb, depth);

		ROUGHNESS = water_roughness;
		NORMAL_MAP = texture(water_normal_noise, UV).rgb;

		ALBEDO = mix(final_color, screen_tex.rgb, depth * (1.0 - basic_fresnel));

		vec3 ref_normal = NORMAL;
		vec2 ref_ofs = SCREEN_UV - ref_normal.xy * dot(texture(texture_refraction, UV), refraction_texture_channel) * refraction;

		float ref_amount = 1.0 - water_transparency;
		EMISSION += textureLod(screen_texture, ref_ofs, ROUGHNESS * 8.0).rgb * ref_amount * EXPOSURE;
	}
	else if (element_distribution.g == 1.0){ // MAGMA
		vec4 magma_tex = triplanar_texture(magma_noise, uv1_power_normal, uv1_triplanar_pos);
		ALBEDO = magma_tex.rgb;

		METALLIC = magma_metallic;
		SPECULAR = magma_specular;

		vec4 roughness_texture_channel = vec4(1.0, 0.0, 0.0, 0.0);
		float roughness_tex = dot(triplanar_texture(magma_roughness_texture, uv1_power_normal, uv1_triplanar_pos), roughness_texture_channel);
		ROUGHNESS = roughness_tex * magma_roughness;

		NORMAL_MAP = triplanar_texture(magma_normal_noise, uv1_power_normal, uv1_triplanar_pos).rgb;
		NORMAL_MAP_DEPTH = magma_normal_scale;

		vec3 emission_tex = triplanar_texture(magma_emission_texture, uv1_power_normal, uv1_triplanar_pos).rgb;
		EMISSION = (magma_emission.rgb * emission_tex) * magma_emission_energy;
	}
	else if (element_distribution.b == 1.0){ // ROCK
		vec4 rock_tex = triplanar_texture(rock_noise, uv1_power_normal, uv1_triplanar_pos);
		ALBEDO = rock_tex.rgb;

		NORMAL_MAP = triplanar_texture(rock_normal_noise, uv1_power_normal, uv1_triplanar_pos).rgb;
		NORMAL_MAP_DEPTH = rock_normal_scale;

		ROUGHNESS = rock_roughness;
	}
	else { // AIR
		vec4 air_tex = texture(air_noise_2, texture(air_noise_1, UV + TIME * air_time_scale).xy * UV);
		ALBEDO = air_tex.rgb;

		ALPHA *= air_tex.a;
	}
}