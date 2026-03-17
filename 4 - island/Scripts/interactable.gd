extends StaticBody3D
class_name Interactable

# based on https://www.youtube.com/watch?v=An3uHrAoHRw

signal interacted(body)

@export var prompt_message = "Interact"

func get_prompt() -> String:
	var key_name = "E"
	
	return prompt_message + "\n[" + key_name + "]"


func interact(body):
	emit_signal("interacted", body)
