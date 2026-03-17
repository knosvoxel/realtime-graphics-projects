shader_type spatial;
render_mode world_vertex_coords;

const float H = 0.001;

uniform float metallic = 1.0;
uniform float roughness : hint_range(0.0, 1.0) = 0.25;
uniform float roughness_tex_amount : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D texture_roughness : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform vec3 albedo : source_color = vec3(1.0);

uniform sampler2D texture_normal : hint_roughness_normal, filter_linear_mipmap, repeat_enable;

uniform sampler2D dirt_texture : source_color, filter_linear_mipmap, repeat_enable;

varying vec3 uv1_triplanar_pos;

uniform float uv1_blend_sharpness : hint_range(0.0, 150.0, 0.001);
varying vec3 uv1_power_normal;

uniform vec3 uv1_scale;
uniform vec3 uv1_offset;

uniform sampler3D displacement_noise;
uniform float noise_scale = 1.0; // age

float displacement(vec3 pos) {
    return texture(displacement_noise, pos).x * noise_scale;
}

void vertex() {
	vec3 normal = MODEL_NORMAL_MATRIX * NORMAL;

	TANGENT = vec3(0.0, 0.0, -1.0) * abs(normal.x);
	TANGENT += vec3(1.0, 0.0, 0.0) * abs(normal.y);
	TANGENT += vec3(1.0, 0.0, 0.0) * abs(normal.z);
	TANGENT = normalize(TANGENT);

	BINORMAL = vec3(0.0, 1.0, 0.0) * abs(normal.x);
	BINORMAL += vec3(0.0, 0.0, -1.0) * abs(normal.y);
	BINORMAL += vec3(0.0, 1.0, 0.0) * abs(normal.z);
	BINORMAL = normalize(BINORMAL);

	uv1_power_normal = pow(abs(normal), vec3(uv1_blend_sharpness));
	uv1_triplanar_pos = (MODEL_MATRIX * vec4(VERTEX.xy, -VERTEX.z, 1.0)).xyz * uv1_scale + uv1_offset;
	uv1_power_normal /= dot(uv1_power_normal, vec3(1.0));
	uv1_triplanar_pos *= vec3(1.0, -1.0, 1.0);

    VERTEX.y -= displacement(VERTEX * MODEL_NORMAL_MATRIX);
}

vec4 triplanar_texture(sampler2D p_sampler, vec3 p_weights, vec3 p_triplanar_pos) {
	vec4 samp = vec4(0.0);
	samp += texture(p_sampler, p_triplanar_pos.xy) * p_weights.z;
	samp += texture(p_sampler, p_triplanar_pos.xz) * p_weights.y;
	samp += texture(p_sampler, p_triplanar_pos.zy * vec2(-1.0, 1.0)) * p_weights.x;
	return samp;
}

void fragment() {
	vec4 roughness_texture_channel = vec4(1.0, 0.0, 0.0, 0.0);
	float roughness_tex = dot(triplanar_texture(texture_roughness, uv1_power_normal, uv1_triplanar_pos), roughness_texture_channel);
	vec4 normal_tex = triplanar_texture(texture_normal, uv1_power_normal, uv1_triplanar_pos);

	ROUGHNESS = roughness + roughness_tex * roughness_tex_amount * noise_scale * 10.;
	NORMAL_MAP = normal_tex.rgb;
	NORMAL_MAP_DEPTH = noise_scale * 10.;

	METALLIC = metallic;

	vec4 dirt_tex = triplanar_texture(dirt_texture, uv1_power_normal, uv1_triplanar_pos);

	ALBEDO = albedo - albedo * dirt_tex.rgb * noise_scale * 10.;
	ALBEDO.r = min(ALBEDO.r, 255.0);
	ALBEDO.g = min(ALBEDO.g, 255.0);
	ALBEDO.b = min(ALBEDO.b, 255.0);
}
