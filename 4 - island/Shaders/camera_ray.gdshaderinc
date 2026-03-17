struct Ray {
	vec3 p;
	vec3 dir;
};

// Ray calculation based on https://github.com/goosegarden/godot_sdf_integration
Ray makeCameraRay(mat4 camera_matrix, mat4 projection_matrix, vec2 xy){
	Ray ray;
	ray.p = camera_matrix[3].xyz;
	ray.dir = (camera_matrix * normalize(vec4(vec3(xy, -projection_matrix[0][0] * 0.5), 0.0))).xyz;
	return ray;
}