shader_type canvas_item;

// for numeric test

const float FAR = 10000.0;   // distance to background
const float EPSILON = 0.001; // larger than 0, but so small every smaller value is negative …
const float GRADIENT_DT = 0.05; // half of the step size

// generic shader parameters ...

// .. Vectors

uniform vec3 P;
uniform vec3 Q;

// ... scalars

uniform float lambda;
uniform float mu;

// camera

uniform float ASPECT_RATIO = 1.77777777778; // 16.0/9.0

uniform float cameraDistance = 1.0;
uniform float azimuth = 0.0;
uniform float elevation = 0.0;

uniform float vFoV_degrees : hint_range(0.0, 180.0)= 45.0;

// sky

uniform sampler2D environment : filter_linear, repeat_enable;

// water

uniform bool smoothNormals = true;

uniform float waterLevel = 0.0;

uniform float amplitude = 0.5;
uniform float frequency = 1.;

uniform vec3 waterColor : source_color = vec3(0.8,0.9,1.0);

uniform float water_speed = 80.0;
uniform float wave_height = 1.0;

uniform float waterTransparency : hint_range(0.0, 1.0) = 0.95;

uniform float freqX1 = 2.1;
uniform float freqX3 = 1.72;
uniform float freqX4 = 2.221;
uniform float freqX5 = 10.423;

uniform float freqZ2 = 2.1;
uniform float freqZ3 = 1.0;
uniform float freqZ4 = 0.1;
uniform float freqZ5 = 1.122;

uniform float tMult3 = 1.121;
uniform float tMult41 = 2.;
uniform float tMult42 = 0.437;
uniform float tMult5 = 3.269;

uniform float mult1 = 4.5;
uniform float mult2 = 4.5;
uniform float mult3 = 4.0;
uniform float mult4 = 4.0;
uniform float mult5 = 3.0;

// tone mapper

uniform float L_white : hint_range(0.0, 10.0) = 1.0;
uniform float exposure : hint_range(-10.0, 10.0) = 0.0;

// ray marcher

const int MAX_STEPS = 100;
const float BACKGROUND_DISTANCE = 100.0; // from surface; if we are that far, we will never hit anything

uniform float reflectionAmount : hint_range(0.0, 1.0) = 1.;
uniform float reflectionBlend : hint_range(0.0, 10.0) = 1.;

// lanterns
uniform sampler2D paper_noise;
uniform vec3 paper_gradient : source_color;
uniform vec3 dark_paper : source_color;

uniform float light_height : hint_range(-10.0, 10.0, 0.1) = 0.0;
uniform vec3 light_color : source_color = vec3(1.0);
uniform float light_intensity : hint_range(0.0, 10.0, 0.1) = 30.;

uniform float lanternRotationAmount = 3.;
uniform float lanternHeightChangeAmount = 0.2;

uniform float flickerSpeed : hint_range(0.0, 1.0, 0.01)= 0.2;

uniform float candleWidth : hint_range(0.0, 20.0, 0.1) = 3.;

const int MAX_LANTERN_AMOUNT = 16;
uniform vec2 lanternPositions[MAX_LANTERN_AMOUNT];
uniform float lanternYShift = 0.9;

// the coordinates that are used by the ray generator

varying vec3 _eye;

varying vec3 _right;
varying vec3 _up;
varying vec3 _forward;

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

void vertex() {
		// set up forward, up and right vectors

	// start with a standard system: look towards -z
	vec3 forward = vec3( 0.0,  0.0,  1.0);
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

	_forward = combined_rotation * forward;
	_right   = combined_rotation * right;
	_up      = combined_rotation * up;

	_eye = -_forward * cameraDistance;

	// scale camera for FoV and focal length

	// our y coordinate system is 2 high, from -1.0 to 1,0

	float focalLength = 2.0 / (2.0 * tan(radians(vFoV_degrees / 2.0))) ;

	// scale vectors; by construction, they are already normalized

	_right = _right * ASPECT_RATIO;
	_forward = _forward * focalLength;

}

Ray makeRay(vec2 xy) {
	// construct ray

	Ray ray;
	ray.p = _eye;
	ray.dir = normalize(_forward + xy.x * _right + xy.y * _up);
	return ray;
}

