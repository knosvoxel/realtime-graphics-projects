@tool
extends MeshInstance3D

@export var update_mesh := true:
	set(value):
		_redraw_bird()

var st: SurfaceTool

func tri(v1: Vector3, v2: Vector3, v3: Vector3) -> void:
	st.add_vertex(v1)
	st.add_vertex(v2)
	st.add_vertex(v3)

func _redraw_bird():
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	
	var beak_vertex = Vector3(.75, 0.15, 0.0)
	var head_vertex = Vector3(0.5, 0.4, 0.0)
	var center_lower_vertex = Vector3(0.0, 0.0, 0.0)
	var center_upper_vertex = Vector3(0.0, 0.5, 0.0)
	var tail_lower_vertex = Vector3(-0.5, 0.0, 0.0)
	var tail_upper_vertex = Vector3(-1.5, 0.4, 0.0)
	
	tri(beak_vertex, head_vertex, center_lower_vertex)
	tri(head_vertex, center_upper_vertex, center_lower_vertex)
	tri(center_upper_vertex, tail_lower_vertex, center_lower_vertex)
	tri(center_upper_vertex, tail_upper_vertex, tail_lower_vertex)
	
	var wing_center_front = Vector3(0.25, 0.25, 0.0)
	var wing_center_back = Vector3(-0.25, 0.25, 0.0)
	
	var wing_left_center = Vector3(0.25, 0.25, -0.25)
	var wing_left_outer = Vector3(0.0, 0.25, -1.5)
	
	var wing_right_center = Vector3(0.25, 0.25, 0.25)
	var wing_right_outer = Vector3(0.0, 0.25, 1.5)
	
	tri(wing_center_front, wing_center_back, wing_left_center)
	tri(wing_left_center, wing_center_back, wing_left_outer)
	
	tri(wing_center_back, wing_center_front, wing_right_center)
	tri(wing_center_back, wing_right_center, wing_right_outer)
	
	var back_wing_front = Vector3(-1.0, 0.4, 0.0)
	var back_wing_back = Vector3(-1.9, 0.4, 0.0)
	
	var back_wing_left = Vector3(-1.8, 0.4, -0.35)
	var back_wing_right = Vector3(-1.8, 0.4, 0.35)
	
	tri(back_wing_front, back_wing_back, back_wing_left)
	tri(back_wing_back, back_wing_front, back_wing_right)
	
	# Finalize mesh
	st.generate_normals()
	var new_mesh = st.commit()
	mesh = new_mesh
	
func _ready():
	_redraw_bird()
