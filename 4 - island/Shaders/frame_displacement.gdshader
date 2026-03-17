shader_type spatial;
render_mode cull_disabled;

#include "util.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.0);

uniform float metallic : hint_range(0.0, 1.0, 0.01) = 1.0;
uniform float roughness : hint_range(0.0, 1.0, 0.01) = 0.0;

uniform sampler2D displacement_noise: repeat_enable;
uniform float displacement_scale = 1.0;
uniform float noise_scale = 1.0;
uniform float time_scale = 1.0;

uniform float vertex_scale = 8.0;

varying vec3 uv1_triplanar_pos;

uniform float uv1_blend_sharpness : hint_range(0.0, 150.0, 0.001);
varying vec3 uv1_power_normal;

uniform vec3 uv1_scale;
uniform vec3 uv1_offset;

varying vec3 _albedo;

vec4 triplanar_texture(sampler2D p_sampler, vec3 p_weights, vec3 p_triplanar_pos) {
	vec4 samp = vec4(0.0);
	samp += texture(p_sampler, p_triplanar_pos.xy) * p_weights.z;
	samp += texture(p_sampler, p_triplanar_pos.xz) * p_weights.y;
	samp += texture(p_sampler, p_triplanar_pos.zy * vec2(-1.0, 1.0)) * p_weights.x;
	return samp;
}

void vertex() {
	_albedo = linear_to_sRGB(albedo);
	
	vec3 normal = NORMAL;

	TANGENT = vec3(0.0, 0.0, -1.0) * abs(normal.x);
	TANGENT += vec3(1.0, 0.0, 0.0) * abs(normal.y);
	TANGENT += vec3(1.0, 0.0, 0.0) * abs(normal.z);
	TANGENT = normalize(TANGENT);

	BINORMAL = vec3(0.0, 1.0, 0.0) * abs(normal.x);
	BINORMAL += vec3(0.0, 0.0, -1.0) * abs(normal.y);
	BINORMAL += vec3(0.0, 1.0, 0.0) * abs(normal.z);
	BINORMAL = normalize(BINORMAL);

	uv1_power_normal = pow(abs(NORMAL), vec3(uv1_blend_sharpness));
	uv1_triplanar_pos = VERTEX * uv1_scale + uv1_offset;
	uv1_power_normal /= dot(uv1_power_normal, vec3(1.0));
	uv1_triplanar_pos *= vec3(1.0, -1.0, 1.0);
	
	VERTEX.x = VERTEX.x + sin(TIME * time_scale + VERTEX.y * vertex_scale) * displacement_scale;
	VERTEX.y = VERTEX.y + cos(TIME * time_scale + VERTEX.x * vertex_scale) * displacement_scale;
	VERTEX.z = VERTEX.z + sin(TIME * time_scale + VERTEX.x * vertex_scale) * displacement_scale;

	VERTEX += VERTEX * texture(displacement_noise, VERTEX.xy).xyz * noise_scale;
}

void fragment() {
	ALBEDO = _albedo;
	METALLIC = metallic;
	ROUGHNESS = roughness * triplanar_texture(displacement_noise, uv1_power_normal, uv1_triplanar_pos).r;
}
