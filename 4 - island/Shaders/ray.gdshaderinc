uniform vec3 eye = vec3(0.0, 0.0, 0.0);
uniform float vFoV_degrees = 45.0;

const float focalLength = 2.0 / (2.0 * tan(radians(45.0 / 2.0)));
const vec3 _right = vec3(1.0, 0.0, 0.0);
const vec3 _up = vec3(0.0, 1.0, 0.0);
const vec3 _forward = vec3(0.0, 0.0, -1.0) * focalLength;

struct Ray {
    vec3 p;
    vec3 dir;
};

Ray makeRay(vec2 xy) {    
    Ray ray;
    ray.p = eye;
    ray.dir = _forward + xy.x * _right + xy.y * _up;
    return ray;
}
