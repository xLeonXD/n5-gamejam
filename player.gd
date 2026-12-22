
extends CharacterBody3D

@export_group("Movement")
@export var speed: float = 5.033
@export var run_speed: float = 14.0
@export var acceleration: float = 2.5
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

@onready var camera: Camera3D = $Camera3D

var camera_pitch: float = 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	camera.fov = normal_fov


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

	# Running
	var current_speed := speed

	if Input.is_action_pressed("run"):
		current_speed = run_speed

	# Acceleration and deceleration
	var target_velocity := movement * current_speed

	var current_horizontal := Vector3(velocity.x, 0, velocity.z)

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

	velocity.x = current_horizontal.x
	velocity.z = current_horizontal.z

	# Speed-based FOV
	var horizontal_speed: float = Vector2(velocity.x, velocity.z).length()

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
