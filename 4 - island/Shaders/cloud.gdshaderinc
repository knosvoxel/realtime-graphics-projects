// Cloud functions

#include "constants.gdshaderinc"
#include "camera_ray.gdshaderinc"
#include "util.gdshaderinc"
#include "constellation_sdf.gdshaderinc"
#include "webgl-noise.gdshaderinc"

uniform float volumeStepSize = 0.01;
const int MAX_INSCATTERING_STEPS = 50;
uniform float inscatteringStepSize = 0.2;

// volume
uniform sampler2D volumeDensityCurve;
uniform sampler2D volumeEmissionCurve;
uniform float volumeEmissionBrightnessMultiplier = 1.0;

uniform sampler2D scatteringCurve;

uniform float emission_scale = 1.0;

// Integer Hash II ===========================================================

// The MIT License
// Copyright © 2017 Inigo Quilez
// Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions: The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software. THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

// Based on https://www.shadertoy.com/view/4tfyW4, but simpler and faster
//
// See these too:
//
// - https://www.shadertoy.com/view/llGSzw
// - https://www.shadertoy.com/view/XlXcW4
// - https://www.shadertoy.com/view/4tXyWN
//
// Not testes for uniformity, stratification, periodicity or whatever. Use (or not!) at your own risk

// minimal adaptations: remove unncessary constants, change names to avoid namespace
// clashes  -- Martin Fuchs

const uint hash_k = 20170906U;    // Today's date (use three days ago's dateif you want a prime)

vec3 hash( uvec3 x ) {
    x = ((x>>8U)^x.yzx)*hash_k;
    x = ((x>>8U)^x.yzx)*hash_k;
    x = ((x>>8U)^x.yzx)*hash_k;

    return vec3(x)*(1.0/float(0xffffffffU));
}

// Integer Hash II ends ======================================================

float densityAt(vec3 p) {
	p *= 0.1;
	p.y = clamp(p.y, 0.0, 1.0);
	return  (
		           (1.0 - cellular2x2x2(p * 0.5 + 0.25 * vec3(TIME,0.25*TIME,TIME)).r)
		  + 0.5  * (1.0 - cellular2x2x2(p * 2.0 + 0.35 * vec3(TIME,0.125*TIME,TIME)).r)
	      + 0.25 * (1.0 - cellular2x2x2(p * 4.0 + vec3(TIME,0.125*TIME,-0.25*TIME)).r)
			 ) * smoothstep(1.4,0.8,abs(p.y))  ;//- ;
//	return  -(sdRoundCone(-p - vec3(0.0,-1.0,0.0), 0.30, 0.85, 2.0))
//		- 0.5 *   ( 0.5 * snoise(vec4(p * 2.0 - vec3(0.0,47.0, 0.0), 1.0))
//		           +snoise(vec4(p * 1.0 - vec3(0.0, 0.0, 0.0), 1.0))
//				);
}

vec3 emissionAt(vec3 p, float dist) {
	vec3 emission = sRGB_to_linear(texture(volumeEmissionCurve,vec2(densityAt(p))).rgb) * volumeEmissionBrightnessMultiplier;

	if (dist <= start_distance){
		float dist_normalized = dist / start_distance;
		emission += (1.0 - dist_normalized) * emission_scale;
	}

	return emission;
}

vec3 attenuationAt(vec3 p) {
	return texture(volumeDensityCurve,vec2(densityAt(p))).rgb;
}

vec3 traceInscattering(Ray ray, float dist_to_sdf) {
	// mostly copied from sphereTraceRay, with the following exceptions:
	// only inscattering from the sunDirection, no emmission (we would have
	// to gather emission contributions from all directions, recursively at that;
	// doing this just for the direction to the sun would bias us more than not doing
	// it at all)

	float _inscatteringStepSize = inscatteringStepSize
	                * (1.0 + 0.25 * hash(uvec3(ray.p + 100000.0 * ray.dir)).r);
	//_inscatteringStepSize = inscatteringStepSize;

	vec3 p = ray.p;

	float d;

	vec3 alphaNext = vec3(1.0);

	for (int i = 0; i < MAX_INSCATTERING_STEPS; ++i) {
		d = constellation_sdf(p, dist_to_sdf);
		// do not stop at the surface! instead,
		// stop when we have come far away
		if ( d > BACKGROUND_DISTANCE) {
			break;
		}
		if (d > EPSILON) { // outside the bounding volume, nothing happens
			p = p + ray.dir * d;
		} else { // inside, render the volume

			vec3 localTransmittance = 1.0 - attenuationAt(p);
			vec3 stepTransmittance  = pow(localTransmittance, vec3(_inscatteringStepSize));

			alphaNext = alphaNext * stepTransmittance;

			p = p + ray.dir * _inscatteringStepSize;
		}
	}

	return alphaNext;
}

float Henyey_Greenstein(float costheta, float g) {
	// source: https://pbr-book.org/4ed/Volume_Scattering/Phase_Functions#TheHenyeyndashGreensteinPhaseFunction

	return (1.0 / (4.0 * PI)) * (1.0 - g*g) / pow( 1.0 + g*g + 2.0*g*costheta, 1.5);
}
