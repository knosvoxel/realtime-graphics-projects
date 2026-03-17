@tool
extends MeshInstance3D

@export_range(3, 256) var num_segments := 16:
	set(value):
		num_segments = value
		redraw_cylinder()

@export_range(0.0, 1.0) var radius_variance := 0.0:
	set(value):
		radius_variance = value
		redraw_cylinder()

@export_range(0.0, 1.0) var inner_radius := 0.0:
	set(value):
		inner_radius = value
		redraw_cylinder()

@export_range(0.0, 8.0) var notch_spacing := 2:
	set(value):
		notch_spacing = value
		redraw_cylinder()

@export var include_top := true
@export var include_bottom := true
@export_range(0.1, 1.0) var height := 1.0:
	set(value):
		height = value
		redraw_cylinder()

var st : SurfaceTool

func tri(v1: Vector3, v2: Vector3, v3: Vector3) -> void:
	st.add_vertex(v1)
	st.add_vertex(v2)
	st.add_vertex(v3)
	
func redraw_cylinder():
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	
	var angle_step = TAU / num_segments
	var radius = 1.0

	var top_outer = []
	var top_inner = []
	var bottom_outer = []
	var bottom_inner = []

	for i in range(num_segments):
		var angle = i * angle_step
		var x_outer
		if i % notch_spacing == 0:
			x_outer = radius * cos(angle)
		else:
			x_outer = (radius - radius_variance) * cos(angle)
		var z_outer 
		if i % notch_spacing == 0:
			z_outer = radius * sin(angle)
		else:
			z_outer = (radius - radius_variance) * sin(angle)
		var x_inner = inner_radius * cos(angle)
		var z_inner = inner_radius * sin(angle)

		top_outer.append(Vector3(x_outer, height * 0.5, z_outer))
		top_inner.append(Vector3(x_inner, height * 0.5, z_inner))
		bottom_outer.append(Vector3(x_outer, -height * 0.5, z_outer))
		bottom_inner.append(Vector3(x_inner, -height * 0.5, z_inner))

	# Outer side walls
	for i in range(num_segments):
		var next = (i + 1) % num_segments
		tri(top_outer[i], bottom_outer[i], top_outer[next])
		tri(top_outer[next], bottom_outer[i], bottom_outer[next])

	# Inner side walls
	if inner_radius > 0.0:
		for i in range(num_segments):
			var next = (i + 1) % num_segments
			tri(top_inner[next], bottom_inner[next], top_inner[i])
			tri(top_inner[i], bottom_inner[next], bottom_inner[i])

	# Top surface
	if include_top:
		if inner_radius > 0.0:
			for i in range(num_segments):
				var next = (i + 1) % num_segments
				tri(top_inner[i], top_outer[next], top_inner[next])
				tri(top_inner[i], top_outer[i], top_outer[next])
		else:
			var top_center = Vector3(0, height * 0.5, 0)
			for i in range(num_segments):
				var next = (i + 1) % num_segments
				tri(top_center, top_outer[i], top_outer[next])

	# Bottom surface
	if include_bottom:
		if inner_radius > 0.0:
			for i in range(num_segments):
				var next = (i + 1) % num_segments
				tri(bottom_outer[i], bottom_inner[next], bottom_outer[next])
				tri(bottom_outer[i], bottom_inner[i], bottom_inner[next])
		else:
			var bottom_center = Vector3(0, -height * 0.5, 0)
			for i in range(num_segments):
				var next = (i + 1) % num_segments
				tri(bottom_center, bottom_outer[next], bottom_outer[i])

	# Finalize the mesh
	st.generate_normals()
	st.index()
	mesh = st.commit()


func _ready():
	redraw_cylinder()
