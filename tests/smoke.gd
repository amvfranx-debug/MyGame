extends SceneTree

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	await process_frame
	var packed: PackedScene = load("res://scenes/main.tscn")
	if packed == null:
		printerr("FAIL: main.tscn not loaded")
		quit(1)
		return
	var main := packed.instantiate()
	root.add_child(main)
	for i in 40:
		await physics_frame

	var player: CharacterBody3D = null
	for child in main.get_children():
		if child is CharacterBody3D:
			player = child
	if player == null:
		printerr("FAIL: no player")
		quit(1)
		return
	print("BOOT_OK pos=", player.global_position, " state=", player._state)

	for v in player._visual.get_children():
		if v is Node3D and v.name != "Visual":
			print("MODEL node=", v.name)
			for mi in v.find_children("*", "MeshInstance3D", true, false):
				var aabb: AABB = mi.global_transform * mi.mesh.get_aabb()
				print("MODEL_AABB size=", aabb.size)
	for ap in player.find_children("*", "AnimationPlayer", true, false):
		print("ANIMS=", ap.get_animation_list())

	var space_pressed := InputEventKey.new()
	space_pressed.keycode = KEY_SPACE
	space_pressed.pressed = true
	Input.parse_input_event(space_pressed)
	for i in 12:
		await physics_frame
	var space_released := InputEventKey.new()
	space_released.keycode = KEY_SPACE
	space_released.pressed = false
	Input.parse_input_event(space_released)
	print("JUMP vel=", player.velocity, " pos=", player.global_position)
	for i in 120:
		await physics_frame
	print("LANDED pos=", player.global_position, " state=", player._state)

	player.global_position = Vector3(2.5, 4.0, -45.5)
	player.velocity = Vector3.ZERO
	player._camera_pivot.rotation.y = 0.0
	for i in 40:
		await physics_frame
	print("PREP pos=", player.global_position, " state=", player._state)
	var w_press := InputEventKey.new()
	w_press.keycode = KEY_W
	w_press.pressed = true
	Input.parse_input_event(w_press)
	var space_press := InputEventKey.new()
	space_press.keycode = KEY_SPACE
	space_press.pressed = true
	Input.parse_input_event(space_press)
	var states_seen := {}
	var last_state := -1
	for i in 120:
		await physics_frame
		states_seen[player._state] = true
		if player._state != last_state:
			print("  t=", i, " state ", last_state, " -> ", player._state, " pos=", player.global_position.snapped(Vector3(0.1, 0.1, 0.1)))
			last_state = player._state
	print("JUMP_PHASE states_seen=", states_seen.keys(), " pos=", player.global_position)
	var w_release := InputEventKey.new()
	w_release.keycode = KEY_W
	w_release.pressed = false
	Input.parse_input_event(w_release)
	var space_release := InputEventKey.new()
	space_release.keycode = KEY_SPACE
	space_release.pressed = false
	Input.parse_input_event(space_release)
	for i in 5:
		await physics_frame
	var w_press2 := InputEventKey.new()
	w_press2.keycode = KEY_W
	w_press2.pressed = true
	Input.parse_input_event(w_press2)
	for i in 60:
		await physics_frame
		states_seen[player._state] = true
	print("FINAL pos=", player.global_position, " state=", player._state)
	if states_seen.has(2) and states_seen.has(3):
		print("LEDGE_GRAB_AND_CLIMB_OK")
	else:
		printerr("LEDGE_GRAB_FAIL")
	quit(0)
