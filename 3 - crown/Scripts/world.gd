@tool
extends Node3D

@export var transition_duration := 1.0

func _process(delta):
	$AgeController.diamond_material.set_shader_parameter("rotation", $Crown.rotation.y)

func _on_ui_age_value_changed(new_age : float) -> void:
	$AgeController.age = new_age

func _on_ui_crown_rotation_changed(value : float) -> void:
	$Crown.rotation.y = deg_to_rad(value)


func _on_ui_crown_rotation_enabled(value : bool) -> void:
	$Crown.rotation_enabled = value
	

func _on_ui_crown_rotation_speed_changed(value : float) -> void:
	$Crown.rotation_scale = value


func _on_ui_lights_enabled(enabled : bool) -> void:
	var tween = get_tree().create_tween()
	
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_IN_OUT)
	tween.set_parallel(true)
	
	var dir_light_1 = $"Directional Lights/DirectionalLight3D"
	var dir_light_2 = $"Directional Lights/DirectionalLight3D2"
	var dir_light_3 = $"Directional Lights/DirectionalLight3D3"
	
	var environment = $WorldEnvironment.environment
	
	if enabled:
		for light in $"Omni Lights".get_children():
			tween.tween_property(light, "light_energy", 0.0, transition_duration)	
		tween.tween_property(dir_light_1, "light_energy", 0.4, transition_duration)
		tween.tween_property(dir_light_2, "light_energy", 0.2, transition_duration)
		tween.tween_property(dir_light_3, "light_energy", 0.05, transition_duration)
		tween.tween_property(environment, "background_energy_multiplier", 1.0, transition_duration)
		
	else:
		for light in $"Omni Lights".get_children():
			tween.tween_property(light, "light_energy", 1.0, transition_duration)
		tween.tween_property(dir_light_1, "light_energy", 0.0, transition_duration)
		tween.tween_property(dir_light_2, "light_energy", 0.0, transition_duration)
		tween.tween_property(dir_light_3, "light_energy", 0.00, transition_duration)
		tween.tween_property(environment, "background_energy_multiplier", 0.0, transition_duration)
		
