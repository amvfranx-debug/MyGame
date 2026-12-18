class_name Player
extends CharacterBody3D

signal coins_changed(count: int, total: int)
signal fell

enum State { GROUND, AIR, HANG, CLIMB }

const MODEL_SCENE_PATH := "res://assets/models/hero.glb"
const MODEL_YAW_OFFSET := 0.0
const MODEL_SCALE := 1.1

const WALK_SPEED := 4.0
const RUN_SPEED := 7.5
const ACCEL := 12.0
const AIR_SPEED := 5.0
const AIR_ACCEL := 20.0
const JUMP_VELOCITY := 8.5
const COYOTE_TIME := 0.12
const MOUSE_SENSITIVITY := 0.003
const FALL_LIMIT_Y := -10.0

const ROLL_SPEED := 9.0
const ROLL_TIME := 0.45

const HAND_HEIGHT := 1.5
const GRAB_REACH := 0.9
const HANG_OFFSET := 0.45
const GRAB_COOLDOWN := 0.5

var coins := 0
var total_coins := 0

var _gravity: float = ProjectSettings.get_setting("physics/3d/default_gravity")
var _camera_pivot: Node3D
var _visual: Node3D
var _capsule: MeshInstance3D
var _anim: AnimationPlayer
var _spawn_point := Vector3.ZERO

var _state := State.GROUND
var _coyote_timer := 0.0
var _grab_cooldown := 0.0
var _w_released := false
var _roll_timer := 0.0
var _roll_dir := Vector3.ZERO

var _ledge_point := Vector3.ZERO
var _ledge_normal := Vector3.ZERO
var _ledge_top := 0.0
var _ledge_top_pos := Vector3.ZERO


func _ready() -> void:
	_spawn_point = global_position
	_build_body()
	_build_camera()
	_load_model()


func _build_body() -> void:
	_visual = Node3D.new()
	_visual.name = "Visual"
	add_child(_visual)

	_capsule = MeshInstance3D.new()
	var capsule := CapsuleMesh.new()
	capsule.radius = 0.4
	capsule.height = 1.6
	capsule.material = _capsule_material()
	_capsule.mesh = capsule
	_capsule.position.y = 0.8
	_visual.add_child(_capsule)

	var col := CollisionShape3D.new()
	var shape := CapsuleShape3D.new()
	shape.radius = 0.4
	shape.height = 1.6
	col.shape = shape
	col.position.y = 0.8
	add_child(col)


func _capsule_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.5, 0.35)
	mat.roughness = 0.6
	return mat


func _recolor_model(model: Node) -> void:
	var outfit := StandardMaterial3D.new()
	outfit.albedo_color = Color(0.45, 0.42, 0.33)
	outfit.roughness = 0.85
	for mesh in model.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		if mi.mesh == null:
			continue
		for surface in mi.mesh.get_surface_count():
			mi.set_surface_override_material(surface, outfit)


func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	_camera_pivot.name = "CameraPivot"
	_camera_pivot.position.y = 1.4
	add_child(_camera_pivot)

	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 1.2, 4.5)
	camera.current = true
	_camera_pivot.add_child(camera)


func _load_model() -> void:
	if not ResourceLoader.exists(MODEL_SCENE_PATH):
		return
	var scene := load(MODEL_SCENE_PATH) as PackedScene
	if scene == null:
		return
	var model := scene.instantiate()
	if model is not Node3D:
		return
	_visual.add_child(model)
	model.rotation.y = MODEL_YAW_OFFSET
	model.scale = Vector3.ONE * MODEL_SCALE
	_capsule.visible = false
	_recolor_model(model)
	var found := _visual.find_children("*", "AnimationPlayer", true, false)
	if found.is_empty():
		return
	_anim = found[0] as AnimationPlayer
	var anim_names := _anim.get_animation_list()
	if anim_names.is_empty():
		_anim = null
		return
	_anim.get_animation(anim_names[0]).loop_mode = Animation.LOOP_LINEAR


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
	match _state:
		State.GROUND:
			_process_ground(delta)
		State.AIR:
			_process_air(delta)
		State.HANG:
			_process_hang()
		State.CLIMB:
			pass
	_update_animation()


func _process_ground(delta: float) -> void:
	if not is_on_floor():
		_state = State.AIR
		return
	_coyote_timer = COYOTE_TIME

	if _roll_timer > 0.0:
		_roll_timer -= delta
		velocity.x = _roll_dir.x * ROLL_SPEED
		velocity.z = _roll_dir.z * ROLL_SPEED
		_visual.rotation.x -= (PI * 2.0 / ROLL_TIME) * delta
		if _roll_timer <= 0.0:
			_visual.rotation.x = 0.0
		move_and_slide()
		return

	var dir := _get_move_direction()
	var speed := RUN_SPEED if Input.is_key_pressed(KEY_SHIFT) else WALK_SPEED
	velocity.x = move_toward(velocity.x, dir.x * speed, ACCEL * speed * delta)
	velocity.z = move_toward(velocity.z, dir.z * speed, ACCEL * speed * delta)

	if dir.length_squared() > 0.0:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(dir.x, dir.z), 10.0 * delta)

	if Input.is_key_pressed(KEY_SPACE):
		velocity.y = JUMP_VELOCITY
		_coyote_timer = 0.0
		_state = State.AIR
		move_and_slide()
		return

	if Input.is_key_pressed(KEY_CTRL) and dir.length_squared() > 0.0:
		_roll_timer = ROLL_TIME
		_roll_dir = dir
		return

	move_and_slide()


