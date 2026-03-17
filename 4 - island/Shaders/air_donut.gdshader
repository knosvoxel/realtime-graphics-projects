shader_type spatial;
render_mode blend_mix, depth_draw_always, cull_back, diffuse_burley, specular_schlick_ggx;

#include "util.gdshaderinc"

uniform vec3 albedo : source_color;
uniform float alpha = 1.0;
uniform sampler2D air_noise_1 : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D air_noise_2 : source_color, filter_linear_mipmap, repeat_enable;

uniform float time_scale = 0.1;
uniform float displacement_scale = 0.1;

varying vec3 _albedo;

void vertex(){
	_albedo = linear_to_sRGB(albedo);
	
	VERTEX += VERTEX * texture(air_noise_2, texture(air_noise_1, UV + TIME * time_scale).xy * UV).r * displacement_scale;
}


void fragment() {
	vec4 albedo_tex = texture(air_noise_2, texture(air_noise_1, UV + TIME * time_scale).xy * UV);
	ALBEDO = _albedo * albedo_tex.rgb;
	
	ALPHA *= alpha * albedo_tex.a;
}