vec3 sky(vec3 dir) {
	dir = normalize(dir);
	float theta = acos(dir.y);
	float phi = atan(dir.z, dir.x); // bugfix 2023-11-18: do not add PI, use repeating texture instead

	// debug code: paint coordinate axes
	/*
	if (dir.x >  0.99) return vec3(1.0, 0.0, 0.0);
	if (dir.x < -0.99) return vec3(0.0, 1.0, 1.0);
	if (dir.y >  0.99) return vec3(0.0, 1.0, 0.0);
	if (dir.y < -0.99) return vec3(1.0, 0.0, 1.0);
	if (dir.z >  0.99) return vec3(0.0, 0.0, 1.0);
	if (dir.z < -0.99) return vec3(1.0, 1.0, 0.0);
	*/

	return texture(environment, vec2(phi/TAU, theta/PI)).rgb;
}

// vaguely based on https://www.shadertoy.com/view/4sXGRM#
// vaguely based on https://thebookofshaders.com/13/
float calculateWaterHeight(vec2 pos) {
	float x = pos.x;
	float z = pos.y;

	float y = 0.0;
	float t = 0.01 * (-TIME * water_speed);

	y += sin(x * frequency * freqX1 + t) * mult1;
	y += sin(z * frequency * freqZ2 + t) * mult2;
	y += sin(x * frequency * freqX3 + z * freqZ3 + t * tMult3) * mult3;
	y += sin(x * frequency * freqX4 + z * freqZ4 * t / tMult41 + t * tMult42) * mult4;
	y += sin(x * frequency * freqX5 + z * freqZ5 + t * tMult5) * mult5;
	y *= amplitude*0.06;

	return waterLevel + y;
}

// vaguely based on https://www.shadertoy.com/view/4sXGRM#
vec3 calculateWaterNormal(vec3 hitPos, Ray ray){
	float detailScale = 1.0 + smoothstep(0.0, 1.0, abs(ray.p.y) / 50.0); // Scale with distance.

	vec2 offsetX = vec2(0.1, 0.0) * wave_height * detailScale;
	vec2 offsetZ = vec2(0.0, 0.1) * wave_height * detailScale;

	vec3 normal = normalize(vec3(
		calculateWaterHeight(hitPos.xz - offsetX) - calculateWaterHeight(hitPos.xz + offsetX),
		1.0,
		calculateWaterHeight(hitPos.xz - offsetZ) - calculateWaterHeight(hitPos.xz + offsetZ)));


	// https://www.shadertoy.com/view/MdXyzX
	if (smoothNormals){
		normal = mix(normal, vec3(0.0, 1.0, 0.0), 0.8 * min(1.0, sqrt(distance(_eye, hitPos)*0.01) * 1.1));
	}

	return normal;
}

// Inigo Quilez
vec4 boxmap (sampler2D tex, vec3 p, vec3 normal, float k) {
	vec4 x = texture(tex, p.yz);
	vec4 y = texture(tex, p.zx);
	vec4 z = texture(tex, p.xy);

	vec3 w = pow(abs(normal), vec3(k));

	return (x * w.x + y * w.y + z * w.z) / (w.x + w.y + w.z);
}


vec3 rotateX(vec3 p, float byRadians) { // matrix multiplication by hand
    return vec3(p.x, p.y * cos(byRadians) - p.z * sin(byRadians),
                p.y * sin(byRadians) + p.z * cos(byRadians)); }
vec3 rotateY(vec3 p, float byRadians) {
    return vec3(p.x * cos(byRadians) - p.z * sin(byRadians), p.y,
                p.x * sin(byRadians) + p.z * cos(byRadians)); }
vec3 rotateZ(vec3 p, float byRadians) {
    return vec3(p.x * cos(byRadians) - p.y * sin(byRadians),
                p.x * sin(byRadians) + p.y * cos(byRadians), p.z); }


vec3 rotationAt(vec3 p, vec3 lanternPosition) {

	lanternPosition = normalize(lanternPosition);

	vec3 hitPos = vec3(lanternPosition.x, waterLevel, lanternPosition.z);

	Ray ray = makeRay(lanternPosition.xy);

	vec3 normal = calculateWaterNormal(hitPos, ray);

	float angleX = acos(dot(normal.xy, vec2(0., 1.)));
	float angleZ = acos(dot(normal.zy, vec2(0., 1.)));

	p = rotateX(p, angleX * lanternRotationAmount);
	p = rotateZ(p, angleZ * lanternRotationAmount);

	return p;
}

