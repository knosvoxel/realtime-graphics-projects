extends Node3D

var mouse_hidden := true

var in_menu := true

func _unhandled_input(event):
	if in_menu: return
	if event.is_action_pressed("ui_cancel"):
		if mouse_hidden:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			mouse_hidden = false
		else:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			mouse_hidden = true


func _on_start_menu_start():
	in_menu = false
