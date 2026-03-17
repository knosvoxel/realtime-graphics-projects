shader_type canvas_item;

uniform sampler2D screen_texture : hint_screen_texture, filter_nearest;
uniform float pixel_size : hint_range(0.0, 1000.0, 0.1) = 1.0;

void fragment() {
	vec2 uv = SCREEN_UV;

	ivec2 viewport_size = textureSize(screen_texture, 0);
	float ratio = float(viewport_size.y) / float(viewport_size.x);

	uv -= mod(uv, vec2(1.0 / pixel_size, 1.0 / pixel_size / ratio));

	COLOR = texture(screen_texture, uv);
}