vec3 shiftByLanternPos(vec3 p, vec3 lanternPos) {
	for(int i = 0; i < MAX_LANTERN_AMOUNT; i ++){

	}

	if (mod(p.x, lanternPos.x) != 0.){
		p.x -= lanternPos.x;
	}
	if (mod(p.y, lanternPos.y) != 0.){
		p.y -= lanternPos.y;
	}
	if (mod(p.z, lanternPos.z) != 0.){
		p.z -= lanternPos.z;
	}

	float waterHeightAtPos = calculateWaterHeight(lanternPos.xz);
	p.y -= waterHeightAtPos * lanternHeightChangeAmount;

	return p;
}

// normal is normalized

vec3 shade(vec3 point, vec3 rayDir, vec3 normal) {
	float shortest_dist = 10000000.;
	vec3 correctLantern = vec3(0.0);

	for(int i = 0; i < MAX_LANTERN_AMOUNT; i++){
		vec2 lanternPos = lanternPositions[i];
		vec3 lanternPos3D = vec3(lanternPos.x, waterLevel + lanternYShift, lanternPos.y);
		float distanceToLantern = distance(point, lanternPos3D);
		if(distanceToLantern < shortest_dist){
			correctLantern = lanternPos3D;
			shortest_dist = distanceToLantern;
		}

	}
	point = shiftByLanternPos(point, correctLantern);

	point = rotationAt(point, correctLantern);
	point = rotateY(point, length(correctLantern));

	vec3 col = boxmap(paper_noise, 0.5 * 0.5 * (point + vec3(2.)), normal, 8.0).rgb;
	col *= col;
	col *= 1.0 - smoothstep(1.0, 6.0, length(point.xz));

	float gradient = (step(mod(point.y * 10., 2.), 1.0) + 1. - fract(mod(point.y * 10., 2.)));
	col += (gradient + 1.) * paper_gradient;

	col *= col;
	col /= 5.;

	if (point.y >= 1.08 ||
		point.y >= -1.3 && point.y <= -0.9 ||
		point.x < 0.05 && point.x > -.05  ||
		point.z < 0.05 && point.z > -.05)
		{
		col = boxmap(paper_noise, 0.5 * 0.5 * (point + vec3(2.)), normal, 8.0).rgb;
		col *= col;
		col *= dark_paper;

	}

	// Candle light calculation
	vec3 light_pos = vec3(0.0, light_height, 0.0);
	vec3 distance_to_point = light_pos - point;
	distance_to_point /= 7.;
	distance_to_point *= distance_to_point;
	distance_to_point *= distance_to_point;

	distance_to_point *= 2.;

	// vertical light effect
	float lightFactor = calculateWaterHeight(correctLantern.xz);
	col *= dot((_eye - normal) * length(distance_to_point), distance_to_point) * (light_intensity + (sin(TIME * lightFactor * flickerSpeed) + 1.) * 4.) * light_intensity;

	// horizontal light effect
	col *= pow(fract(vec3(1. - dot(normal, rayDir))), vec3(20. - candleWidth));

	return col;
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

float opSubtraction( float d1, float d2 ) {
    return max(-d1,d2);
}

float opUnion( float d1, float d2 ) {
    return min(d1,d2);
}

float opIntersection( float d1, float d2 ) {
    return max(d1,d2);
}

vec3 opElongate(vec3 p, vec3 h) {
	vec3 q = p - clamp(p, -h, h);
	return q;
}

vec3 translate(vec3 p, vec3 by) {
    return p - by;
}

float sphere(vec3 p, vec3 center, float radius) {
    return length(p - center) - radius;
}

float sdTorus( vec3 p, vec2 t ) {
  vec2 q = vec2(length(p.xz)-t.x,p.y);
  return length(q)-t.y;
}

float sdBox( vec3 p, vec3 b ) {
  vec3 q = abs(p) - b;
  return length(max(q,0.0)) + min(max(q.x,max(q.y,q.z)),0.0);
}

float sdCylinder( vec3 p, vec2 h )
{
    vec2 d = abs(vec2(length(p.xz),p.y)) - h;
    return min(max(d.x,d.y),0.0) + length(max(d,0.0));
}

float plane(vec3 p, vec3 normal, float dist) {
    return dot(p, normal) - dist;
}

float sdLantern(vec3 p, vec3 lanternPosition){
	p = rotationAt(p, lanternPosition);

	vec3 q = opElongate(p, Q);
	float sphere1 = sphere(q, P, mu);
	float box1 = sdBox(translate(q, vec3(0., 1.5, 0.)), vec3(1.));
	float box2 = sdBox(translate(q, vec3(0.,-1.5, 0.)), vec3(1.));

	float lanternInner = opSubtraction(box1, sphere1);
	lanternInner = opSubtraction(box2, lanternInner);

	float sphere2 = sphere(q, P, lambda);
	float box3 = sdBox(translate(q, vec3(0., 1.5, 0.)), vec3(1.));
	float box4 = sdBox(translate(q, vec3(0.,-1.5, 0.)), vec3(1.));

	float lanternOuter = opSubtraction(box3, sphere2);
	lanternOuter = opSubtraction(box4, lanternOuter);

	float box5 = sdBox(p, vec3(1.));

	float result = lanternInner;

	result = opSubtraction(sphere2, result);

	float cylinder = sdCylinder(translate(p, vec3(0., -1.09, 0.)), vec2(1.1, .1));

	result = opUnion(result, cylinder);

	return result;
}

float sdf(vec3 p) {
	float result;
	for (int i = 0; i < MAX_LANTERN_AMOUNT; i++) {
		vec2 lanternPos = lanternPositions[i];
		vec3 lanternPos3D = vec3(lanternPos.x, waterLevel + lanternYShift, lanternPos.y);
		vec3 movedP = translate(p, lanternPos3D);
		float waterHeightAtPos = calculateWaterHeight(lanternPos);
		movedP = translate(movedP, vec3(0., waterHeightAtPos * lanternHeightChangeAmount, 0.));
		float lantern = sdLantern(movedP, lanternPos3D);

		if (i == 0){
			result = lantern;
		}
		else{
			result = opUnion(result, lantern);
		}
	}

	return result;
	}

vec3 gradient(vec3 p) {
	const vec3 dx = vec3(GRADIENT_DT, 0.0, 0.0);
	const vec3 dy = vec3(0.0, GRADIENT_DT, 0.0);
	const vec3 dz = vec3(0.0, 0.0, GRADIENT_DT);

	return vec3( (sdf(p + dx) - sdf(p - dx))
				/ (2.0 * GRADIENT_DT),
				 (sdf(p + dy) - sdf(p - dy))
				/ (2.0 * GRADIENT_DT),
		 		 (sdf(p + dz) - sdf(p - dz))
				/ (2.0 * GRADIENT_DT)
	);
}

vec3 waterReflectionTrace(vec3 p, vec3 rayDirection) {
	float d;

	// step front-to-back over the ray
	for (int i = 0; i < MAX_STEPS; ++i) {

		d = sdf(p);
		if (d < EPSILON || d > BACKGROUND_DISTANCE) {
			break;
		}
		p = p + rayDirection * d;
	}

	if (d < EPSILON) {
		vec3 normal = normalize(gradient(p));

		return mix(shade(p, rayDirection, normal) * p.y * reflectionBlend, sky(rayDirection), 1. - reflectionAmount);
	} else {
		return sky(rayDirection);
	}
}

vec3 water(vec3 hitPos, Ray ray) {
	vec3 rayDirection = normalize(ray.dir);

	vec3 normal = calculateWaterNormal(hitPos, ray);

	vec3 reflectedRay = reflect(rayDirection, normal);

	// based on https://www.youtube.com/watch?v=PH9q0HNBjT4
	float fresnel = pow( 1. - dot(rayDirection, normal), 5.0);

	reflectedRay *= fresnel;

	reflectedRay = normalize(reflectedRay);

	return waterReflectionTrace(hitPos, reflectedRay) * waterColor;
}

vec3 background(Ray ray, vec3 waterHitPos, float t) {
	// intersect against ground plane

	if (t <= 0.0) { // intersection not in front? show background
		return sky(ray.dir);
	} else {
		return water(waterHitPos, ray);
	}
}

vec3 sphereTraceRay(Ray ray) {

	// step front-to-back over the ray

	vec3 p = ray.p;
	float d;

	for (int i = 0; i < MAX_STEPS; ++i) {

		d = sdf(p);
		if (d < EPSILON || d > BACKGROUND_DISTANCE) {
			break;
		}
		p = p + ray.dir * d;
	}

	float t = (waterLevel - ray.p.y) / (ray.dir.y);

	vec3 waterHitPos = ray.p + ray.dir * t;

	if (d < EPSILON) {
		vec3 normal = normalize(gradient(p));
		if ( length(_eye - p) < length(_eye - waterHitPos)){
			return shade(p, ray.dir, normal);
		}
		else {
			return mix(shade(p, ray.dir, normal), background(ray, waterHitPos, t), waterTransparency);
		}
	} else {
		return background(ray, waterHitPos, t);
	}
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

	COLOR = vec4(linear_to_sRGB(tonemap(sphereTraceRay(makeRay(xy)) * pow(2.0, exposure))), 1.0);
}
