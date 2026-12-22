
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

@onready var camera: Camera3D = $Camera3D

var camera_pitch: float = 0.0
var standing_camera_height: float
var was_sliding: bool = false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera.fov = normal_fov
	standing_camera_height = camera.position.y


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

	# Convert local movement into world direction
	var movement := transform.basis * direction
	movement.y = 0
	movement = movement.normalized()

	# Current horizontal velocity
	var current_horizontal := Vector3(velocity.x, 0, velocity.z)
	var horizontal_speed := current_horizontal.length()

	# Crouch and slide
	var crouching := Input.is_action_pressed("crouch")
	var sliding := crouching and horizontal_speed > slide_threshold

	if sliding:

		# Apply boost once when entering slide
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

	elif crouching:

		# Normal crouch
		var target_velocity := movement * speed * crouch_speed_multiplier

		if direction != Vector3.ZERO:
			current_horizontal = current_horizontal.move_toward(
				target_velocity,
				acceleration * delta
			)
		else:
			current_horizontal = current_horizontal.move_toward(
				Vector3.ZERO,
				deceleration * delta
			)

	else:

		# Normal movement
		var current_speed := speed

		if Input.is_action_pressed("run"):
			current_speed = run_speed

		var target_velocity := movement * current_speed

		if direction != Vector3.ZERO:

			# Independent X and Z acceleration
			current_horizontal.x = move_toward(
				current_horizontal.x,
				target_velocity.x,
				strafe_acceleration * delta
			)

			current_horizontal.z = move_toward(
				current_horizontal.z,
				target_velocity.z,
				acceleration * delta
			)

		else:
			current_horizontal = current_horizontal.move_toward(
				Vector3.ZERO,
				deceleration * delta
			)

	velocity.x = current_horizontal.x
	velocity.z = current_horizontal.z

	# Camera crouch animation
	var target_camera_height := standing_camera_height

	if crouching:
		target_camera_height -= crouch_camera_offset

	camera.position.y = lerpf(
		camera.position.y,
		target_camera_height,
		crouch_smoothing * delta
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

	# Update slide state once per frame
	was_sliding = sliding
