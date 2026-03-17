shader_type spatial;
render_mode unshaded;

#include "util.gdshaderinc"
#include "constants.gdshaderinc"
#include "camera_ray.gdshaderinc"
#include "constellation_sdf.gdshaderinc"
#include "cloud.gdshaderinc"


const float SHADOW_START = EPSILON * 100.0; // start shadows far enough from the surface that they do not intersect

// shading

uniform sampler2D screen_texture : hint_screen_texture, filter_linear_mipmap_anisotropic;
uniform sampler2D depth_texture : hint_depth_texture, filter_linear_mipmap_anisotropic;

uniform sampler2D bubble_gradient;

uniform vec3 sunDirection = vec3(0.0);

void vertex(){
	POSITION = vec4(-VERTEX.xy, 1.0, 1.0);
}

// cloud with adjustest settings based on chapter 9 - Participating media
vec4 sphereTraceRay(Ray ray, vec4 screen_tex, float depth, mat4 view_mat, mat4 proj_mat, float dist_to_sdf){
	vec3 _sunDirection = normalize(sunDirection);

	vec3 p = ray.p;
	float d;

	float _volumeStepSize = volumeStepSize * (1.0 + 0.25 * hash(uvec3(ray.p + 100000.0 * ray.dir)).r);

	vec3 resultColor = vec3(0.0);
	vec3 alphaNext = vec3(1.0);

	for (int i = 0; i < MAX_STEPS; ++i) {
		d = constellation_sdf(p, dist_to_sdf);

		if (d > dist_to_sdf) {
			break;
		}
		if (d > EPSILON){
			p = p + ray.dir * d;
		} else{
			vec3 localTransmittance = 1.0 - attenuationAt(p);
			vec3 stepTransmittance  = pow(localTransmittance, vec3(_volumeStepSize));

			vec3 emission = emissionAt(p, dist_to_sdf);

			float cosTheta = dot(_sunDirection, -ray.dir);

			vec3 inscattering = (1.0 - localTransmittance) *
								 texture(scatteringCurve, vec2(cosTheta * 0.5 + 0.5)).r
								* traceInscattering(Ray(p, _sunDirection), dist_to_sdf);

			resultColor = resultColor + alphaNext * (1.0-stepTransmittance) * emission;
			resultColor = resultColor + alphaNext * _volumeStepSize * emission
			                          + alphaNext * _volumeStepSize * inscattering;

			alphaNext = alphaNext * stepTransmittance;

			p = p + ray.dir * _volumeStepSize;
		}

	}

	resultColor = resultColor * texture(bubble_gradient, resultColor.xz).rgb;

	// clip with geometry
	vec4 p_to_view = (view_mat * vec4(p, 1.0));

	if(-p_to_view.z + dist_to_sdf * (dist_to_sdf / 30.0) < depth || depth < EPSILON){
		return vec4(resultColor + alphaNext * screen_tex.rgb, 1.0);
	}
	else{
		return vec4(screen_tex.rgb, 1.0);
	}
}

void fragment() {
	vec4 screen_tex = texture(screen_texture, SCREEN_UV);
	vec4 depth_tex = texture(depth_texture, SCREEN_UV);

	// depth calculation based on https://github.com/goosegarden/godot_sdf_integration
	float depth = depth_tex.r;
	depth = depth / 2.0 + 1.0;
	depth = PROJECTION_MATRIX[3][2] / (depth - PROJECTION_MATRIX[2][2]);

	vec2 screen_coord = (SCREEN_UV - vec2(0.5, 0.5));

	ivec2 viewport_size = textureSize(screen_texture, 0);
	float ratio = float(viewport_size.y) / float(viewport_size.x);
	screen_coord.y *= -ratio;

	mat4 camera_matrix = INV_VIEW_MATRIX; // view space to world space

	// required for better sdf accuracy
	float dist_to_constellation_1 = distance(CAMERA_POSITION_WORLD, pos_1);
	float dist_to_constellation_2 = distance(CAMERA_POSITION_WORLD, pos_2);

	float dist_to_sdf = dist_to_constellation_1 < dist_to_constellation_2 ? dist_to_constellation_1 : dist_to_constellation_2;

	vec4 final_color = sphereTraceRay(makeCameraRay(camera_matrix, PROJECTION_MATRIX, screen_coord), screen_tex, depth, VIEW_MATRIX, PROJECTION_MATRIX, dist_to_sdf);

	vec3 color_tonemapped = tonemap(final_color.rgb);

	ALBEDO = color_tonemapped;
	ALPHA = final_color.a;
}
