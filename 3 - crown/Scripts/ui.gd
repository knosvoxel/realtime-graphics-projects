extends Control

signal age_value_changed(new_age : float)
signal lights_enabled(value : bool)
signal crown_rotation_enabled(value : bool)
signal crown_rotation_speed_changed(value : float)
signal crown_rotation_changed(value : bool)

func _on_age_slider_value_changed(value : float) -> void:
	emit_signal("age_value_changed", value)


func _on_lights_enabled_checkbox_toggled(toggled_on : bool) -> void:
	emit_signal("lights_enabled", toggled_on)


func _on_crown_rotation_enabled_checkbox_toggled(toggled_on : bool) -> void:
	if toggled_on:
		$"Settings/VBoxContainer/Settings/GridContainer/Crown Rotation Speed".visible = true
		$Settings/VBoxContainer/Settings/GridContainer/CrownRotationSpeedSlider.visible = true
		$"Settings/VBoxContainer/Settings/GridContainer/Crown Rotation".visible = false
		$Settings/VBoxContainer/Settings/GridContainer/CrownRotationSlider.visible = false
	else:
		$"Settings/VBoxContainer/Settings/GridContainer/Crown Rotation Speed".visible = false
		$Settings/VBoxContainer/Settings/GridContainer/CrownRotationSpeedSlider.visible = false
		$"Settings/VBoxContainer/Settings/GridContainer/Crown Rotation".visible = true
		$Settings/VBoxContainer/Settings/GridContainer/CrownRotationSlider.visible = true
		
	emit_signal("crown_rotation_enabled", toggled_on)

func _on_crown_rotation_speed_slider_value_changed(value : float) -> void:
	emit_signal("crown_rotation_speed_changed", value)

func _on_crown_rotation_slider_value_changed(value : float) -> void:
	emit_signal("crown_rotation_changed", value)
