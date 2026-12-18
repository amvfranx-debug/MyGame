extends Node3D

const PLAYER_START := Vector3(0.0, 1.2, 0.0)

var _player: Player
var _score_label: Label
var _message_label: Label
var _win_label: Label
var _finished := false


func _ready() -> void:
	_build_environment()
	_build_level()
	_build_hud()


func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.18, 0.45, 0.85)
	sky_material.sky_horizon_color = Color(0.74, 0.85, 0.95)
	sky_material.ground_bottom_color = Color(0.2, 0.2, 0.25)
	sky_material.ground_horizon_color = Color(0.74, 0.85, 0.95)
	var sky := Sky.new()
	sky.sky_material = sky_material

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY

	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50.0, -30.0, 0.0)
	sun.light_energy = 1.2
	sun.shadow_enabled = true
	add_child(sun)


func _build_level() -> void:
	var platforms := [
		{"position": Vector3(0.0, -0.5, 0.0), "size": Vector3(8.0, 1.0, 8.0), "color": Color(0.35, 0.75, 0.35)},
		{"position": Vector3(0.0, 0.0, -9.0), "size": Vector3(4.0, 1.0, 4.0), "color": Color(0.6, 0.6, 0.65)},
		{"position": Vector3(4.0, 0.5, -16.0), "size": Vector3(4.0, 1.0, 4.0), "color": Color(0.6, 0.6, 0.65)},
		{"position": Vector3(-2.0, 2.0, -23.0), "size": Vector3(4.0, 1.0, 4.0), "color": Color(0.6, 0.6, 0.65)},
		{"position": Vector3(3.0, 3.5, -30.0), "size": Vector3(3.0, 1.0, 3.0), "color": Color(0.6, 0.6, 0.65)},
		{"position": Vector3(-1.0, 5.0, -36.0), "size": Vector3(3.0, 1.0, 3.0), "color": Color(0.6, 0.6, 0.65)},
		{"position": Vector3(0.0, 6.5, -44.0), "size": Vector3(6.0, 1.0, 6.0), "color": Color(0.95, 0.8, 0.2)},
	]
	for platform in platforms:
		_add_platform(platform)

	var coin_positions := [
		Vector3(0.0, 1.6, -9.0),
		Vector3(4.0, 2.1, -16.0),
		Vector3(-2.0, 3.6, -23.0),
		Vector3(3.0, 5.1, -30.0),
		Vector3(-1.0, 6.6, -36.0),
		Vector3(0.0, 8.1, -44.0),
	]
	for coin_position in coin_positions:
		var coin := Coin.new()
		coin.position = coin_position
		add_child(coin)

	_player = Player.new()
	_player.position = PLAYER_START
	_player.total_coins = coin_positions.size()
	_player.coins_changed.connect(_on_coins_changed)
	_player.fell.connect(_on_player_fell)
	add_child(_player)

	_add_goal(Vector3(0.0, 7.0, -44.0))


func _add_platform(data: Dictionary) -> void:
	var body := StaticBody3D.new()
	body.position = data["position"]

	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = data["size"]
	box.material = _platform_material(data["color"])
	mesh.mesh = box
	body.add_child(mesh)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = data["size"]
	col.shape = shape
	body.add_child(col)

	add_child(body)


func _platform_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	return mat


func _add_goal(position: Vector3) -> void:
	var goal := Area3D.new()
	goal.position = position

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(4.0, 2.0, 4.0)
	col.shape = shape
	col.position.y = 1.0
	goal.add_child(col)

	goal.body_entered.connect(_on_goal_entered)
	add_child(goal)


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	_score_label = Label.new()
	_score_label.text = "🪙 0 / 0"
	_score_label.position = Vector2(16.0, 16.0)
	_score_label.add_theme_font_size_override("font_size", 32)
	layer.add_child(_score_label)

	_message_label = Label.new()
	_message_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_message_label.add_theme_font_size_override("font_size", 28)
	_message_label.visible = false
	layer.add_child(_message_label)

	_win_label = Label.new()
	_win_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_win_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_win_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_win_label.add_theme_font_size_override("font_size", 48)
	_win_label.visible = false
	layer.add_child(_win_label)

	var controls := Label.new()
	controls.text = "WASD / стрелки — движение   |   Space — прыжок   |   мышь — камера   |   Esc — освободить курсор"
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	controls.offset_left = 16.0
	controls.offset_top = -48.0
	controls.offset_bottom = -16.0
	controls.add_theme_font_size_override("font_size", 18)
	layer.add_child(controls)


func _on_coins_changed(count: int, total: int) -> void:
	_score_label.text = "🪙 %d / %d" % [count, total]


func _on_player_fell() -> void:
	_show_message("Вы упали! Возвращаемся на старт...", 1.5)


func _show_message(text: String, duration: float) -> void:
	_message_label.text = text
	_message_label.visible = true
	await get_tree().create_timer(duration).timeout
	_message_label.visible = false


func _on_goal_entered(body: Node3D) -> void:
	if _finished or not (body is Player):
		return
	_finished = true
	_win_label.text = "🎉 Уровень пройден!\nМонеты: %d / %d" % [_player.coins, _player.total_coins]
	_win_label.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
