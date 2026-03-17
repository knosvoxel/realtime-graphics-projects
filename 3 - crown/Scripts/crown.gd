@tool
extends Node3D

@export_category("Subdivisions")
@export_range(0, 5) var subdivision_level := 0:
	set(value):
		subdivision_level = value
		_draw_crown()
		
@export_category("Tips")
@export_range(4, 12) var tip_amount := 0:
	set(value):
		tip_amount = value
		_draw_crown()

@export var rotation_amount := 0.0:
	set(value):
		rotation_amount = value
		_draw_crown()

@export_category("Gems")
@export_range(4, 24) var bigger_gem_amount := 4:
	set(value):
		bigger_gem_amount = value
		_draw_crown()

@export var bigger_gem_segments := 8:
	set(value):
		bigger_gem_segments = value
		_draw_crown()

@export_range(4, 48) var smaller_gem_amount := 4:
	set(value):
		smaller_gem_amount = value
		_draw_crown()
		
@export var smaller_gem_segments := 8:
	set(value):
		smaller_gem_segments = value
		_draw_crown()

@export_category("Scenes & Nodes")
@export var tip_mesh : PackedScene
@export var tips : Node3D

@export var gem_mesh : PackedScene
@export var bigger_gems : Node3D
@export var smaller_gems : Node3D

@export_category("Materials")
@export var diamond_material : Material

@export var rotation_enabled := false
@export var rotation_scale := 1.0
var passed_time := 0.0

func _ready():
	_draw_crown()

func _process(delta: float) -> void:
	if rotation_enabled:
		rotation.y += delta * (rotation_scale / 40.);
		rotation.y = fmod(rotation.y, TAU)

func _draw_crown():
	_place_tips()
	_place_bigger_gems()
	_place_smaller_gems()
	_assign_subdivision_level()

func _place_tips():
	if !tips:
		return
		
	for child in tips.get_children():
		tips.remove_child(child)
		child.queue_free()
		
	var basis = Vector3(1.0, 0.0, 0.0)
	
	for tip in tip_amount:
		var theta := TAU * tip  / tip_amount
		
		var tip_pos = basis.rotated(Vector3(0.0, 1.0, 0.0), theta)
		tip_pos *= 0.975
		tip_pos.y = 0.3
		
		var new_tip = tip_mesh.instantiate()
		
		new_tip.position = tip_pos
		new_tip.rotation = Vector3(0.0, theta, rotation_amount)
		
		new_tip.get_node("Sphere").subdivision_levels = subdivision_level
		new_tip.get_node("Cone").num_segments = 4 * (subdivision_level + 1)

		tips.add_child(new_tip)

func _place_bigger_gems():
	if !bigger_gems:
		return
		
	for child in bigger_gems.get_children():
		bigger_gems.remove_child(child)
		child.queue_free()		
		
	var basis = Vector3(1.0, 0.0, 0.0)
	
	for gem in bigger_gem_amount:
		var theta := TAU * gem  / bigger_gem_amount
		
		var gem_pos = basis.rotated(Vector3(0.0, 1.0, 0.0), theta)
		gem_pos.y = 0.15

		var new_gem = gem_mesh.instantiate()
		
		new_gem.position = gem_pos
		new_gem.scale = Vector3(0.075, 0.05, 0.13)
		new_gem.rotation = Vector3(0.0, theta, deg_to_rad(90))
		
		new_gem.num_segments = bigger_gem_segments
		
		new_gem.set_surface_override_material(0, diamond_material)
		
		bigger_gems.add_child(new_gem)
		
func _place_smaller_gems():
	if !smaller_gems:
		return
		
	for child in smaller_gems.get_children():
		smaller_gems.remove_child(child)
		child.queue_free()
		
	var basis = Vector3(1.0, 0.0, 0.0)
	
	for gem in smaller_gem_amount:
		var theta := TAU * gem  / smaller_gem_amount
		
		var gem_pos = basis.rotated(Vector3(0.0, 1.0, 0.0), theta)
		gem_pos.y = -0.025

		var new_gem = gem_mesh.instantiate()
		
		new_gem.position = gem_pos
		new_gem.scale = Vector3(0.05, 0.05, 0.05)
		new_gem.rotation = Vector3(0.0, theta, deg_to_rad(90))
		
		new_gem.num_segments = smaller_gem_segments
		
		new_gem.set_surface_override_material(0, diamond_material)

		smaller_gems.add_child(new_gem)
	
func _assign_subdivision_level():
	if !has_node("Metal Part"):
		return
	
	var segments_subdivided = 8 * (subdivision_level + 1)
	
	$"Metal Part/cylinder".num_segments = segments_subdivided
	$"Metal Part/cylinder2".num_segments = segments_subdivided

	var radial_segments_subdivided = 8 * (subdivision_level + 1)
	var tubular_segments_subdivided = 4 * (subdivision_level + 1)

	$"Metal Part/Torus".radial_segments = radial_segments_subdivided
	$"Metal Part/Torus".tubular_segments = tubular_segments_subdivided
	$"Metal Part/Torus2".radial_segments = radial_segments_subdivided
	$"Metal Part/Torus2".tubular_segments = tubular_segments_subdivided
	$"Metal Part/Torus3".radial_segments = radial_segments_subdivided
	$"Metal Part/Torus3".tubular_segments = tubular_segments_subdivided
	$"Metal Part/Torus4".radial_segments = radial_segments_subdivided
	$"Metal Part/Torus4".tubular_segments = tubular_segments_subdivided
	$"Metal Part/Torus5".radial_segments = radial_segments_subdivided
	$"Metal Part/Torus5".tubular_segments = tubular_segments_subdivided
