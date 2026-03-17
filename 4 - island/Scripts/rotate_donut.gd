@tool
extends MeshInstance3D

@export var time_scale := 0.1

func _process(delta):
	rotation.x = fmod(rotation.x + delta * time_scale, TAU)
