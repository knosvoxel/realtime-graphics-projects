@tool
extends MeshInstance3D

@export_range(0.1, 5.0) var frame_width := 2.0:
	set(value):
		frame_width = value
		redraw_frame()

@export_range(0.1, 5.0) var frame_height := 2.0:
	set(value):
		frame_height = value
		redraw_frame()

@export_range(0.05, 1.0) var border_width := 0.2:
	set(value):
		border_width = value
		redraw_frame()

@export_range(0.05, 1.0) var border_depth := 0.1:
	set(value):
		border_depth = value
		redraw_frame()

@export_range(1, 32) var segments_x := 3:
	set(value):
		segments_x = value
		redraw_frame()

@export_range(1, 32) var segments_y := 3:
	set(value):
		segments_y = value
		redraw_frame()

var st: SurfaceTool

func create_segmented_quad(v1, v2, v3, v4, seg_count, flip_normal = false):
	for i in range(seg_count):
		var t1 = float(i) / seg_count
		var t2 = float(i + 1) / seg_count

		var p1 = v1.lerp(v2, t1)
		var p2 = v1.lerp(v2, t2)
		var p3 = v4.lerp(v3, t1)
		var p4 = v4.lerp(v3, t2)

		tri(p1, p2, p3, flip_normal)
		tri(p2, p4, p3, flip_normal)

func tri(v1: Vector3, v2: Vector3, v3: Vector3, flip_normal: bool = false) -> void:
	st.add_vertex(v1)
	st.add_vertex(v2)
	st.add_vertex(v3)

func redraw_frame():
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)

	var half_w = frame_width * 0.5
	var half_h = frame_height * 0.5
	var half_d = border_depth * 0.5
	
	var inner_half_w = half_w - border_width
	var inner_half_h = half_h - border_width
	
	# Outer and inner corners (front face at Z+)
	var outer_front = [
		Vector3(-half_w, half_h, half_d), Vector3(half_w, half_h, half_d),
		Vector3(half_w, -half_h, half_d), Vector3(-half_w, -half_h, half_d)
	]

	var inner_front = [
		Vector3(-inner_half_w, inner_half_h, half_d), Vector3(inner_half_w, inner_half_h, half_d),
		Vector3(inner_half_w, -inner_half_h, half_d), Vector3(-inner_half_w, -inner_half_h, half_d)
	]

	# Outer and inner corners (back face at -z)
	var outer_back = [
		Vector3(-half_w, half_h, -half_d), Vector3(half_w, half_h, -half_d),
		Vector3(half_w, -half_h, -half_d), Vector3(-half_w, -half_h, -half_d)
	]

	var inner_back = [
		Vector3(-inner_half_w, inner_half_h, -half_d), Vector3(inner_half_w, inner_half_h, -half_d),
		Vector3(inner_half_w, -inner_half_h, -half_d), Vector3(-inner_half_w, -inner_half_h, -half_d)
	]

	# Front face (top, right, bottom, left borders)
	create_segmented_quad(outer_front[0], outer_front[1], inner_front[1], inner_front[0], segments_x) # Top
	create_segmented_quad(outer_front[1], outer_front[2], inner_front[2], inner_front[1], segments_y) # Right
	create_segmented_quad(outer_front[2], outer_front[3], inner_front[3], inner_front[2], segments_x, true) # Bottom
	create_segmented_quad(outer_front[3], outer_front[0], inner_front[0], inner_front[3], segments_y, true) # Left

	# Back face (top, right, bottom, left borders)
	create_segmented_quad(outer_back[1], outer_back[0], inner_back[0], inner_back[1], segments_x, true) # Top
	create_segmented_quad(outer_back[2], outer_back[1], inner_back[1], inner_back[2], segments_y, true) # Right
	create_segmented_quad(outer_back[3], outer_back[2], inner_back[2], inner_back[3], segments_x) # Bottom
	create_segmented_quad(outer_back[0], outer_back[3], inner_back[3], inner_back[0], segments_y) # Left

	# Connect front and back faces (depth sides)
	for i in range(4):
		var next = (i + 1) % 4
		create_segmented_quad(outer_front[i], outer_front[next], outer_back[next], outer_back[i], segments_x, true) # Outer depth
		create_segmented_quad(inner_back[i], inner_back[next], inner_front[next], inner_front[i], segments_x) # Inner depth

	# Finalize mesh
	st.generate_normals()
	st.index()
	var new_mesh = st.commit()
	mesh = new_mesh

func _ready():
	redraw_frame()
