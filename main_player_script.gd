extends RigidBody3D

@onready var camera = $head/player_cam

@export var MAX_SPEED = 20.0
@export var SET_BONUS_SPEED = 2.0
@export var JUMP_VELOCITY = 15.0
@export var fall_multiplier = 2.5
@export var low_jump_multiplier = 2.0 
@export var LOOK_ASSIST_FORCE = 40.0 
@export var WALL_STICK_FORCE = 30.0 

const WALL_ASSIST_GRAVITY_COMPENSATION = 50.0

var SENS = 0.001
var bonus_speed_multiplier = 1.0

var _pid = PID.new(5.0,0.1,0.1)

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event):
	if event is InputEventMouseMotion:
		$head.rotate_y(-event.relative.x * SENS)
		camera.rotate_x(-event.relative.y * SENS)
		camera.rotation.x = clamp(camera.rotation.x, -PI/2.5, PI/2.5)

func handle_camera_tilt_on_wall(delta):
	if($head/rshcast.is_colliding()):
		$head/player_cam.rotation_degrees.z = lerp($head/player_cam.rotation_degrees.z,10.0,delta*20.0)
	elif($head/lshcast.is_colliding()):
		$head/player_cam.rotation_degrees.z = lerp($head/player_cam.rotation_degrees.z,-10.0,delta*20.0)
	else:
		$head/player_cam.rotation_degrees.z = lerp($head/player_cam.rotation_degrees.z,0.0,delta*5)
	pass

func forward_speed_calc():
	return abs(linear_velocity.dot(Vector3(1,0,1)))

func no_player_input_gravity_pushback(input_vec:Vector2):
	if(not input_vec.length_squared() > 0 and !is_on_ground()): # Also check if not on ground
		print("applying fake gravity...")
		apply_central_force(Vector3.DOWN*4.5)

func handle_particle_spawning(delta):
	$head/Control/centerpls/speed_particles.emitting = forward_speed_calc() > 20 and !is_on_ground()
	camera.fov = lerp(camera.fov,remap(forward_speed_calc(),0.0,40.0,70.0,120.0),delta*10)
		
func handle_wall_ride_assisted_movement(delta, move_direction: Vector3, input_vec: Vector2) -> bool:
	if is_on_ground() or input_vec.length_squared() == 0:
		return false

	var r_cast: ShapeCast3D = $head/rshcast
	var l_cast: ShapeCast3D = $head/lshcast
	
	if not (r_cast.is_colliding() or l_cast.is_colliding()):
		return false
	var wall_normal = r_cast.get_collision_normal(0) if r_cast.is_colliding() else l_cast.get_collision_normal(0)

	var dot = move_direction.dot(wall_normal)

	if dot < -0.8:
		return false
	var stick_force = -wall_normal * WALL_STICK_FORCE
	var look_direction_force = -camera.global_transform.basis.z * LOOK_ASSIST_FORCE
	var total_force = (Vector3.UP * WALL_ASSIST_GRAVITY_COMPENSATION) + look_direction_force + stick_force
	apply_central_force(total_force)
	bonus_speed_multiplier = lerp(bonus_speed_multiplier, SET_BONUS_SPEED, 10.0 * delta)
	return true

func _physics_process(delta):
	if linear_velocity.y < 0:
		apply_central_force(Vector3.DOWN * gravity_scale * (fall_multiplier - 1))
	elif linear_velocity.y > 0 and not Input.is_action_pressed("jump"):
		apply_central_force(Vector3.DOWN * gravity_scale * (low_jump_multiplier - 1))

	if(Input.is_action_just_pressed("jump") and (is_on_ground() or is_on_wall())):
		_pid._reset_integral()
		linear_velocity.y = 0
		
		var normal:Vector3 = Vector3.UP
		if(is_on_wall() and !is_on_ground()):
			normal = $head.transform.basis * 7.5*(1.5*-Vector3.RIGHT*is_on_wall() + Vector3.UP)
		if(abs(normal.dot(Vector3(1,0,1))) > 0.5):
			apply_central_impulse(0.05*JUMP_VELOCITY * mass * normal * forward_speed_calc() * 0.1)
		elif(normal.y > 0):
			apply_central_impulse(JUMP_VELOCITY * mass * Vector3.UP)

	var input_dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down").normalized()
	var direction = ($head.transform.basis * Vector3(input_dir.x, 0, input_dir.y)).normalized()
	
	if not handle_wall_ride_assisted_movement(delta, direction, input_dir):
		bonus_speed_multiplier = lerp(bonus_speed_multiplier, 1.0, 5.0 * delta)
	
	if(!is_on_ground()):
		direction/=1.2
	
	var tgt_velocity = direction * MAX_SPEED * bonus_speed_multiplier
	var corrective_impulse = _pid.update(tgt_velocity - linear_velocity,delta) * 0.01
	apply_central_impulse(corrective_impulse)
	
	handle_camera_tilt_on_wall(delta)
	forward_speed_calc()
	handle_particle_spawning(delta)
	no_player_input_gravity_pushback(input_dir)
	

func is_on_ground():
	return $bottom_collision.is_colliding()
	
func is_on_wall():
	if($head/rshcast.is_colliding()):
		return 1
	elif($head/lshcast.is_colliding()):
		return -1
	else: 
		return 0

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
