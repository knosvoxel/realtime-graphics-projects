// sky
#include "util.gdshaderinc"

uniform vec3 zenithColor  : source_color = vec3(0.2,0.3,0.5);
uniform vec3 horizonColor : source_color = vec3(0.2,0.45,0.75);

uniform vec3 sunColor : source_color = vec3(1.0);
uniform float sunBrightness = 5; // in f-stops
uniform vec3 sunDirection = vec3(0.7,0.7,-0.7); // normalized in shader
uniform float sunRadiusDegrees : hint_range(0.0,90.0) = 0.5;

// linearized colors

varying vec3 _zenithColor;
varying vec3 _horizonColor;
varying vec3 _sunColor;
varying float _sunBrightness; // in linear units: 2 ** sunBrightness

// sky varyings

varying vec3  _sunDirection;
varying float _cosSunRadius;
varying float _sinSunRadius;

void vertex(){
	// sky precompations

	_sunDirection = normalize(sunDirection);
	_cosSunRadius = cos(radians(sunRadiusDegrees));
	_sinSunRadius = sin(radians(sunRadiusDegrees));

	// color space conversions

	_zenithColor = sRGB_to_linear(zenithColor);
	_horizonColor = sRGB_to_linear(horizonColor);
	_sunColor = sRGB_to_linear(sunColor);

	// angle conversions
	_sunBrightness = pow(2.0, sunBrightness);
}

vec3 sky(vec3 dir) {
	dir = normalize(dir);

 	// blend horizon, zenith, draw sun

		return mix(mix(_horizonColor, _zenithColor, dir.y),
				   _sunColor * _sunBrightness,
				   smoothstep(_cosSunRadius*0.9999,
							  _cosSunRadius,
							  dot(dir,_sunDirection)));

}