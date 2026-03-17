extends MeshInstance3D

var water = Color(1.0, 0.0, 0.0)
var magma = Color(0.0, 1.0, 0.0)
var rock = Color(0.0, 0.0, 1.0)
var air = Color(0.0, 0.0, 0.0)

var current_material : Color

var lerp_to_new_material := false
var lerp_duration := 1.0
var lerp_time_passed := 0.0

@export var magma_lights : Array[OmniLight3D]
@export var targeted_light_energy := 2.75


func _ready():
	current_material = air
	_change_material(water)

	for light in magma_lights:
		light.light_energy = 0.0


func _process(delta):
	if lerp_time_passed >= lerp_duration:
		lerp_time_passed = 0.0
		lerp_to_new_material = false
		
	if lerp_to_new_material:
		var distribution_texture : NoiseTexture2D = mesh.surface_get_material(0).get_shader_parameter("element_distribution_texture")
		var gradient : Gradient = distribution_texture.color_ramp
		
		var lerp_progress = lerp(0.0, 1.0, lerp_time_passed / lerp_duration)
		gradient.set_offset(1, lerp_progress)
		
		distribution_texture.color_ramp = gradient
		mesh.surface_get_material(0).set_shader_parameter("element_distribution_texture", distribution_texture)

		if current_material == magma:
			for light in magma_lights:
				light.light_energy = (lerp_time_passed / lerp_duration) * targeted_light_energy
		
		if current_material == rock:
			for light in magma_lights:
				light.light_energy = (1.0 - (lerp_time_passed / lerp_duration)) * targeted_light_energy

		lerp_time_passed += delta


func _change_material(new_material):
	var distribution_texture : NoiseTexture2D = mesh.surface_get_material(0).get_shader_parameter("element_distribution_texture")
	var gradient : Gradient = distribution_texture.color_ramp
	
	gradient.set_offset(0, 0.0)
	gradient.set_offset(1, 0.0)
	
	gradient.set_color(0, new_material)
	gradient.set_color(1, current_material)

	distribution_texture.color_ramp = gradient
	mesh.surface_get_material(0).set_shader_parameter("element_distribution_texture", distribution_texture)

	current_material = new_material
	lerp_to_new_material = true


func _on_static_body_3d_interacted(body):
	if body is Player && !lerp_to_new_material:
		match current_material:
			water: _change_material(magma)
			magma: _change_material(rock)
			rock: _change_material(air)
			_: _change_material(water)
