@tool
extends MeshInstance3D

@export_range(3,128) var num_segments := 3:
	set(value):
		num_segments = value
		rebuild_cone()

func rebuild_cone() -> void:
	mesh.clear_surfaces()
	
	# see https://docs.godotengine.org/en/4.2/tutorials/3d/procedural_geometry/arraymesh.html
	# for naming and surface construction
	
	var verts   = PackedVector3Array()
	var normals = PackedVector3Array()
	var indices = PackedInt32Array()
	
	# build the cone as triangle fan%
	
	var tip := Vector3(0.0, 1.0, 0.0)
	
	for i in range(num_segments):
		var theta := 2.0 * PI * i  / num_segments
		var v := Vector3(sin(theta), 0.0, cos(theta) )
		verts.append(v)
		# cave: need to copy the vertex at the tip for all inner edges with the
		# individual normal of the inner edge
		verts.append(tip)
		
		# construct the normal
		# it is perpendicular to the side edge
		# and coplanar to the side edge and (0, 1, 0)
		var tangent := v - tip
		var bitangent := tangent.cross(tip)
		var normal := bitangent.cross(tangent).normalized()
		
		normals.append(normal) # for v
		normals.append(normal) # for the tip
		
		indices.append(i*2    ) # v
		indices.append(i*2 + 1) # tip
		indices.append( ( (i+1) % num_segments) * 2) # next v
		
	var surface_array = []
	surface_array.resize(Mesh.ARRAY_MAX) # so that all data can be stored
	surface_array[Mesh.ARRAY_VERTEX] = verts
	surface_array[Mesh.ARRAY_NORMAL] = normals
	surface_array[Mesh.ARRAY_INDEX] = indices

	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, surface_array)	
		
func _ready():
	rebuild_cone()
