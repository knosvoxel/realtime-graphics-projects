@tool
extends MeshInstance3D

@export var cam : Camera3D

@export var light_1 : OmniLight3D
@export var light_2 : OmniLight3D

@export var rotation_speed = 10.0
@export var speed_add_amount = 0.0
@export var exposure = 2.0
@export var light_boost_amount = 20.0

var constellation_pos_1 : Vector3
var constellation_pos_2 : Vector3

var start_distance : float

var light_color : Color

var time := 0.0
var dist_to_sdf := 0.0

func _ready():
	constellation_pos_1 = get_surface_override_material(0).get_shader_parameter("pos_1")
	constellation_pos_2 = get_surface_override_material(0).get_shader_parameter("pos_2")
	start_distance = get_surface_override_material(0).get_shader_parameter("start_distance")
	
	light_color = light_1.light_color

func _process(delta):

	var dist_to_constellation_1 = cam.global_position.distance_to(constellation_pos_1)
	var dist_to_constellation_2 = cam.global_position.distance_to(constellation_pos_2)
	
	var dist_to_sdf
	if dist_to_constellation_1 < dist_to_constellation_2:
		dist_to_sdf = dist_to_constellation_1
	else:
		dist_to_sdf = dist_to_constellation_2;

	if dist_to_sdf <= start_distance:
		var dist_normalized = dist_to_sdf / start_distance
		
		light_1.light_energy = exposure + (1 - dist_normalized) * light_boost_amount
		light_2.light_energy = exposure + (1 - dist_normalized) * light_boost_amount
		
		light_1.light_color = light_color + (1 - dist_normalized) * 1.5 * Color.WHITE
		light_2.light_color = light_color + (1 - dist_normalized) * 1.5 * Color.WHITE
		
		time += delta * (rotation_speed + (1 - dist_normalized) * speed_add_amount)
	else:
		time += delta * rotation_speed
		
	get_surface_override_material(0).set_shader_parameter("constellation_time", time)
