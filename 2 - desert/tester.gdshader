shader_type canvas_item;

// for numeric test

const float EPSILON = 0.001; // larger than 0, but so small every smaller value is negative …
const float GRADIENT_DT = 0.05; // half of the step size
const float SURFACE_THRESHOLD = .15; // threshold for when to start stepping at half distance

// ... scalars

uniform float lambda;

// camera

uniform float ASPECT_RATIO = 1.77777777778; // 16.0/9.0
uniform float cameraHeight = 0.1;

uniform float azimuth = 0.0;
uniform float elevation = 0.0;

uniform bool perspective = true;
uniform float orthoScale = 50.;
uniform float vFoV_degrees : hint_range(0.0, 180.0)= 45.0;

uniform bool enableHeightContourLines = true;

// sky

uniform vec3 zenithColor  : source_color = vec3(0.2,0.3,0.5);
uniform vec3 horizonColor : source_color = vec3(0.2,0.45,0.75);

// 09_motvation
uniform vec3 sunColor : source_color = vec3(1.0);
uniform float sunBrightness = 5.; // in f-stops
uniform vec3 moonColor : source_color = vec3(1.0);
uniform float moonBrightness = 5.; // in f-stops
uniform vec3 sunDirection = vec3(0.7,0.7,-0.7); // normalized in shader
uniform float sunRadiusDegrees : hint_range(0.0,90.0) = 0.5;

uniform vec3 ambient : source_color = vec3(.25);

// tone mapper

uniform float L_white : hint_range(0.0, 10.0) = 1.0;
uniform float exposure : hint_range(-10.0, 10.0) = 0.0;

// ray marcher

const int MAX_STEPS = 500;
const float BACKGROUND_DISTANCE = 30.0; // from surface; if we are that far, we will never hit anything

// noise

uniform sampler2D duneNoise : filter_linear, repeat_enable;
uniform sampler2D sandTexture : filter_linear, repeat_enable;
uniform sampler2D rockNoise : filter_linear, repeat_enable;
uniform sampler2D rockTexture : filter_linear, repeat_enable;

// the coordinates that are used by the ray generator

uniform vec3 eye;
varying vec3 _eye;

varying vec3 _right;
varying vec3 _up;
varying vec3 _forward;

// linearized colors

varying vec3 _zenithColor;
varying vec3 _horizonColor;
varying vec3 _sunColor;
varying float _sunBrightness;
varying vec3 _moonColor;
varying float _moonBrightness;
// sky varyings

varying vec3  _sunDirection;
varying float _cosSunRadius;
varying float _sinSunRadius;

// shading

uniform float ambientOcclusionDistance = 1.0;
uniform int ambientOcclusionNSteps = 4;

// terrain

uniform float duneScale = 1.0;
uniform float duneScale2 = 1.0;

uniform float rockScale = 1.0;
uniform float rockScale2 = 1.0;

uniform float duneScaleFac = 1.;
uniform float rockScaleFac = 1.;
uniform float mixingDscale = 54.715;
uniform float mixingLowerScale = -0.83;
uniform float mixingHigherScale = 2.465;
uniform float texScale = 1.;
uniform float texScale2 = 1.;

uniform float duneHeight = 0;
uniform float rockHeight = 0;

uniform float smoothFactor = 1.;

uniform bool displayNormals = true;
uniform bool displayNormalSphere = true;
uniform vec3 normalSpherePos = vec3(2., 0., 0.);

// texturing

uniform float duneAddedScale = 0.005;
uniform int duneOctaves = 2;

uniform float rockAddedScale = 0.005;
uniform int rockOctaves = 4;

uniform float sandAmountOnRocks : hint_range(0.0, 1.5, 0.1)= 1.;

// fog

uniform float fogHeight = .2;
uniform float fogDensityFalloff = .5;

uniform vec3 fogColor : source_color = vec3(0.5, 0.6, 0.7);
uniform vec3 fogColorAtSun : source_color = vec3(1.0, 0.9, 0.7);

varying vec3 _fogColor;
varying vec3 _fogColorAtSun;

// shadows

const float SHADOW_START = EPSILON * 100.0; // start shadows far enough from the surface that they do not intersect
uniform bool enableShadows = true;

