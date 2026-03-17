shader_type spatial;

const float H = 0.001;

uniform sampler2D height_noise;
uniform float height_scale = 1.0;

uniform float removal_range : hint_range(1.0, 10.0, 0.1) = 5.0;

uniform sampler2D texture_albedo : source_color, filter_linear_mipmap, repeat_enable;

uniform float roughness : hint_range(0.0, 1.0);

uniform sampler2D texture_normal : hint_roughness_normal, filter_linear_mipmap, repeat_enable;
uniform float normal_scale : hint_range(-16.0, 16.0);
varying vec3 uv1_triplanar_pos;

uniform float uv1_blend_sharpness : hint_range(0.0, 150.0, 0.001);
varying vec3 uv1_power_normal;

uniform vec3 uv1_scale;
uniform vec3 uv1_offset;

// set by script
uniform vec3 player_pos;

float displacement(vec3 pos, float dist){
	float texture_height = texture(height_noise, pos.xz * uv1_scale.xz).x * height_scale;

	if (dist <= removal_range){
		if (dist > removal_range - 1.0) {
			return fract(dist + 1.0 - fract(removal_range)) * texture_height + texture_height * 0.01;
		}
		else {
			return 0.0;
		}
	}
	else{
		return texture_height;
	}
}

void vertex() {
	// displacement map
	vec3 t = TANGENT;
	vec3 b = BINORMAL;
	vec3 n = NORMAL;

	vec3 vert_world = NODE_POSITION_WORLD + VERTEX;

	float dist = distance(player_pos, vert_world);

	VERTEX += n * displacement(vert_world, dist);
    float dt = ( displacement(vert_world + t * H, dist) - displacement(vert_world - t * H, dist)) / (2.0 * H);
    float db = ( displacement(vert_world + b * H, dist) - displacement(vert_world - b * H, dist)) / (2.0 * H);
    TANGENT  = normalize(t + n * dt);
    BINORMAL =           b + n * db; // normalized later
    //
    NORMAL = normalize(cross(TANGENT,BINORMAL));
    //// possibly, the new tangent and binormal were not perpendicular anu more
    BINORMAL = normalize(cross(NORMAL, TANGENT));

	uv1_power_normal = pow(abs(NORMAL), vec3(uv1_blend_sharpness));
	uv1_triplanar_pos = VERTEX * uv1_scale + uv1_offset;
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
	ALBEDO = albedo_tex.rgb;

	vec4 roughness_texture_channel = vec4(1.0, 0.0, 0.0, 0.0);
	ROUGHNESS = roughness;

	NORMAL_MAP = triplanar_texture(texture_normal, uv1_power_normal, uv1_triplanar_pos).rgb;
	NORMAL_MAP_DEPTH = normal_scale;
}
