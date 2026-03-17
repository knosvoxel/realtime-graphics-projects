extends Node3D

# Constellation Teleport
@export var teleportation_area_1 : Area3D
@export var teleportation_area_2 : Area3D

# Crystal Cave Teleport
@export var area_3_target : Node3D
@export var area_4_target : Node3D
@export var area_5_target : Node3D
@export var area_6_target : Node3D

var cooldown := 0.0

func _process(delta):
	if cooldown >= 0.0:
		cooldown -= delta
		

func _on_teleport_area_body_entered(body):
	if body is Player && cooldown <= 0.0:
		body.global_position = teleportation_area_2.global_position
		cooldown = 1.0


func _on_teleport_area_2_body_entered(body):
	if body is Player && cooldown <= 0.0:
		body.global_position = teleportation_area_1.global_position
		cooldown = 1.0


func _on_teleport_area_3_body_entered(body):
	if body is Player && cooldown <= 0.0:
		body.global_position = area_3_target.global_position
		cooldown = 1.0


func _on_teleport_area_4_body_entered(body):
	if body is Player && cooldown <= 0.0:
		body.global_position = area_4_target.global_position
		cooldown = 1.0


func _on_teleport_area_5_body_entered(body):
	if body is Player && cooldown <= 0.0:
		body.global_position = area_5_target.global_position
		cooldown = 1.0


func _on_teleport_area_6_body_entered(body):
	if body is Player && cooldown <= 0.0:
		body.global_position = area_6_target.global_position
		cooldown = 1.0
