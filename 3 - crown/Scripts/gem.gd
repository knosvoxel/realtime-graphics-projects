@tool
extends MeshInstance3D

@export_range(3, 12) var num_segments := 4:
	set(value):
		num_segments = value
		redraw_gem()

@export_range(0.1, 5.0) var height := 1.0:
	set(value):
		height = value
		redraw_gem()

@export_range(0.1, 5.0) var radius := 1.0:
	set(value):
		radius = value
		redraw_gem()

@export_range(0.0, 1.0) var side_face_size := 0.5:
	set(value):
		side_face_size = value
		redraw_gem()

var st: SurfaceTool

func tri(v1: Vector3, v2: Vector3, v3: Vector3) -> void:
	st.add_vertex(v1)
	st.add_vertex(v2)
	st.add_vertex(v3)

func redraw_gem():
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	
	var bottom_center = Vector3(0, -height, 0)
	var center = Vector3(0, 0, 0)
	var top_center = Vector3(0, height, 0)
	
	var top_vertices = []
	var center_vertices = []
	var bottom_vertices = []
	
	# Generate vertices
	for i in range(num_segments):
		var theta := TAU * i  / num_segments # TAU / num_segments equals step size
		var x = radius * cos(theta)
		var z = radius * sin(theta)
			
		top_vertices.append(Vector3(x * side_face_size, height, z * side_face_size))
		
		center_vertices.append(Vector3(x, 0, z))

		bottom_vertices.append(Vector3(x * side_face_size, -height, z * side_face_size))

	# Create side faces
	for i in range(num_segments):
		var next = (i + 1) % num_segments
		
		# Center to top side faces
		tri(center_vertices[i], center_vertices[next], top_vertices[i])
		tri(top_vertices[i], center_vertices[next], top_vertices[next])
		
		# Center to bottom side faces
		tri(center_vertices[i], bottom_vertices[i], center_vertices[next])
		tri(bottom_vertices[i], bottom_vertices[next], center_vertices[next])

	# Create top face (triangles converging to the top center)
	for i in range(num_segments):
		var next = (i + 1) % num_segments
		tri(top_center, top_vertices[i], top_vertices[next])
	
	# Create bottom face (triangles converging to the bottom center)
	for i in range(num_segments):
		var next = (i + 1) % num_segments
		tri(bottom_center, bottom_vertices[next], bottom_vertices[i])
	
	# Finalize mesh
	st.generate_normals()
	var new_mesh = st.commit()
	mesh = new_mesh

func _ready():
	redraw_gem()