// clouds

uniform sampler2D cloudTexture : filter_linear, repeat_enable;

uniform float cloudOffset;
uniform float cloudScale = 1.;
uniform float cloudHeight = 20.;

uniform float windSpeed = 1.;

struct Ray {
	vec3 p;
	vec3 dir;
};

// tone mapping and sRGB conversion

/**
 * sRGB response curve. See: https://en.wikipedia.org/wiki/SRGB#Specification_of_the_transformation
 */

float linearize( float c ) {
  return (c < 0.04045) ? (c / 12.92) : (pow( (c + 0.055) / 1.055, 2.4));
}

vec3 sRGB_to_linear( vec3 sRGB) {

  // alpha channel is always linear: pass it through

  return vec3( linearize(sRGB.r), linearize(sRGB.g), linearize(sRGB.b));
}

float unlinearize(float f) {

  // alpha channel is always linear: pass it through

 return (f < 0.0031308) ? (12.92 * f) : (1.055 * pow(f, 0.416666667) - 0.055);
}

vec3 linear_to_sRGB( vec3 RGB) {

  // alpha channel is always linear: pass it through

  return vec3( unlinearize(RGB.r),
               unlinearize(RGB.g),
			   unlinearize(RGB.b));
}

float dunes(vec2 p) {

	float h = texture(duneNoise, p / duneScale2).x * duneScale;

	float mult = 2.;

	for (int i = 0; i < duneOctaves; i++){
		h += texture(duneNoise, p * mult).x / duneAddedScale;

		mult *= 2.;
	}

	h += duneHeight;

	return h;
}

float rocks(vec2 p) {

	float h = texture(rockNoise, p / rockScale2).x * rockScale;

	float mult = 2.;

	for (int i = 0; i < rockOctaves; i++){
		h += texture(rockNoise, p * mult).x / rockAddedScale;

		mult *= 2.;
	}

	h += rockHeight;

	return h;
}

void vertex() {
		// set up forward, up and right vectors

	// start with a standard system: look towards -z
	vec3 forward = vec3( 0.0,  0.0,  -1.0);
	vec3 right   = vec3( 1.0,  0.0,  0.0);
	vec3 up      = vec3( 0.0,  1.0,  0.0);

	// then, rotate by azimuth and elevation
	float _azimuth  = radians(azimuth);
	float _elevation = radians(elevation);
	// for easier readability, use generic rotation matrices

	// Godot's GLSL constructs matrices out of colum vectors
	// write them as rows
	mat3 rotateX = transpose(
		mat3( vec3(1.0,                0.0,              0.0),
	          vec3(0.0,    cos(_elevation),   -sin(_elevation)),
			  vec3(0.0,    sin(_elevation),    cos(_elevation))
			));

	mat3 rotateY = transpose(
		mat3( vec3(cos(_azimuth), 0.0, -sin(_azimuth)),
	          vec3(          0.0, 1.0,            0.0),
			  vec3(sin(_azimuth), 0.0,  cos(_azimuth))
			));

	mat3 combined_rotation = rotateY * rotateX;

	forward = combined_rotation * forward;
	right   = combined_rotation * right;
	up      = combined_rotation * up;

	_eye = eye;

	float duneHeightAtPos = dunes(_eye.xz);
	float rockHeightAtPos = rocks(_eye.xz);

	_eye.y = max(duneHeightAtPos, rockHeightAtPos) + cameraHeight;


	// scale camera for FoV and focal length

	// our y coordinate system is 2 high, from -1.0 to 1,0

	// scale vectors; by construction, they are already normalized
	_up = up;
	_right = right * ASPECT_RATIO;

	float focalLength = 2.0 / (2.0 * tan(radians(vFoV_degrees / 2.0))) ;
	_forward = forward * focalLength;

	// sky precompations

	_sunDirection = normalize(sunDirection);
	_cosSunRadius = cos(radians(sunRadiusDegrees));
	_sinSunRadius = sin(radians(sunRadiusDegrees));

	// color space conversions

	_zenithColor = sRGB_to_linear(zenithColor);
	_horizonColor = sRGB_to_linear(horizonColor);
	_sunColor = sRGB_to_linear(sunColor);
	_moonColor = sRGB_to_linear(moonColor);

	_fogColor = sRGB_to_linear(fogColor);
	_fogColorAtSun = sRGB_to_linear(fogColorAtSun);

	// angle conversions

	_sunBrightness = pow(2.0, sunBrightness);
	_moonBrightness = pow(2.0, moonBrightness);

}

