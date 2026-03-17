shader_type spatial;
render_mode world_vertex_coords;

uniform vec4 color : source_color;
uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D texture_albedo_noisy : source_color, filter_linear_mipmap, repeat_enable;

uniform float transparency : hint_range(0.0, 1.0);

uniform float roughness : hint_range(0.0, 1.0);
uniform sampler2D texture_roughness : hint_roughness_r, filter_linear_mipmap, repeat_enable;
uniform sampler2D texture_roughness_noisy : hint_roughness_r, filter_linear_mipmap, repeat_enable;

uniform float specular : hint_range(0.0, 1.0, 0.01);

uniform sampler2D texture_normal : hint_roughness_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_scale : hint_range(-16.0, 16.0);
varying vec3 uv1_triplanar_pos;

uniform float normal_depth = 1.0;

uniform float uv1_blend_sharpness : hint_range(0.0, 150.0, 0.001);
varying vec3 uv1_power_normal;

uniform vec3 uv1_scale;
uniform vec3 uv1_offset;

uniform float caustic_scalar = 1.0;

uniform sampler3D displacement_noise;
uniform float noise_scale = 1.0;

uniform sampler2D age_offset_noise;

uniform float rotation;

vec3 rotatePos(vec3 pos, float angle) {
	float cos_theta = cos(angle);
	float sin_theta = sin(angle);
    
    mat3 rotation_matrix = mat3(
        vec3(cos_theta, 0.0, sin_theta),
        vec3(0.0,      1.0, 0.0),
        vec3(-sin_theta, 0.0, cos_theta)
    );
	
    return rotation_matrix * pos;
}

float displacement(vec3 pos) {
	pos = rotatePos(pos, rotation);
    return texture(displacement_noise, pos).x * noise_scale;
}

void vertex() {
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
	uv1_triplanar_pos = (VERTEX * uv1_scale + uv1_offset + CAMERA_POSITION_WORLD * 0.3 + NODE_POSITION_WORLD);
	uv1_power_normal /= dot(uv1_power_normal, vec3(1.0));
	uv1_triplanar_pos *= vec3(1.0, -1.0, 1.0);

	VERTEX.y -= displacement(NODE_POSITION_WORLD);
}

vec4 triplanar_texture(sampler2D p_sampler, vec3 p_weights, vec3 p_triplanar_pos) {
	vec4 samp = vec4(0.0);
	samp += texture(p_sampler, p_triplanar_pos.xy) * p_weights.z;
	samp += texture(p_sampler, p_triplanar_pos.xz) * p_weights.y;
	samp += texture(p_sampler, p_triplanar_pos.zy * vec2(-1.0, 1.0)) * p_weights.x;
	return samp;
}

vec3 albedo_texture_color(sampler2D tex, vec3 cam_pos, vec3 node_pos){
	vec3 caustic_offset = cam_pos * 0.3 + node_pos;
	caustic_offset *= caustic_scalar;

	vec4 albedo_r = triplanar_texture(tex, uv1_power_normal, uv1_triplanar_pos +
					vec3(caustic_offset.x, 0, -caustic_offset.z)) * vec4(1.0, 0.0, 0.0, 1.0);
	vec4 albedo_g = triplanar_texture(tex, uv1_power_normal, uv1_triplanar_pos)
					* vec4(0.0, 1.0, 0.0, 1.0);
	vec4 albedo_b = triplanar_texture(tex, uv1_power_normal, uv1_triplanar_pos +
					vec3(-caustic_offset.x, 0, caustic_offset.z)) * vec4(0.0, 0.0, 1.0, 1.0);

	vec4 albedo_tex = albedo_r + albedo_g + albedo_b;

	return mix(
			pow((albedo_tex.rgb + vec3(0.055)) * (1.0 / (1.0 + 0.055)), vec3(2.4)),
			albedo_tex.rgb * (1.0 / 12.92),
			lessThan(albedo_tex.rgb, vec3(0.04045)));
}

void fragment() {

	vec3 albedo_tex = albedo_texture_color(texture_albedo, CAMERA_POSITION_WORLD, NODE_POSITION_WORLD);

	ALBEDO = color.rgb * albedo_tex;

	SPECULAR = specular;

	vec4 roughness_texture_channel = vec4(1.0, 0.0, 0.0, 0.0);
	float roughness_tex = dot(triplanar_texture(texture_roughness, uv1_power_normal, uv1_triplanar_pos), roughness_texture_channel);
	ROUGHNESS = roughness;

	NORMAL_MAP = triplanar_texture(texture_normal, uv1_power_normal, uv1_triplanar_pos).rgb;

	NORMAL_MAP_DEPTH = 0.0;
	float age_offset = texture(age_offset_noise, NODE_POSITION_WORLD.xy).r;

	if (noise_scale * 10. > age_offset){
		NORMAL_MAP_DEPTH = (noise_scale * 10. - age_offset) * normal_depth;

		vec3 albedo_tex_noisy = albedo_texture_color(texture_albedo_noisy, CAMERA_POSITION_WORLD, NODE_POSITION_WORLD);
		ALBEDO = color.rgb * mix(albedo_tex.rgb, albedo_tex_noisy, noise_scale * 10. - age_offset);

		float aged_roughness = noise_scale * 5.;
		float roughness_tex_noisy = dot(triplanar_texture(texture_roughness_noisy, uv1_power_normal, uv1_triplanar_pos), roughness_texture_channel);
		ROUGHNESS = aged_roughness + (noise_scale * 10. - age_offset) * mix(roughness_tex, roughness_tex_noisy, noise_scale * 10. - age_offset);

		ROUGHNESS = min(ROUGHNESS, 1.0);
	}
	ALPHA = color.a ;

}
