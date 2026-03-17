extends StaticBody3D
class_name SignText

@export var text = ""
@export var text_2 = ""

func get_text() -> String:
	return text + "\n" + text_2