vec3 sky(vec3 dir) {
	dir = normalize(dir);

	vec3 skyColor = mix(_horizonColor, _zenithColor, clamp(pow(dir.y, 0.2), 0, 1));
	vec3 sun = _sunColor * sunBrightness;
	vec3 moon = _moonColor * moonBrightness;
	vec3 sky = mix(skyColor, sun, smoothstep(_cosSunRadius * 0.9997, _cosSunRadius, dot(dir, _sunDirection)));
	sky = mix(sky, moon, smoothstep(_cosSunRadius * 0.9997, _cosSunRadius, dot(dir, -_sunDirection)));

	return sky;
}


vec3 background(Ray ray) {

	return sky(ray.dir);

}

// SDF primitives ============================================================

// ... insert here ...

// SDF primitives and operations from
//
// Inigo Quilez: Computer Graphcis, Mathematics, Shaders, Fractals, Demoscene and
// More – Articles -- Distance Functions
// https://iquilezles.org/articles/distfunctions/
// retrieved 2023-11-12 under the [MIT license](https://opensource.org/licenses/MIT)
//
// Copyright <YEAR> <COPYRIGHT HOLDER>
//
// Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the “Software”), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
//
// The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
//
// THE SOFTWARE IS PROVIDED “AS IS”, WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
//
// eventual modifications are limited to make them work in this code environment and/or cosmetic

// ... paste here ...

// end of SDF primitives and operations based on Inigo Quilez' code

vec3 translate(vec3 p, vec3 by) {
    return p - by;
}

float sphere(vec3 p, vec3 center, float radius) {
    return length(p - center) - radius;
}

float plane(vec3 p, vec3 normal, float dist) {
    return dot(p, normal) - dist;
}

float opUnion( float d1, float d2 ) {
    return min(d1,d2);
}

float opSmoothUnion( float d1, float d2, float k ) {
    float h = clamp( 0.5 + 0.5*(d2-d1)/k, 0.0, 1.0 );
    return mix( d2, d1, h ) - k*h*(1.0-h);
}

float sdfDunes(vec3 p){
	float dunes = plane(p, vec3(0, 1, 0), dunes(p.xz));
	return dunes;
}

float sdfRocks(vec3 p){
	float rocks = plane(p, vec3(0, 1, 0), rocks(p.xz));
	return rocks;
}

float terrain(vec3 p) {
	float dunes = sdfDunes(p);
	float rocks = sdfRocks(p);

	float dunesWithRocks = opSmoothUnion(dunes, rocks, smoothFactor);

	return dunesWithRocks;
}

float sdf(vec3 p) {

	float terrain = terrain(p);

	if(displayNormals){
		if (displayNormalSphere){
			return opUnion(terrain, sphere(p, normalSpherePos, .3));
		}
		else{
			return terrain;
		}
	}

	else if(enableHeightContourLines){
		return terrain;
	}

	else{
		float clouds = plane(translate(p, vec3(0., cloudHeight, 0.)), vec3(0., -1., 0.), 0.);

		return opUnion(clouds, terrain);
	}

}

// Taken from Inigo Quilez article on better shadows
// https://iquilezles.org/articles/rmshadows/
float softShadow(vec3 p, vec3 dir){
	float res = 1.;
	float t = SHADOW_START;
	float w = _sinSunRadius;

	for (int i = 0; i < 256 && t < BACKGROUND_DISTANCE; i++) {

		float h = terrain(p + t * dir);
		res = min(res, h / (w * t));
		t += clamp(h, 0.005, 0.50);
		if (res < -1.0 ||t > BACKGROUND_DISTANCE) break;
	}
	res = max(res, -1.0);
	return 0.25 * (1.0 + res) * (1.0 + res) * (2.0 - res);
}

