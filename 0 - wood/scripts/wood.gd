extends Control

signal board_length_changed_slider(value)
signal board_width_changed_slider(value)


func _on_age_slider_value_changed(value):
	$Panel.material.set_shader_parameter("age", value)


func _on_snarl_slider_value_changed(value):
	$Panel.material.set_shader_parameter("snarl", value)


func _on_enable_boards_toggled(toggled_on):
	$Panel.material.set_shader_parameter("enable_boards", toggled_on)


func _on_enable_board_offset_toggled(toggled_on):
	$Panel.material.set_shader_parameter("enable_board_offset", toggled_on)


func _on_board_length_slider_value_changed(value):
	$Panel.material.set_shader_parameter("board_length", value)
	emit_signal("board_length_changed_slider", value)


func _on_board_width_slider_value_changed(value):
	$Panel.material.set_shader_parameter("board_width", value)
	emit_signal("board_width_changed_slider", value)


func _on_board_edge_color_color_changed(color):
	$Panel.material.set_shader_parameter("board_edge_color", color)


func _on_board_edge_width_value_changed(value):
	$Panel.material.set_shader_parameter("board_edge_width", value)


func _on_enable_board_color_override_toggled(toggled_on):
	$Panel.material.set_shader_parameter("enable_board_color_override", toggled_on)


func _on_board_color_override_color_changed(color):
	$Panel.material.set_shader_parameter("board_color_override", color)
