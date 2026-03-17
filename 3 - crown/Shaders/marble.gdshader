// NOTE: Shader automatically converted from Godot Engine 4.3.stable's StandardMaterial3D.

shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_back, diffuse_burley, specular_schlick_ggx;

uniform vec4 albedo : source_color;
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable;

uniform float roughness : hint_range(0.0, 1.0);
uniform sampler2D texture_roughness : hint_roughness_r, filter_linear_mipmap, repeat_enable;

uniform float specular : hint_range(0.0, 1.0, 0.01);

uniform sampler2D texture_normal : hint_roughness_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_scale : hint_range(-16.0, 16.0);
varying vec3 uv1_triplanar_pos;

uniform float uv1_blend_sharpness : hint_range(0.0, 150.0, 0.001);
varying vec3 uv1_power_normal;

uniform vec3 uv1_scale;
uniform vec3 uv1_offset;

uniform float noise_scale = 1.0; // age
uniform sampler2D cracks_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D cracks_texture : hint_roughness_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D cracks_normal : hint_normal, filter_linear_mipmap, repeat_enable;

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

	// UV1 Triplanar: Enabled (with World Triplanar)
	uv1_power_normal = pow(abs(normal), vec3(uv1_blend_sharpness));
	uv1_triplanar_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz * uv1_scale + uv1_offset;
	uv1_power_normal /= dot(uv1_power_normal, vec3(1.0));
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
	vec4 albedo_tex = triplanar_texture(texture_albedo, uv1_power_normal, uv1_triplanar_pos);
	vec4 cracks_albedo_tex = triplanar_texture(cracks_albedo, uv1_power_normal, uv1_triplanar_pos);

	//ALBEDO = color.rgb * (albedo_tex.rgb * (1.0 - age_offset - noise_scale * 10.) + albedo_tex_noisy.rgb * (age_offset + noise_scale * 10.));

	ALBEDO = albedo.rgb * albedo_tex.rgb - cracks_albedo_tex.rgb * noise_scale * 10.;

	SPECULAR = specular;

	vec4 roughness_texture_channel = vec4(1.0, 0.0, 0.0, 0.0);
	float roughness_tex = dot(triplanar_texture(texture_roughness, uv1_power_normal, uv1_triplanar_pos), roughness_texture_channel);
	vec4 normal_tex = triplanar_texture(texture_normal, uv1_power_normal, uv1_triplanar_pos);

	float cracks_roughness_tex = dot(triplanar_texture(cracks_texture, uv1_power_normal, uv1_triplanar_pos), roughness_texture_channel);
	vec4 cracks_normal_tex = triplanar_texture(cracks_normal, uv1_power_normal, uv1_triplanar_pos);

	ROUGHNESS = min(max(roughness_tex, cracks_roughness_tex * noise_scale * 10.) + roughness, 1.0);
	NORMAL_MAP = mix(normal_tex.rgb, cracks_normal_tex.rgb, noise_scale * 10.);

	NORMAL_MAP_DEPTH = normal_scale * noise_scale * 10.;
}