float ambient_occlusion(vec3 point, vec3 normal) {
	if (lambda < 0.5) { // quick switch
		return 1.0;
	}

	float ao = 0.0;

	float stepSize = ambientOcclusionDistance / float(ambientOcclusionNSteps);
	float steppedDistance = 0.0;

	for (int i = 0; i < ambientOcclusionNSteps ; ++i) {
		steppedDistance += stepSize;
		float d = sdf(point + normal * steppedDistance);
		ao += 1.0 - clamp(d / steppedDistance,0.0,1.0);
	}

	return ao / float(ambientOcclusionNSteps);
}

vec3 shade(vec3 albedo, vec3 point, vec3 normal) {
	// sun : Lambertian
	// the integral over the upper hemisphere times cos(theta) equals to pi
	// this cancels out with albedo/pi from lambertian BRDF

	albedo *= albedo;

	float shadow = 1.;
	float moonShadow = 1.;

	if (enableShadows){
		shadow = softShadow(point, _sunDirection);
		moonShadow = softShadow(point, -_sunDirection);
	}

	float ambientVisibility = (1.0 - ambient_occlusion(point, normal));

	// 09_motivation
	return albedo * ((max(0.0, dot(_sunDirection, normal)) * shadow * _sunColor * _sunBrightness) // sun
				+ (max(0.0, dot(-_sunDirection, normal)) * moonShadow * _moonColor * moonBrightness * 0.05 - 0.2)
				+ (max(0.0, normal.y)) * ambientVisibility * _zenithColor // sky
				+ ambient * ambientVisibility // ambient / bounce
				) ;
}

vec3 calcNormal(vec3 p, float mixingFactor) {

	float dtToScaleWith = mix(duneScaleFac, rockScaleFac, mixingFactor);

	vec3 dx = vec3(GRADIENT_DT * dtToScaleWith, 0.0, 0.0);
	vec3 dy = vec3(0.0, GRADIENT_DT * dtToScaleWith, 0.0);
	vec3 dz = vec3(0.0, 0.0, GRADIENT_DT * dtToScaleWith);

	vec3 normal = vec3( (sdf(p + dx) - sdf(p - dx))
				/ (2.0 * GRADIENT_DT * dtToScaleWith),
				 (sdf(p + dy) - sdf(p - dy))
				/ (2.0 * GRADIENT_DT * dtToScaleWith),
		 		 (sdf(p + dz) - sdf(p - dz))
				/ (2.0 * GRADIENT_DT * dtToScaleWith)
	);

	return normalize(normal);
}

// Based on Inigo Quilez's colorful fog
//https://iquilezles.org/articles/fog/
vec3 applyFog(vec3 col, float d, vec3 dir){

	float fogAmount = (fogHeight / fogDensityFalloff) *
		exp(-_eye.y*fogDensityFalloff) * (1.0 - exp(-d * dir.y
			* fogDensityFalloff)) / dir.y;

	float sunAmount = max(dot(dir, _sunDirection), 0.0);
	float moonAmount = max(dot(dir, -_sunDirection), 0.0);

	vec3 finalFogColor = mix(_fogColor,
						_fogColorAtSun,
						pow(sunAmount, 8.0));

	finalFogColor = mix(finalFogColor,
					_fogColorAtSun,
					pow(moonAmount, 8.0));

	return mix(col, finalFogColor, fogAmount);
}

vec3 visualizeNormals(vec3 p, vec3 normal){
	vec3 light = vec3(0.0);

	light += max(0.0, dot(vec3(1.0, 0.0, 0.0), normal)) * vec3(1.0, 0.0, 0.0);
	light += max(0.0, dot(vec3(0.0, 0.0, 1.0), normal)) * vec3(0.0, 1.0, 0.0);
	light += max(0.0, dot(vec3(-1.0, 0.0, 0.0), normal)) * vec3(0.0, 0.0, 1.0);
	light += max(0.0, dot(vec3(0.0, 0.0, -1.0), normal)) * vec3(1.0, 1.0, 0.0);
	light += max(0.0, dot(vec3(0.0, 1.0, 0.0), normal)) * vec3(1.0, 0.0, 1.0);

	return light;

}

