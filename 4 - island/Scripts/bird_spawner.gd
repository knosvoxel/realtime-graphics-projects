extends Node3D

signal birds_spawned(birds)

@export var bird_scene : PackedScene

@export var bird_settings : BirdSettings

@export var spawn_radius : float
@export var spawn_count : int

var birds = []

func _enter_tree():
	_spawn_birds()


func _spawn_birds():
	for i in spawn_count:
		var new_bird = bird_scene.instantiate()
		add_child(new_bird)
		
		var rand_x = randf() - 0.5
		var rand_y = randf() - 0.5
		var rand_z = randf() - 0.5
		
		var pos_offset = Vector3(rand_x, rand_y, rand_z)
		
		var bird_pos = global_position + pos_offset * spawn_radius
		
		new_bird.global_position = bird_pos
		new_bird.settings = bird_settings
		new_bird.start_offset = pos_offset
		birds.append(new_bird)
		#new_bird.forward = pos_offset
		
	emit_signal("birds_spawned", birds)
