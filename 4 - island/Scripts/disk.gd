@tool
extends MeshInstance3D

@export_category("Shader parameters")
@onready var player : Player = %Player
@export var sand_material : ShaderMaterial

var sand_visible := true
var sand_move_in_progress := false
@export var sand_move_duration := 1.0
var sand_move_time_passed := 0.0

@export_category("Mesh Settings")
@export var radial_segments := 16:
	set(value):
		radial_segments = value
		redraw_disc()

@export var ring_count := 4:
	set(value):
		ring_count = value
		redraw_disc()

@export var radius := 1.0:
	set(value):
		radius = value
		redraw_disc()

var st: SurfaceTool

func tri(v1: Vector3, v2: Vector3, v3: Vector3) -> void:
	st.add_vertex(v1)
	st.add_vertex(v2)
	st.add_vertex(v3)

func redraw_disc():
	st = SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)

	var angle_step = TAU / radial_segments
	var ring_step = radius / ring_count

	var center = Vector3(0, 0, 0)

	for r in range(ring_count):
		var inner_radius = r * ring_step
		var outer_radius = (r + 1) * ring_step

		for i in range(radial_segments):
			var angle1 = i * angle_step
			var angle2 = (i + 1) * angle_step

			var p1 = Vector3(inner_radius * cos(angle1), 0, inner_radius * sin(angle1))
			var p2 = Vector3(outer_radius * cos(angle1), 0, outer_radius * sin(angle1))
			var p3 = Vector3(inner_radius * cos(angle2), 0, inner_radius * sin(angle2))
			var p4 = Vector3(outer_radius * cos(angle2), 0, outer_radius * sin(angle2))

			if r == 0:
				tri(center, p3, p1)

			tri(p1, p2, p3)
			tri(p3, p2, p4)

	st.generate_normals()
	var new_mesh = st.commit()
	mesh = new_mesh

func _ready():
	redraw_disc()
	
func _process(delta):
	sand_material.set_shader_parameter("player_pos", player.global_position);

	# sand movement
	if sand_move_time_passed >= sand_move_duration:
		sand_move_time_passed = 0.0
		sand_move_in_progress = false
		sand_visible = !sand_visible

	if sand_move_in_progress:
		var lerp_progress = lerp(0.0, 1.0, sand_move_time_passed / sand_move_duration)
		var sand_noise : NoiseTexture2D = sand_material.get_shader_parameter("height_noise")
		var noise_gradient : Gradient = sand_noise.color_ramp
		
		if sand_visible:
			noise_gradient.set_offset(0, lerp_progress)
		else:
			noise_gradient.set_offset(0, 1.0 - lerp_progress)
		
		sand_noise.color_ramp = noise_gradient
		sand_material.set_shader_parameter("height_noise", sand_noise)
		
		sand_move_time_passed += delta


func _on_painting_interacted(body):
	if not sand_move_in_progress:
		sand_move_in_progress = true
