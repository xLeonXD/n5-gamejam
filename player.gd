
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

@onready var camera: Camera3D = $Camera3D

var camera_pitch: float = 0.0


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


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
	GameState.player_name= "player1"
	if velocity.z < 0:
		GameState.speed = velocity.z * (-1)
	else:
		GameState.speed = velocity.z
	
	move_and_slide()
