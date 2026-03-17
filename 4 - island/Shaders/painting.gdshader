shader_type spatial;

#include "ray.gdshaderinc"
#include "util.gdshaderinc"
#include "sdf_functions.gdshaderinc"

const float FAR = 10000.0;   // distance to background
const float EPSILON = 0.001; // larger than 0, but so small every smaller value is negative …
const float GRADIENT_DT = 0.001; // half of the step size

const int MAX_STEPS = 100;
const float BACKGROUND_DISTANCE = 10.0; // from surface; if we are that far, we will never hit anything

uniform float size_x = 1.5;
uniform float size_y = 2.0;

uniform float radius = 1.0;

uniform sampler2D water_noise : repeat_enable, filter_linear;
uniform float wave_height = 1.0;
uniform float water_height_offset = 0.0;
uniform float uv_scale;

uniform vec3 deep_water_color : source_color;
uniform float mix_factor = 0.5;

uniform sampler2D brush_noise : repeat_enable;

uniform sampler2D environment : filter_linear, repeat_enable;

varying vec3 _deep_water_color;

void vertex(){
	_deep_water_color = linear_to_sRGB(deep_water_color);
}

float sdf(vec3 p){
	float h = texture(water_noise, p.xz * uv_scale).x * wave_height;

	p = translate(p, vec3(0.0, water_height_offset, 0.0));

	return plane(p, vec3(0.0, 1.0, 0.0), h);
}

vec3 sky(vec3 dir) {
	dir = normalize(dir);
	float theta = acos(dir.y);
	float phi = atan(dir.z, dir.x);

	return texture(environment, vec2(phi/TAU, theta/PI)).rgb;
}

// simplified copy of ocean plane as an SDF
vec3 sphereTraceRay(Ray ray) {
	vec3 p = ray.p;
	float d;

	for (int i = 0; i < MAX_STEPS; ++i) {
		d = sdf(p);
		if (d < EPSILON || d > BACKGROUND_DISTANCE) {
			break;
		}
		p = p + ray.dir * d;
	}

	if (d < EPSILON) { // water
		vec3 water_color = texture(water_noise, p.xz * uv_scale).rgb;
		return linear_to_sRGB(mix(water_color, _deep_water_color, mix_factor));
	} else { // sky
		vec3 rotated_dir = ray.dir;
		rotated_dir.x *= -1.0;
		rotated_dir.z *= -1.0;
		return sky(rotated_dir);
	}
}


void fragment() {
	vec2 uv = (UV - vec2(0.5)) * 2.0;

	float ratio = size_y / size_x;
	uv.y *= -ratio;

	float curr_radius = length(uv);

	// tonemapped for more accurate color
	ALBEDO = tonemap(sphereTraceRay(makeRay(uv)) * pow(2.0, exposure)) * texture(brush_noise, UV).r;
}
