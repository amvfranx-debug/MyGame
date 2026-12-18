extends Node3D

const PLAYER_START := Vector3(0.0, 1.2, 4.0)

const CYCLOPEAN := Color(0.16, 0.2, 0.18)
const STONE := Color(0.26, 0.3, 0.28)
const STONE_DARK := Color(0.2, 0.24, 0.22)
const MOSS := Color(0.12, 0.38, 0.32)
const ICE := Color(0.72, 0.78, 0.84)
const ELDER_GOLD := Color(0.75, 0.85, 0.4)

var _player: Player
var _score_label: Label
var _message_label: Label
var _win_label: Label
var _finished := false


func _ready() -> void:
	_build_environment()
	_build_level()
	_build_hud()
	_show_message("Антарктида, 1931.\nЭкспедиция Мискатоникского университета\nнайдена мёртвой. Вы — последняя, кто ушёл в город Древних...", 5.0)


func _build_environment() -> void:
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.02, 0.05, 0.09)
	sky_material.sky_horizon_color = Color(0.35, 0.5, 0.55)
	sky_material.ground_bottom_color = Color(0.05, 0.08, 0.09)
	sky_material.ground_horizon_color = Color(0.4, 0.55, 0.58)
	var sky := Sky.new()
	sky.sky_material = sky_material

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.fog_enabled = true
	environment.fog_light_color = Color(0.45, 0.6, 0.62)
	environment.fog_density = 0.012

	var world_environment := WorldEnvironment.new()
	world_environment.environment = environment
	add_child(world_environment)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-22.0, 30.0, 0.0)
	sun.light_energy = 0.9
	sun.light_color = Color(0.7, 0.85, 1.0)
	sun.shadow_enabled = true
	add_child(sun)


func _build_level() -> void:
	_add_platform(Vector3(0.0, -0.5, -2.0), Vector3(44.0, 1.0, 100.0), ICE)

	_add_platform(Vector3(0.0, 0.4, -4.0), Vector3(6.0, 0.8, 2.0), STONE)
	_add_platform(Vector3(0.0, 1.2, -6.0), Vector3(6.0, 0.8, 2.0), STONE)
	_add_platform(Vector3(0.0, 2.0, -8.0), Vector3(6.0, 0.8, 2.0), STONE)

	_add_platform(Vector3(0.0, 2.75, -14.0), Vector3(4.0, 0.7, 10.0), CYCLOPEAN)
	_add_column(Vector3(-2.4, 0.0, -10.5), 0.45, 4.5)
	_add_column(Vector3(2.4, 0.0, -10.5), 0.45, 4.5)
	_add_column(Vector3(-2.4, 0.0, -13.5), 0.45, 4.5)
	_add_column(Vector3(2.4, 0.0, -13.5), 0.45, 2.5, true)
	_add_column(Vector3(-2.4, 0.0, -16.5), 0.45, 2.0, true)
	_add_column(Vector3(2.4, 0.0, -16.5), 0.45, 4.5)

	_add_platform(Vector3(2.5, 3.0, -25.0), Vector3(4.0, 0.7, 8.0), MOSS)
	_add_platform(Vector3(-1.5, 3.25, -34.0), Vector3(4.0, 0.7, 6.0), STONE_DARK)
	_add_platform(Vector3(2.5, 3.5, -43.0), Vector3(4.0, 0.7, 6.0), STONE)

	_add_column(Vector3(-6.0, 0.0, -10.0), 0.5, 2.0, true)
	_add_column(Vector3(6.5, 0.0, -16.0), 0.5, 3.0, true)
	_add_column(Vector3(-7.0, 0.0, -24.0), 0.5, 1.5, true)
	_add_column(Vector3(6.0, 0.0, -30.0), 0.5, 2.5, true)
	_add_column(Vector3(-6.5, 0.0, -38.0), 0.5, 2.0, true)

	_add_platform(Vector3(0.0, 3.9, -49.0), Vector3(10.0, 7.8, 1.0), STONE_DARK)

	_add_platform(Vector3(0.0, 7.45, -56.0), Vector3(10.0, 0.7, 10.0), CYCLOPEAN)
	_add_column(Vector3(-4.0, 0.0, -53.0), 0.5, 7.1)
	_add_column(Vector3(4.0, 0.0, -53.0), 0.5, 7.1)
	_add_column(Vector3(-4.0, 0.0, -59.0), 0.5, 7.1, true)
	_add_column(Vector3(4.0, 0.0, -59.0), 0.5, 7.1, true)

	_add_idol(Vector3(0.0, 7.8, -57.0))

	var coin_positions := [
		Vector3(0.0, 2.7, -6.0),
		Vector3(0.0, 4.2, -12.0),
		Vector3(0.0, 4.2, -17.0),
		Vector3(0.5, 4.6, -30.0),
		Vector3(-1.5, 4.7, -34.0),
		Vector3(2.5, 4.95, -43.0),
		Vector3(0.0, 8.9, -49.0),
		Vector3(0.0, 8.9, -54.0),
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


func _add_platform(position: Vector3, size: Vector3, color: Color) -> void:
	var body := StaticBody3D.new()
	body.position = position

	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	box.material = _material(color)
	mesh.mesh = box
	body.add_child(mesh)

	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)

	add_child(body)


