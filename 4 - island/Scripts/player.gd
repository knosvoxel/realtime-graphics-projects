extends CharacterBody3D
class_name Player

@export_category("Player Settings")
@export var speed := 5.0

@export var rotation_speed = 12.0

@export_category("Camera")
@export var mouse_sensitivity = 0.002

@onready var camera : Camera3D = $Camera3D

const gravity := 9.81

var start_pos : Vector3

var in_game := false


func _ready():
	start_pos = position


func _physics_process(delta : float) -> void:
	if !in_game: return
	if not is_on_floor():
		velocity.y -= gravity * delta
		if position.y <= 0.0:
			position = start_pos
	
	get_move_input(delta)
	
	move_and_slide()


func _unhandled_input(event):
	if event is InputEventMouseMotion && Input.mouse_mode == Input.MOUSE_MODE_CAPTURED && in_game:
		rotate_y(-event.relative.x * mouse_sensitivity)
		camera.rotate_x(-event.relative.y * mouse_sensitivity)
		camera.rotation.x = clampf(camera.rotation.x, -deg_to_rad(70), deg_to_rad(70))


func get_move_input(delta : float) -> void:
	var input = Input.get_vector("move_left", "move_right", "move_forward", "move_backwards")
	var movement_dir  = transform.basis * Vector3(input.x, 0, input.y)
	velocity.x = movement_dir.x * speed
	velocity.z = movement_dir.z * speed


func _on_start_menu_start():
	in_game = true
	$Crosshair.visible = true
