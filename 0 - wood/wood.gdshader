shader_type canvas_item;

uniform float age : hint_range(1.0, 100.0,1.0);
uniform float snarl : hint_range(0.0, 5.0, 0.1) = 1.0;

uniform bool enable_boards = true;
uniform bool enable_board_offset = true;
uniform float board_length : hint_range(0, 2048.0, 1.0) = 256.0;
uniform float board_width : hint_range(0, 2048.0, 1.0) = 128.0;

uniform vec3 board_edge_color : source_color = vec3(0.35, 0.25, 0.18);
uniform float board_edge_width : hint_range(0.0, 8.0, 0.01) = 1;

uniform sampler2D wood_noise_texture : filter_linear, repeat_disable;
uniform sampler2D wood_knot_texture : filter_linear, repeat_disable;
uniform sampler2D wood_gradient;

uniform bool enable_board_color_override = false;
uniform vec3 board_color_override : source_color = vec3(1.0, 1.0, 1.0);

vec3 woodColor(vec2 uv){
	// WRINKLE TEXTURE
	vec3 wood_color = texture(wood_noise_texture, uv).xyz;

	// AGE RINGS / COLOR
	vec2 age_uv = uv;
	age_uv.y = mod(uv * (age - 1.0), 1.0).y;

	float angle = 90.0 * PI / 180.0;

	mat2 m = 	mat2(vec2(  cos(angle), sin(angle)),
					vec2( -sin(angle), cos(angle)));
	age_uv = age_uv * m;

	age_uv.x = age_uv.x + wood_color.r * snarl;
	age_uv = fract(age_uv);

	vec3 wood_gradient_color = texture(wood_gradient, age_uv * texture(wood_knot_texture, age_uv).xy).xyz;

	return wood_gradient_color;
}

void fragment() {
	vec3 color;
	vec2 uv;

	if(enable_boards == true){
		uv = FRAGCOORD.xy / vec2(board_length, board_width) / 2.0;				// board uv using FRAGCOORD
		//uv = UV.xy / (vec2(board_length / 16.0, board_width / 9.0) / 32.0);			// board uv using UV

		if(enable_board_offset == true){
			uv.x += step(1.0, mod(uv.y, 2.0)) * 0.5;
		}

		uv = fract(uv);

		color = woodColor(uv);

		float actual_edge_length = board_edge_width / board_length;
		float actual_edge_width = board_edge_width / board_width;

		if(uv.x <= actual_edge_length || uv.y >= 1.0 - actual_edge_width)
		{
			COLOR = vec4((color + board_edge_color) / 2.0, 1.0);
		}

		else if(uv.x >= 1.0 - actual_edge_length || uv.y <= actual_edge_width){
			COLOR = vec4((color + board_edge_color) * 1.2, 1.0);
		}
		else{
			COLOR = vec4(color, 1.0);
		}
	}

	else {
		uv = UV;
		uv.x = uv.x / board_length * 128.0;

		color = woodColor(uv);

		COLOR = vec4(color, 1.0);
	}

	if(enable_board_color_override){
		COLOR = (COLOR + vec4(board_color_override, 1.0)) / 2.0;
	}
}
