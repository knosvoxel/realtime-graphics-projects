extends Camera3D

const MIN_DISTANCE := 2.00
const MAX_DISTANCE := 5.00

# this camera looks at its parent's origin

@export_group("Camera settings")

## azimuthal rotation, in degrees
@export_range(0.0, 360.0, 1.0, "or_less", "or_greater") var azimuth := 0.0;

## elevation, in degrees
@export_range(-90.0, 90.0, 1.0, "or_less", "or_greater") var elevation := 0.0;

## distance, in meters
@export_range(MIN_DISTANCE, MAX_DISTANCE, 0.01, "or_greater") var distance := 1.0;


@export_group("Interactive Camera Control")
## in m / s
@export var camera_speed := 1.0 

## in degrees/s
@export var turn_speed := 90.0

## in degrees / pixel. Mouse look only works while the mouse_look input is triggered to avoid
## needing to grab the mouse pointer
@export var mouse_look_speed = 0.2;

## to jump forward/backward by when using the mouse wheel / jump input
@export var distance_step_factor := 1.25;


# Called when the node enters the scene tree for the first time.
func _ready():
	pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(delta):
	
	transform = get_parent().transform
	
	azimuth   += delta * turn_speed * Input.get_axis("look_left", "look_right")
	elevation += delta * turn_speed * Input.get_axis("look_up", "look_down")
	distance += delta * camera_speed * Input.get_axis("move_forward","move_backward")
	
	if Input.is_action_just_pressed("jump_backward") \
	   or Input.is_action_just_pressed("jump_forward"):
		
		var tween = create_tween()
		
		if Input.is_action_just_pressed("jump_backward"):
			tween.tween_property(self, "distance", distance * distance_step_factor, 0.25)
		else:
			tween.tween_property(self, "distance", max(MIN_DISTANCE, distance / distance_step_factor), 0.25)
		
	if Input.is_action_just_pressed("save_screenshot"):
		var image = get_viewport().get_texture().get_image()
		var time = Time.get_datetime_string_from_system().replace(":","_")
		var filename = "godot-screenshot_%s.png" % time
		image.save_png(filename)
		print("Saved screen in %s" % filename)
		
	
	azimuth = fmod(azimuth, 360.0)
	elevation = clamp(elevation, -30.0, 30.0)
	distance = max(MIN_DISTANCE, distance)
	distance = min(MAX_DISTANCE, distance)
	
	rotate_x(elevation / 180.0 * PI)
	rotate_y(azimuth / 180.0 * PI)
	
	position += transform.basis.z * distance
	
func _unhandled_input(event):
	if event is InputEventMouseMotion and Input.is_action_pressed("mouse_look"):
		azimuth -= mouse_look_speed * event.relative.x;
		elevation -= mouse_look_speed * event.relative.y;
