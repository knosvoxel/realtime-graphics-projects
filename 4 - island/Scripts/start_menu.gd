extends Control

signal Start

@onready var player : Player = %Player

func _on_quit_button_pressed():
	get_tree().quit()


func _on_start_button_pressed():
	visible = false
	
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	
	player.get_node("Camera3D").current = true
	
	emit_signal("Start")