func _process_air(delta: float) -> void:
	_grab_cooldown = maxf(0.0, _grab_cooldown - delta)
	_coyote_timer = maxf(0.0, _coyote_timer - delta)
	if not is_on_floor():
		velocity.y -= _gravity * delta

	if Input.is_key_pressed(KEY_SPACE) and _coyote_timer > 0.0:
		velocity.y = JUMP_VELOCITY
		_coyote_timer = 0.0

	var dir := _get_move_direction()
	velocity.x = move_toward(velocity.x, dir.x * AIR_SPEED, AIR_ACCEL * delta)
	velocity.z = move_toward(velocity.z, dir.z * AIR_SPEED, AIR_ACCEL * delta)

	if dir.length_squared() > 0.0:
		_visual.rotation.y = lerp_angle(_visual.rotation.y, atan2(dir.x, dir.z), 6.0 * delta)

	if _grab_cooldown <= 0.0 and _try_grab_ledge():
		return

	move_and_slide()

	if is_on_floor():
		_state = State.GROUND
		_visual.rotation.x = 0.0
		return
	if global_position.y < FALL_LIMIT_Y:
		fell.emit()
		respawn()


func _process_hang() -> void:
	velocity = Vector3.ZERO
	if not Input.is_key_pressed(KEY_W) and not Input.is_key_pressed(KEY_UP):
		_w_released = true

	if _w_released and (
		Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)
		or Input.is_key_pressed(KEY_SPACE)
	):
		_start_climb()
	elif Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN) or Input.is_key_pressed(KEY_CTRL):
		_state = State.AIR
		_grab_cooldown = GRAB_COOLDOWN
		velocity = _ledge_normal * 2.0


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


func _try_grab_ledge() -> bool:
	var yaw := _camera_pivot.rotation.y
	var forward := Vector3(-sin(yaw), 0.0, -cos(yaw))
	var space := get_world_3d().direct_space_state
	var exclude := [get_rid()]

	for ray_height: float in [HAND_HEIGHT, 0.7]:
		var from := global_position + Vector3.UP * ray_height
		var wall_query := PhysicsRayQueryParameters3D.create(from, from + forward * GRAB_REACH)
		wall_query.exclude = exclude
		var wall := space.intersect_ray(wall_query)
		if wall.is_empty() or absf(wall.normal.y) > 0.4:
			continue

		var wall_pos: Vector3 = wall.position
		var wall_normal: Vector3 = wall.normal
		var top_from := wall_pos - wall_normal * 0.1 + Vector3.UP * 1.2
		var down_query := PhysicsRayQueryParameters3D.create(top_from, top_from + Vector3.DOWN * 2.4)
		down_query.exclude = exclude
		var top := space.intersect_ray(down_query)
		if top.is_empty():
			continue

		var top_pos: Vector3 = top.position
		var ledge_above_feet := top_pos.y - global_position.y
		if ledge_above_feet < 1.0 or ledge_above_feet > 2.4:
			continue

		_ledge_point = wall_pos
		_ledge_normal = wall_normal
		_ledge_top = top_pos.y
		_ledge_top_pos = top_pos
		_snap_to_hang()
		return true
	return false


func _snap_to_hang() -> void:
	_state = State.HANG
	velocity = Vector3.ZERO
	_w_released = false
	var hang_pos := _ledge_point + _ledge_normal * HANG_OFFSET
	hang_pos.y = _ledge_top - HAND_HEIGHT + 0.15
	global_position = hang_pos
	_visual.rotation = Vector3(0.0, atan2(-_ledge_normal.x, -_ledge_normal.z), 0.0)


func _start_climb() -> void:
	_state = State.CLIMB
	_grab_cooldown = GRAB_COOLDOWN
	velocity = Vector3.ZERO
	var mid := Vector3(global_position.x, _ledge_top + 0.45, global_position.z)
	var end := _ledge_top_pos - _ledge_normal * 0.35
	end.y = _ledge_top + 0.1
	var tween := create_tween()
	tween.tween_property(self, "global_position", mid, 0.3).set_trans(Tween.TRANS_SINE)
	tween.tween_property(self, "global_position", end, 0.25).set_trans(Tween.TRANS_SINE)
	tween.finished.connect(func() -> void:
		_state = State.GROUND
		_visual.rotation.x = 0.0
	)


func _update_animation() -> void:
	if _anim == null:
		return
	var anim_names := _anim.get_animation_list()
	if anim_names.is_empty():
		return
	var moving := _state == State.GROUND and velocity.length() > 0.5
	if moving:
		if not _anim.is_playing():
			_anim.play(anim_names[0])
		_anim.speed_scale = clampf(velocity.length() / 2.0, 0.5, 3.0)
	elif _anim.is_playing():
		_anim.pause()


func collect_coin() -> void:
	coins += 1
	coins_changed.emit(coins, total_coins)


func respawn() -> void:
	_state = State.GROUND
	_roll_timer = 0.0
	_grab_cooldown = 0.0
	_visual.rotation.x = 0.0
	velocity = Vector3.ZERO
	global_position = _spawn_point
