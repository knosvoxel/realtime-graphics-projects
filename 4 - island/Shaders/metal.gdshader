shader_type spatial;
render_mode cull_disabled;

#include "util.gdshaderinc"

uniform vec3 albedo : source_color = vec3(0.0);

uniform float metallic = 1.0;
uniform float roughness = 0.0;

varying vec3 _albedo;

void vertex(){
	_albedo = linear_to_sRGB(albedo);
}

void fragment() {
	ALBEDO = _albedo;
	METALLIC = metallic;
	ROUGHNESS = roughness;
}
