extends Node3D

# rock gate
@onready var gate = $"../Rock Gate"
var gate_lowered_pos : Vector3
var gate_lifted_pos : Vector3
var gate_open := true
var gate_transition_in_progress := false
@export var gate_lift_duration := 1.0
var gate_lift_time_passed := 0.0

# lift/ lower crystals
@export var crystals_to_move : Array[Node3D]
var crystal_lowered_positions : Array[Vector3]
var crystal_lifted_positions : Array[Vector3]
var temp_lifted_positions : Array[Vector3]
var crystal_random_offset : Array[float]
@export var move_distance := 5.0
var crystals_in_hover := false
var crystal_transition_in_progress := false
@export var crystal_lift_duration := 1.0
var crystal_lift_time_passed := 0.0

# lights
var lights_on := true
var light_transition_in_progress := false
@export var light_lerp_duration := 1.0
var light_lerp_time_passed := 0.0
var light_energy = 6.855

# light color variables
@export var light_color_1 : Color
@export var light_color_2 : Color
@export var light_color_3 : Color
var current_color : Color
var color_to_lerp_to : Color
var color_transition_in_progress := false
@export var color_lerp_duration := 1.0
var color_lerp_time_passed := 0.0

# time
var time :=  0.0


func  _ready():
	gate_lowered_pos = gate.global_position
	gate_lifted_pos = gate_lowered_pos + Vector3(0.0, 15.0, 0.0)
	
	for crystal in crystals_to_move:
		# original crystal positions
		crystal_lowered_positions.append(crystal.global_position) 
		
		# beginning lifted positions after lerp
		crystal_lifted_positions.append(crystal.global_position + Vector3(0.0, move_distance, 0.0))
		
		# random offsets for varied movement
		crystal_random_offset.append(randf())
		
		# temp array initally just a duplicate to give it the correct length
		temp_lifted_positions = crystal_lifted_positions.duplicate()
	
	current_color = light_color_1
	color_to_lerp_to = light_color_2


func  _process(delta):
	# rock gate
	if gate_lift_time_passed >= gate_lift_duration:
		gate_lift_time_passed = 0.0
		gate_transition_in_progress = false
		gate_open = !gate_open

	if gate_transition_in_progress:
		var lift_progress = lerp(0.0, 1.0, gate_lift_time_passed / gate_lift_duration)
		if gate_open:
			gate.global_position = lerp(gate_lowered_pos, gate_lifted_pos, lift_progress)
		else:
			gate.global_position = lerp(gate_lifted_pos, gate_lowered_pos, lift_progress)
		gate_lift_time_passed += delta
	
	# move crystals
	if crystals_in_hover:
		var crystal_pos_step = 0.0
		for crystal in crystals_to_move:
			var crystal_offet = crystal_random_offset[crystal_pos_step]
			crystal.global_position.y += sin((time + crystal_offet * 2.0) * 1.5) * 0.001
			crystal_pos_step += 1.0
			
			crystal.rotate_y(delta * 0.05)
	
	if crystal_lift_time_passed	 >= crystal_lift_duration:
		crystal_lift_time_passed = 0.0
		crystal_transition_in_progress = false
		crystals_in_hover = ! crystals_in_hover
	
	if crystal_transition_in_progress:
		var lerp_progress = lerp(0.0, 1.0, crystal_lift_time_passed / crystal_lift_duration)
		if not crystals_in_hover:
			var crystal_pos_step = 0.0
			for crystal in crystals_to_move:
				var crystal_pos = crystal_lowered_positions[crystal_pos_step]
				var crystal_pos_lifted = crystal_lifted_positions[crystal_pos_step]
				crystal.global_position = lerp(crystal_pos, crystal_pos_lifted, lerp_progress)
				crystal_pos_step += 1
		else:
			var crystal_pos_step = 0.0
			for crystal in crystals_to_move:
				var crystal_pos = crystal_lowered_positions[crystal_pos_step]
				var crystal_pos_lifted = temp_lifted_positions[crystal_pos_step]
				crystal.global_position = lerp(crystal_pos_lifted, crystal_pos, lerp_progress)
				crystal_pos_step += 1
		crystal_lift_time_passed += delta
		
	# cave lights
	if light_lerp_time_passed >= light_lerp_duration:
		light_lerp_time_passed = 0.0
		light_transition_in_progress = false
		lights_on = !lights_on	
	
	if light_transition_in_progress:
		var lerp_progress = lerp(0.0, 1.0, light_lerp_time_passed / light_lerp_duration)
		if lights_on:
			for light : OmniLight3D in $"../Lights".get_children():
				light.light_energy = lerp(light_energy, 0.0, lerp_progress)
		else:
			for light : OmniLight3D in $"../Lights".get_children():
				light.light_energy = lerp(0.0, light_energy, lerp_progress)
		light_lerp_time_passed += delta
	
	# light colors
	if color_lerp_time_passed >= color_lerp_duration:
		color_lerp_time_passed = 0.0
		color_transition_in_progress = false
		current_color = color_to_lerp_to
	
	if color_transition_in_progress:
		var lerp_progress = lerp(0.0, 1.0, color_lerp_time_passed / color_lerp_duration)
		for light : OmniLight3D in $"../Lights".get_children():
			light.light_color = lerp(current_color, color_to_lerp_to, lerp_progress)
		color_lerp_time_passed += delta
	
	time += delta
	
# Open/ Close gate
func _on_button_1_interacted(body):
	if not gate_transition_in_progress:
		gate_transition_in_progress = true

# Lift/ Lower crystals
func _on_button_2_interacted(body):
	if not crystal_transition_in_progress:
		crystal_transition_in_progress = true
		
		if crystals_in_hover:
			var crystal_pos_step = 0.0
			for crystal in crystals_to_move:
				temp_lifted_positions[crystal_pos_step] = crystal.global_position
				crystal_pos_step += 1

# Enable/ Disable lights
func _on_button_3_interacted(body):
	if not light_transition_in_progress:
		light_transition_in_progress = true

# Change light color
func _on_button_4_interacted(body):
	if not color_transition_in_progress:
		match current_color:
			light_color_1: color_to_lerp_to = light_color_2
			light_color_2: color_to_lerp_to = light_color_3
			_: color_to_lerp_to = light_color_1
		color_transition_in_progress = true