func _add_column(base: Vector3, radius: float, height: float, broken := false) -> void:
	var body := StaticBody3D.new()
	body.position = base + Vector3(0.0, height / 2.0, 0.0)

	var mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = radius
	cylinder.bottom_radius = radius * 1.15
	cylinder.height = height
	cylinder.material = _material(STONE if not broken else STONE_DARK)
	mesh.mesh = cylinder
	if broken:
		mesh.rotation_degrees = Vector3(0.0, 0.0, 4.0)
	body.add_child(mesh)

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = height
	col.shape = shape
	body.add_child(col)

	if not broken:
		var capital := MeshInstance3D.new()
		var cap_box := BoxMesh.new()
		var cap_size := radius * 2.6
		cap_box.size = Vector3(cap_size, 0.25, cap_size)
		cap_box.material = _material(STONE_DARK)
		capital.mesh = cap_box
		capital.position.y = height / 2.0 + 0.12
		body.add_child(capital)

	add_child(body)


func _add_idol(base: Vector3) -> void:
	_add_platform(base + Vector3(0.0, 0.5, 0.0), Vector3(2.0, 1.0, 2.0), STONE_DARK)

	var idol := MeshInstance3D.new()
	var sphere := SphereMesh.new()
	sphere.radius = 0.5
	sphere.height = 1.0
	var idol_material := StandardMaterial3D.new()
	idol_material.albedo_color = ELDER_GOLD
	idol_material.metallic = 0.6
	idol_material.roughness = 0.3
	idol_material.emission_enabled = true
	idol_material.emission = Color(0.3, 0.9, 0.5)
	idol_material.emission_energy_multiplier = 1.5
	idol.mesh = sphere
	idol.material_override = idol_material
	idol.position = base + Vector3(0.0, 1.5, 0.0)
	add_child(idol)

	var light := OmniLight3D.new()
	light.position = base + Vector3(0.0, 2.0, 0.0)
	light.light_color = Color(0.4, 1.0, 0.6)
	light.light_energy = 2.0
	light.omni_range = 10.0
	add_child(light)

	var goal := Area3D.new()
	goal.position = base + Vector3(0.0, 1.5, 0.0)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(2.4, 2.0, 2.4)
	col.shape = shape
	goal.add_child(col)
	goal.body_entered.connect(_on_goal_entered)
	add_child(goal)


func _material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	return mat


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	_score_label = Label.new()
	_score_label.text = "🔮 0 / 0"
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
	controls.text = "WASD / стрелки — движение   |   Shift — бег   |   Space — прыжок   |   Ctrl — кувырок   |   W у стены — схватиться за уступ   |   Esc — курсор"
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	controls.offset_left = 16.0
	controls.offset_top = -48.0
	controls.offset_bottom = -16.0
	controls.add_theme_font_size_override("font_size", 16)
	layer.add_child(controls)

	var build_tag := Label.new()
	build_tag.text = "сборка B4"
	build_tag.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	build_tag.offset_left = -140.0
	build_tag.offset_top = 16.0
	build_tag.offset_right = -16.0
	build_tag.add_theme_font_size_override("font_size", 16)
	build_tag.modulate = Color(1.0, 1.0, 1.0, 0.6)
	layer.add_child(build_tag)


func _on_coins_changed(count: int, total: int) -> void:
	_score_label.text = "🔮 %d / %d" % [count, total]


func _on_player_fell() -> void:
	_show_message("Бездна города приняла вас... но вы снова наверху.", 1.5)


func _show_message(text: String, duration: float) -> void:
	_message_label.text = text
	_message_label.visible = true
	await get_tree().create_timer(duration).timeout
	_message_label.visible = false


func _on_goal_entered(body: Node3D) -> void:
	if _finished or not (body is Player):
		return
	_finished = true
	_win_label.text = "🜏 Идол Древних у вас в руках.\nОсколки: %d / %d\nЛучше не смотреть на него слишком долго..." % [
		_player.coins, _player.total_coins
	]
	_win_label.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
