extends CharacterBody3D
class_name Bird

var settings : BirdSettings

var target_direction: Vector3
var time_until_change: float = 0.0

var start_offset

func _ready():
	randomize()
	
	pick_new_direction()

func _physics_process(delta):
	time_until_change -= delta
	if time_until_change <= 0:
		pick_new_direction()

	velocity = velocity.lerp(target_direction * settings.speed, settings.turn_speed * delta)
	
	look_at(global_position - velocity, Vector3.UP)
	
	move_and_slide()

func pick_new_direction():
	# Pick a random direction
	if position.distance_to(Vector3.ZERO) >= 50:
		target_direction = -position.normalized()
		_reset_direction_change_timer()
	else:
		var random_x = randf_range(-1, 1)
		var random_z = randf_range(-1, 1)
		var random_y = randf_range(-1, 1)
		
		target_direction = Vector3(random_x, random_y, random_z).normalized()
		_reset_direction_change_timer()


func _on_line_of_sight_body_entered(body : Node3D):
	if body is Player:
		var to_bird = (global_position - body.global_position).normalized()
		target_direction = to_bird
	elif body is Bird:
		target_direction = body.target_direction
	else:
		pick_new_direction()

	rotation.lerp(target_direction, settings.turn_speed)
	_reset_direction_change_timer()

func _reset_direction_change_timer() -> void:
	time_until_change = settings.change_direction_interval + randf()
	
