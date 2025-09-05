extends RigidBody3D

@onready var camera = $head/player_cam

@export var MAX_SPEED = 50.0
const JUMP_VELOCITY = 4.5

var SENS = 0.001



var _pid = PID.new(1.0,0.1,0.1)

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
# handlw e mouse direction control
func _unhandled_input(event):
	if event is InputEventMouseMotion:
		$head.rotate_y(-event.relative.x * SENS)
		camera.rotate_x(-event.relative.y * SENS)
		camera.rotation.x = clamp(camera.rotation.x, -PI/2, PI/2)


func handle_camera_tilt_on_wall(delta):
	if($head/rshcast.is_colliding()):
		$head/player_cam.rotation_degrees.z = lerp($head/player_cam.rotation_degrees.z,10.0,delta*20.0)
	elif($head/lshcast.is_colliding()):
		$head/player_cam.rotation_degrees.z = lerp($head/player_cam.rotation_degrees.z,-10.0,delta*20.0)
	else:
		$head/player_cam.rotation_degrees.z = lerp($head/player_cam.rotation_degrees.z,0.0,delta*5)
	pass

func _physics_process(delta):
	if(Input.is_action_pressed("jump") and is_on_ground()):
		_pid._reset_integral()
		var normal:Vector3 = Vector3.UP #get_collision_point()["normal"]
		if(abs(normal.dot(Vector3(1,0,1))) > 0.5):
			apply_central_impulse(0.065 * JUMP_VELOCITY * mass * (Vector3.UP))
		elif(normal.y > 0):
			apply_central_impulse(JUMP_VELOCITY * mass * Vector3.UP)

	var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
	var direction = ($head.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if(!is_on_ground()):
		direction/=3
	
	var tgt_velocity = direction * MAX_SPEED
	var corrective_impulse = _pid.update(tgt_velocity - linear_velocity,delta) * 0.01
	apply_central_impulse(corrective_impulse)
	handle_camera_tilt_on_wall(delta)

func is_on_ground():
	return $bottom_collision.is_colliding()

func get_collision_point():
	var mouse_pos = get_viewport().get_mouse_position()
	var ray_length = 1000
	var from = camera.project_ray_origin(mouse_pos)
	var to = from + camera.project_ray_normal(mouse_pos) * ray_length
	var space = get_world_3d().direct_space_state
	var ray_query = PhysicsRayQueryParameters3D.new()
	ray_query.from = from
	ray_query.to = to
	ray_query.collide_with_areas = false
	var returnable:= space.intersect_ray(ray_query)			
	return returnable
