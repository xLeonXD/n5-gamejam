
extends CharacterBody3D

@export_group("Movement")
@export var speed: float = 5.033
@export var run_speed: float = 14.0
@export var acceleration: float = 2.5
@export var strafe_acceleration: float = 5.0
@export var deceleration: float = 7.0

@export_group("Jump")
@export var jump_force: float = 10.0
@export var gravity: float = 9.8

@export_group("Mouse")
@export var mouse_sensitivity: float = 0.002

@export_group("Speed Effects")
@export var normal_fov: float = 75.0
@export var max_fov: float = 100.0
@export var max_effect_speed: float = 14.0
@export var fov_smoothing: float = 3.0

@export_group("Crouch and Slide")
@export var slide_threshold: float = 7.0
@export var slide_boost: float = 3.0
@export var slide_max_speed: float = 16.0
@export var slide_friction: float = 2.5
@export var crouch_speed_multiplier: float = 0.5
@export var crouch_camera_offset: float = 0.5
@export var crouch_smoothing: float = 8.0

@export_group("Collision")
@export var standing_height: float = 2.0
@export var crouching_height: float = 1.2
@export var hitbox_smoothing: float = 10.0

@onready var camera: Camera3D = $Camera3D
@onready var collision_shape: CollisionShape3D = $CollisionShape3D

var camera_pitch: float = 0.0
var standing_camera_height: float
var standing_bottom_offset: float

var is_crouched: bool = false
var was_sliding: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera.fov = normal_fov

	standing_camera_height = camera.position.y

	var capsule := collision_shape.shape as CapsuleShape3D

	collision_shape.shape = capsule.duplicate()

	capsule = collision_shape.shape as CapsuleShape3D

	standing_height = capsule.height
	standing_bottom_offset = collision_shape.position.y - standing_height / 2.0


func _unhandled_input(event: InputEvent) -> void:

	if event is InputEventMouseMotion:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
			rotate_y(-event.relative.x * mouse_sensitivity)

			camera_pitch -= event.relative.y * mouse_sensitivity
			camera_pitch = clamp(camera_pitch, deg_to_rad(-89), deg_to_rad(89))
			camera.rotation.x = camera_pitch

	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if event is InputEventMouseButton:
		if event.pressed and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


# Check overhead clearance only
func _can_stand() -> bool:

	var capsule := collision_shape.shape as CapsuleShape3D

	var up := collision_shape.global_transform.basis.y.normalized()
	var right := collision_shape.global_transform.basis.x.normalized()
	var forward := collision_shape.global_transform.basis.z.normalized()

	var bottom := collision_shape.global_position - up * (capsule.height / 2.0)

	var start := bottom + up * capsule.height
	var finish := bottom + up * standing_height

	var radius := capsule.radius * 0.7

	var offsets := [
		Vector3.ZERO,
		right * radius,
		-right * radius,
		forward * radius,
		-forward * radius,
		(right + forward).normalized() * radius,
		(right - forward).normalized() * radius,
		(-right + forward).normalized() * radius,
		(-right - forward).normalized() * radius
	]

	var space_state := get_world_3d().direct_space_state

	for offset in offsets:

		var query := PhysicsRayQueryParameters3D.create(
			start + offset,
			finish + offset,
			collision_mask,
			[get_rid()]
		)

		query.collide_with_areas = false

		var result := space_state.intersect_ray(query)

		if not result.is_empty():
			return false

	return true


func _physics_process(delta: float) -> void:

	# Gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# Jump
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = jump_force

	# Movement input
	var direction := Vector3.ZERO

	if Input.is_action_pressed("forward"):
		direction.z -= 1
	if Input.is_action_pressed("backward"):
		direction.z += 1
	if Input.is_action_pressed("left"):
		direction.x -= 1
	if Input.is_action_pressed("right"):
		direction.x += 1

	direction = direction.normalized()

	# Crouch state
	var crouch_requested := Input.is_action_pressed("crouch")

	if crouch_requested:
		is_crouched = true
	elif is_crouched and _can_stand():
		is_crouched = false

	# Current horizontal velocity
	var current_horizontal := Vector3(velocity.x, 0, velocity.z)
	var horizontal_speed := current_horizontal.length()

	# Slide
	var sliding := crouch_requested and horizontal_speed > slide_threshold

	if sliding:

		# One-time slide boost
		if not was_sliding and horizontal_speed > 0.0:
			var boosted_speed := minf(
				horizontal_speed + slide_boost,
				slide_max_speed
			)

			current_horizontal = current_horizontal.normalized() * boosted_speed

		# Slide friction
		current_horizontal = current_horizontal.move_toward(
			Vector3.ZERO,
			slide_friction * delta
		)

	else:

		# Convert velocity to player-local space
		var local_horizontal := transform.basis.inverse() * current_horizontal

		var current_speed := speed

		if Input.is_action_pressed("run") and not is_crouched:
			current_speed = run_speed

		if is_crouched:
			current_speed *= crouch_speed_multiplier

		var target_velocity := direction * current_speed

		if direction != Vector3.ZERO:

			# Independent forward and sideways acceleration
			local_horizontal.x = move_toward(
				local_horizontal.x,
				target_velocity.x,
				strafe_acceleration * delta
			)

			local_horizontal.z = move_toward(
				local_horizontal.z,
				target_velocity.z,
				acceleration * delta
			)

		else:
			local_horizontal.x = move_toward(
				local_horizontal.x,
				0.0,
				deceleration * delta
			)

			local_horizontal.z = move_toward(
				local_horizontal.z,
				0.0,
				deceleration * delta
			)

		current_horizontal = transform.basis * local_horizontal

	velocity.x = current_horizontal.x
	velocity.z = current_horizontal.z

	# Collision shape resizing
	var capsule := collision_shape.shape as CapsuleShape3D

	var target_height := standing_height

	if is_crouched:
		target_height = crouching_height

	capsule.height = lerpf(
		capsule.height,
		target_height,
		clampf(hitbox_smoothing * delta, 0.0, 1.0)
	)

	# Keep capsule bottom anchored
	collision_shape.position.y = (
		standing_bottom_offset + capsule.height / 2.0
	)

	# Camera crouch animation
	var target_camera_height := standing_camera_height

	if is_crouched:
		target_camera_height -= crouch_camera_offset

	camera.position.y = lerpf(
		camera.position.y,
		target_camera_height,
		clampf(crouch_smoothing * delta, 0.0, 1.0)
	)

	# Speed-based FOV
	horizontal_speed = Vector2(velocity.x, velocity.z).length()

	var speed_ratio: float = clampf(
		horizontal_speed / max_effect_speed,
		0.0,
		1.0
	)

	var target_fov: float = lerpf(normal_fov, max_fov, speed_ratio)

	camera.fov = lerpf(
		camera.fov,
		target_fov,
		fov_smoothing * delta
	)

	# Game state
	GameState.player_name = "player1"
	GameState.speed = horizontal_speed

	move_and_slide()

	# Update slide state
	was_sliding = sliding
