@tool
extends MeshInstance3D

var st : SurfaceTool

@export_range(0.0,8.0) var size_x := 1.0:
	set(value):
		size_x = value
		redraw_box()

@export_range(0.0,8.0) var size_y := 1.0:
	set(value):
		size_y = value
		redraw_box()

@export_range(0.0,8.0) var size_z := 1.0:
	set(value):
		size_z = value
		redraw_box()

func tri(v1: Vector3, v2: Vector3, v3: Vector3) -> void:
	st.add_vertex(v1)
	st.add_vertex(v2)
	st.add_vertex(v3)
	
func redraw_box():
	st = SurfaceTool.new()
	st.set_smooth_group(-1)
	
	var new_mesh
	
	# BOTTOM 
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	tri(Vector3(-size_x, -size_y, -size_z), \
		Vector3(size_x, -size_y, size_z), \
		Vector3(size_x, -size_y, -size_z))
	tri(Vector3(-size_x, -size_y, size_z), \
		Vector3(size_x, -size_y, size_z), \
		Vector3(-size_x, -size_y, -size_z))
	st.generate_normals()
	st.index()
	new_mesh = st.commit(new_mesh)

	# POSITIVE X
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	tri(Vector3(size_x, -size_y, size_z), \
		Vector3(size_x, size_y, -size_z), \
		Vector3(size_x, -size_y, -size_z))
	tri(Vector3(size_x, size_y, size_z), \
		Vector3(size_x, size_y, -size_z), \
		Vector3(size_x, -size_y, size_z))
	st.generate_normals()
	st.index()
	new_mesh = st.commit(new_mesh)
	
	# POSITIVE Z
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	tri(Vector3(size_x, size_y, size_z), \
		Vector3(size_x, -size_y, size_z), \
		Vector3(-size_x, -size_y, size_z))
	tri(Vector3(-size_x, size_y, size_z), \
		Vector3(size_x, size_y, size_z), \
		Vector3(-size_x, -size_y, size_z))
	st.generate_normals()
	st.index()
	new_mesh = st.commit(new_mesh)
	
	# NEGATIVE X	
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	tri(Vector3(-size_x, size_y, size_z), \
		Vector3(-size_x, -size_y, size_z), \
		Vector3(-size_x, -size_y, -size_z))
	tri(Vector3(-size_x, size_y, -size_z), \
		Vector3(-size_x, size_y, size_z), \
		Vector3(-size_x, -size_y, -size_z))
	st.generate_normals()
	st.index()
	new_mesh = st.commit(new_mesh)

	# NEGATIVE Z
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	tri(Vector3(size_x, -size_y, -size_z), \
		Vector3(-size_x, size_y, -size_z), \
		Vector3(-size_x, -size_y, -size_z))
	tri(Vector3(size_x, size_y, -size_z), \
		Vector3(-size_x, size_y, -size_z), \
		Vector3(size_x, -size_y, -size_z))
	st.generate_normals()
	st.index()
	new_mesh = st.commit(new_mesh)
	
	# TOP
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	tri(Vector3(size_x, size_y, -size_z), \
		Vector3(size_x, size_y, size_z), \
		Vector3(-size_x, size_y, size_z))
	tri(Vector3(size_x, size_y, -size_z), \
		Vector3(-size_x, size_y, size_z), \
		Vector3(-size_x, size_y, -size_z))
	st.generate_normals()
	st.index()
	new_mesh = st.commit(new_mesh)
	
	# Finalize the mesh

	mesh = st.commit(new_mesh)


func _ready():
	redraw_box()
