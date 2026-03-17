// generally useful functions

// tone mapper
uniform float L_white : hint_range(0.0, 10.0) = 1.0;
uniform float exposure : hint_range(-10.0, 10.0) = 0.0;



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

vec3 tonemap(vec3 v) {
    float L = dot(vec3(0.2126, 0.7152, 0.0722), v);
    return v * (1.0 + L / (L_white * L_white) ) / (1.0 + L);
}
