shader_type spatial;
render_mode blend_mix, depth_draw_opaque, cull_disabled, diffuse_burley, specular_schlick_ggx;

#include "util.gdshaderinc"

uniform vec3 albedo : source_color;

uniform sampler2D color_gradient : source_color;

uniform float time_scale = 10.0;

varying vec3 _albedo;

// wing flaps
void vertex() {
	_albedo = linear_to_sRGB(albedo);
	
	float abs_z = abs(VERTEX.z);

	if (abs_z > 1.0){
		VERTEX.y -= sin(TIME * time_scale);
		VERTEX.x -= abs(cos(TIME * time_scale * 0.5) * 5.) * 0.2;
	}

	if (abs_z > 0.2 && abs_z < 0.3){
		VERTEX.y -= sin(TIME * time_scale) * 0.1;
		VERTEX.x -= abs(cos(TIME * time_scale * 0.5) * 0.05);

	}
}

void fragment() {
	ROUGHNESS = 1.0;

	float body = (VERTEX.x + 1.) / 2.0;
	ALBEDO = vec3(smoothstep(0.0, 1.0, 1.0 - body)) * _albedo;
}
