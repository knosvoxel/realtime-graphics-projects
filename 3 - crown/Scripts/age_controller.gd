@tool
extends Node3D

@export_range(0.0, 1.0, 0.01) var age := 0.0:
	set(value):
		age = value
		_set_age_in_mats()
		
@export var diamond_material : Material
@export var marble_material : Material
@export var silver_material : Material
@export var silver2_material : Material

func _ready():
	age = 0.0
	_set_age_in_mats() 

func _set_age_in_mats():
	# vertex displacement
	if !diamond_material ||!marble_material || !silver_material || !silver2_material:
		return
	
	diamond_material.set_shader_parameter("noise_scale", age / 10.)
	marble_material.set_shader_parameter("noise_scale", age / 10.)
	silver_material.set_shader_parameter("noise_scale", age / 10.)
	silver2_material.set_shader_parameter("noise_scale", age / 10.)
	
