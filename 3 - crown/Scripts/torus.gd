@tool
extends MeshInstance3D

@export_range(3, 1024) var radial_segments := 16:  # Segments around the main ring
	set(value):
		radial_segments = value
		redraw_torus()

@export_range(3, 1024) var tubular_segments := 16:  # Segments around the tube
	set(value):
		tubular_segments = value
		redraw_torus()

@export_range(0.0, 5.0) var ring_radius := 1.0:  # Radius of the main ring
	set(value):
		ring_radius = value
		redraw_torus()

@export_range(0.0, 2.0) var tube_radius := 0.3:  # Radius of the tube
	set(value):
		tube_radius = value
		redraw_torus()

var st : SurfaceTool

func tri(v1: Vector3, v2: Vector3, v3: Vector3) -> void:
	st.add_vertex(v1)
	st.add_vertex(v2)
	st.add_vertex(v3)

func get_torus_point(u: float, v: float) -> Vector3:
	# Compute the position of a point on the torus
	var x = (ring_radius + tube_radius * cos(v)) * cos(u)
	var y = tube_radius * sin(v)
	var z = (ring_radius + tube_radius * cos(v)) * sin(u)
	return Vector3(x, y, z)

func redraw_torus():
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	# Calculate the step for each segment
	var radial_step = TAU / radial_segments
	var tubular_step = TAU / tubular_segments

	for i in range(radial_segments):
		for j in range(tubular_segments):
			# Compute the indices of the current and next segments
			var next_i = (i + 1) % radial_segments
			var next_j = (j + 1) % tubular_segments

			# Compute the positions for the four vertices of the quad
			var v1 = get_torus_point(i * radial_step, j * tubular_step)
			var v2 = get_torus_point(next_i * radial_step, j * tubular_step)
			var v3 = get_torus_point(next_i * radial_step, next_j * tubular_step)
			var v4 = get_torus_point(i * radial_step, next_j * tubular_step)

			# Create two triangles for the quad
			tri(v1, v2, v3)
			tri(v1, v3, v4)

	st.generate_normals()
	st.index()
	mesh = st.commit()

func _ready():
	redraw_torus()
