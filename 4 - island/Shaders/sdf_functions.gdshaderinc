// sdf shapes and transforms

float sphere(vec3 p, vec3 center, float radius) {
	return length(p - center) - radius;
}

float plane(vec3 p, vec3 normal, float dist) {
	return dot(p, normal) - dist;
}

// SDF primitives and operations from
//
// Inigo Quilez: Computer Graphcis, Mathematics, Shaders, Fractals, Demoscene and
// More – Articles -- Distance Functions
// https://iquilezles.org/articles/distfunctions/
// retrieved 2023-11-12 under the [MIT license](https://opensource.org/licenses/MIT)
// more retrieved 2023-12-03 under the same conditions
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

float sdBox( vec3 p, vec3 b ) {
  vec3 q = abs(p) - b;
  return length(max(q,0.0)) + min(max(q.x,max(q.y,q.z)),0.0);
}

float sdTorus( vec3 p, vec2 t ) {
  vec2 q = vec2(length(p.xz)-t.x,p.y);
  return length(q)-t.y;
}

float sdCappedCylinder( vec3 p, float h, float r ) {
  vec2 d = abs(vec2(length(p.xz),p.y)) - vec2(r,h);
  return min(max(d.x,d.y),0.0) + length(max(d,0.0));
}

// CSG operations

float opUnion( float d1, float d2 ) {
	return min(d1,d2);
}

float opIntersection( float d1, float d2 ) {
	return max(d1,d2);
}

float opSubtraction( float d1, float d2 ) {
	return max(-d1,d2);
}

float sdRoundCone( vec3 p, float r1, float r2, float h )
{
  // sampling independent computations (only depend on shape)
  float b = (r1-r2)/h;
  float a = sqrt(1.0-b*b);

  // sampling dependant computations
  vec2 q = vec2( length(p.xz), p.y );
  float k = dot(q,vec2(-b,a));
  if( k<0.0 ) return length(q) - r1;
  if( k>a*h ) return length(q-vec2(0.0,h)) - r2;
  return dot(q, vec2(a,b) ) - r1;
}

// smooth-CSG operations

float opSmoothUnion( float d1, float d2, float k ) {
    float h = clamp( 0.5 + 0.5*(d2-d1)/k, 0.0, 1.0 );
    return mix( d2, d1, h ) - k*h*(1.0-h);
}

float opSmoothIntersection( float d1, float d2, float k ) {
    float h = clamp( 0.5 - 0.5*(d2-d1)/k, 0.0, 1.0 );
    return mix( d2, d1, h ) + k*h*(1.0-h);
}

float opSmoothSubtraction( float d1, float d2, float k ) {
    float h = clamp( 0.5 - 0.5*(d2+d1)/k, 0.0, 1.0 );
    return mix( d2, -d1, h ) + k*h*(1.0-h);
}

// special operations

/* unfortunately, GLSL does not have function pointers nor functionals:

float opRound( in sdf3d primitive, float rad ) {
    return primitive(p) - rad
}

float opOnion( in float sdf, in float thickness ) {
    return abs(sdf)-thickness;
}

float opScale( in vec3 p, in float s, in sdf3d primitive ) {
    return primitive(p/s)*s;
}
*/

float roundedBox( vec3 p, vec3 b, float rad) {
   return sdBox(p, b) - rad;
}

float onionSphere(vec3 p, vec3 center, float radius, float thickness) {
	return abs(length(p - center) - radius) - thickness;
}

float onionSphere2(vec3 p, vec3 center, float radius, float thickness) {
	return abs(abs(length(p - center) - radius) - thickness * 2.0) - thickness;
}

float onionSphere3(vec3 p, vec3 center, float radius, float thickness) {
	return abs(abs(abs(length(p - center) - radius) - thickness * 4.0) - thickness * 2.0) - thickness;
}

float repeatedSphere(vec3 p, vec3 center, float radius, vec3 spacing) {
    vec3 q = p - spacing * round(p/spacing);
    return length(q - center) - radius;
}

// end of SDF primitives and operations based on Inigo Quilez' code

vec3 translate(vec3 p, vec3 by) {
	return p - by;
}

vec3 rotateX(vec3 p, float byRadians) {
	// matrix multiplication by hand
	return vec3(p.x,
		        p.y * cos(byRadians) - p.z * sin(byRadians),
				p.y * sin(byRadians) + p.z * cos(byRadians));
}
vec3 rotateY(vec3 p, float byRadians) {
	// matrix multiplication by hand
	return vec3(p.x * cos(byRadians) - p.z * sin(byRadians),
				p.y,
				p.x * sin(byRadians) + p.z * cos(byRadians));
}
vec3 rotateZ(vec3 p, float byRadians) {
	// matrix multiplication by hand
	return vec3(p.x * cos(byRadians) - p.y * sin(byRadians),
				p.x * sin(byRadians) + p.y * cos(byRadians),
				p.z);
}