vec3 sphereTraceRay(Ray ray) {

	// step front-to-back over the ray
	float stepSize = 1.;

	vec3 p = ray.p;
	float d;

	float d1;
	float d2;

	for (int i = 0; i < MAX_STEPS; ++i) {
		d = sdf(p);

		if (d < EPSILON || d > BACKGROUND_DISTANCE) {
			break;
		}

		if ( d < SURFACE_THRESHOLD){
			stepSize = 0.5;
		}

		p = p + ray.dir * d * stepSize;
	}

	if (d < EPSILON) { // shade surface
		// Clouds
		if(p.y > cloudHeight - cloudOffset){
			float hitDistance = distance(_eye.xz, p.xz);
			vec3 cloudColor = background(ray) +
				smoothstep(0., 1., texture(cloudTexture, (p.xz + vec2(windSpeed, 0.) * TIME)
				/ cloudScale).rgb) * smoothstep(1., 0., hitDistance / 500.);
			return applyFog(cloudColor, length(p - ray.p), ray.dir);
		}

		// Terrains
		d1 = sdfDunes(p);
		d2 = sdfRocks(p);

		float mixingFactor = smoothstep(0. + mixingLowerScale, 1. + mixingHigherScale, d1 * mixingDscale - d2);

		vec3 normal = calcNormal(p, mixingFactor);

		if (enableHeightContourLines){

			float height = p.y;

			if (mod(height, 0.03) <= 0.005){
				return vec3(0.);
			}
			else{
				return vec3(1.);
			}
		}

		if(displayNormals)
		{
			return visualizeNormals(p, normal);
		}

		vec4 rockTex = texture(rockTexture, vec2(p.y * sin(p.x) * sin(p.z)) * texScale);
		vec4 sandTex = texture(sandTexture, p.xz);

		vec3 mixTex;

		float normalAngleFac = dot(vec3(0., 1., 0.), normal);
		mixingFactor -= smoothstep(0.8, 1., dot(normalAngleFac, sandAmountOnRocks + 0.8));

		if (mixingFactor > 0.){
			rockTex = mix(rockTex, texture(rockTexture, p.xz), sin(p.x) * texScale2);
			rockTex = mix(rockTex, texture(rockTexture, p.xz), sin(p.z) * texScale2);

			rockTex /= 1.5;

			mixTex = mix(sandTex.rgb, rockTex.rgb, mixingFactor);
			return applyFog(shade(mixTex, p, normal), length(p - ray.p), ray.dir);
		}
		else{
			return applyFog(shade(sandTex.rgb, p, normal), length(p - ray.p), ray.dir);
		}

	} else {
		if(displayNormals || enableHeightContourLines)
		{
			return vec3(1.);
		}
		else{
			return max(applyFog(background(ray), length(p - ray.p), ray.dir), background(ray));
		}
	}
}

Ray makePerspectiveRay(vec2 xy) {
	// construct ray

	Ray ray;
	ray.p = _eye;
	ray.dir = normalize(_forward + xy.x * _right + xy.y * _up);
	return ray;
}

Ray makeOrthoRay(vec2 xy){
	Ray ray;
	ray.p = _eye + vec3(xy.x * cameraHeight, 1.0, xy.y * cameraHeight);
	ray.dir = vec3(0., -1., 0.);
	return ray;
}

/* see: Equation (4) in
 *
 * Reinhard, E., Stark, M., Shirley, P., and Ferwerda, J. 2002.
 * Photographic tone reproduction for digital images.
 * ACM Trans. Graph. (Proc. SIGGRAPH 2002 special issue) 21, 3, 267–276.
 */

vec3 tonemap(vec3 v) {
    float L = dot(vec3(0.2126, 0.7152, 0.0722), v);
    return v * (1.0 + L / (L_white * L_white) ) / (1.0 + L);
}

void fragment() {
	// center on (0.0) ; make the y range from -1 to 1 and point upwards


	vec2 xy = (UV - vec2(0.5,0.5)) * 2.0;
	xy.y *= -1.0;

	Ray ray;
	if(perspective){
		ray = makePerspectiveRay(xy);
	}
	else {
		xy /= orthoScale;
		ray = makeOrthoRay(xy);
	}

	COLOR = vec4(linear_to_sRGB(tonemap(sphereTraceRay(ray) * pow(2.0, exposure))), 1.0);
}
