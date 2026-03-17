#include "sdf_functions.gdshaderinc"

uniform float small_sphere_radius = 0.5;
uniform float sphere_radius = 2.0;

uniform float sphere_offset = 4.0;
uniform float rotation_speed = 1.0;

uniform vec3 pos_1 = vec3(0.0, 7.0, -30.0);
uniform vec3 pos_2 = vec3(-8.0, 7.0, 80.0);

uniform float smoothing_value = 0.5;

uniform float start_distance = 20.0;

uniform float offset_scale = 1.0;
uniform float speed_scale = 1.0;
uniform float size_scale = 1.0;

// set by script
uniform vec2 constellation_rotation = vec2(1.0);
uniform float constellation_time = 0.0;

float sphere_constellation(vec3 p, vec3 constellation_position, float offset, float center_size){
	float center_sphere = sphere(p, constellation_position, center_size);

	vec2 rotated = vec2(cos(constellation_time), sin(constellation_time)) * offset;

	vec3 small_offset_1 = vec3(rotated.x, sin(constellation_time), rotated.y);
	vec3 small_offset_2 = vec3(-rotated.x, -sin(constellation_time), -rotated.y);

	float smaller_sphere_1 = sphere(p, constellation_position + small_offset_1, small_sphere_radius);
	float smaller_sphere_2 = sphere(p, constellation_position + small_offset_2, small_sphere_radius);

	float constellation = opSmoothUnion(smaller_sphere_1, smaller_sphere_2, 1.0);
	constellation = opSmoothUnion(constellation, center_sphere, smoothing_value);

	return constellation;
}

float constellation_sdf(vec3 p, float dist_to_sdf) {
	float offset = sphere_offset;
	float center_size = sphere_radius;

	if (dist_to_sdf <= start_distance){
		float dist_normalized = dist_to_sdf / start_distance;

		offset += (1.0 - dist_normalized) * offset_scale;
		center_size += (1.0 - dist_normalized) * size_scale;
	}

	float constellation_1 = sphere_constellation(p, pos_1, offset, center_size);
	float constellation_2 = sphere_constellation(p, pos_2, offset, center_size);

	float final = opUnion(constellation_1, constellation_2);

	return final;
}