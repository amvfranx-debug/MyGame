class_name Player
extends CharacterBody3D

signal coins_changed(count: int, total: int)
signal fell

const SPEED := 6.0
const ACCEL := 12.0
const JUMP_VELOCITY := 8.5
const COYOTE_TIME := 0.12
const MOUSE_SENSITIVITY := 0.003
const FALL_LIMIT_Y := -10.0

var coins := 0
var total_coins := 0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _camera_pivot: Node3D
var _visual: Node3D
var _spawn_point := Vector3.ZERO
var _coyote_timer := 0.0


func _ready() -> void:
	_spawn_point = global_position
	_build_body()
	_build_camera()


func _build_body() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)

	var mesh := MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.4
	capsule.height = 1.6
	capsule.material = _body_material()
	mesh.mesh = capsule
	mesh.position.y = 0.8
	_visual.add_child(mesh)

	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.6
	col.shape = shape
	col.position.y = 0.8
	add_child(col)


func _body_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.9, 0.3, 0.25)
	mat.roughness = 0.6
	return mat


func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.name = "CameraPivot"
	_camera_pivot.position.y = 1.4
	add_child(_camera_pivot)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.2, 4.5)
	camera.current = true
	_camera_pivot.add_child(camera)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		_camera_pivot.rotation.y -= event.relative.x * MOUSE_SENSITIVITY
		_camera_pivot.rotation.x = clampf(
			_camera_pivot.rotation.x - event.relative.y * MOUSE_SENSITIVITY,
			-1.0, 0.5
		)


func _physics_process(delta: float) -> void:
	if is_on_floor():
		_coyote_timer = COYOTE_TIME
	else:
		_coyote_timer -= delta
		velocity.y -= _gravity * delta

	if Input.is_key_pressed(KEY_SPACE) and _coyote_timer > 0.0:
		velocity.y = JUMP_VELOCITY
		_coyote_timer = 0.0

	var dir := _get_move_direction()
	velocity.x = move_toward(velocity.x, dir.x * SPEED, ACCEL * SPEED * delta)
	velocity.z = move_toward(velocity.z, dir.z * SPEED, ACCEL * SPEED * delta)
	move_and_slide()

	if dir.length_squared() > 0.0:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(dir.x, dir.z), 10.0 * delta)

	if global_position.y < FALL_LIMIT_Y:
		fell.emit()
		respawn()


func _get_move_direction() -> Vector3:
	var input := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP):
		input.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN):
		input.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT):
		input.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT):
		input.x += 1.0
	if input == Vector2.ZERO:
		return Vector3.ZERO

	input = input.normalized()
	var yaw := _camera_pivot.rotation.y
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var right := Vector3(cos(yaw), 0.0, -sin(yaw))
	return (right * input.x + forward * -input.y).normalized()


func collect_coin() -> void:
	coins += 1
	coins_changed.emit(coins, total_coins)


func respawn() -> void:
	velocity = Vector3.ZERO
	global_position = _spawn_point
