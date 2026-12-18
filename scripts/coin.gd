class_name Coin
extends Area3D

const SPIN_SPEED := 2.5


func _ready() -> void:
	body_entered.connect(_on_body_entered)

	var mesh := MeshInstance3D.new()
	var cylinder := CylinderMesh.new()
	cylinder.top_radius = 0.35
	cylinder.bottom_radius = 0.35
	cylinder.height = 0.08
	cylinder.material = _coin_material()
	mesh.mesh = cylinder
	mesh.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	add_child(mesh)

	var col := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = 0.55
	shape.height = 0.9
	col.shape = shape
	add_child(col)


func _coin_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.55, 0.95, 1.0)
	mat.metallic = 0.4
	mat.roughness = 0.15
	mat.emission_enabled = true
	mat.emission = Color(0.2, 0.7, 0.8)
	mat.emission_energy_multiplier = 0.8
	return mat


func _process(delta: float) -> void:
	rotate_y(delta * SPIN_SPEED)


func _on_body_entered(body: Node3D) -> void:
	if body is Player:
		body.collect_coin()
		queue_free()
