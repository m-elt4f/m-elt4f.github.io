extends Node3D

var game: Node
var home := Vector3(3.8, 0.0, -8.5)
var orbit_clock := 0.0
var attack_timer := 0.0
var model: Node3D


func _ready() -> void:
	home = position
	_build_model()


func _process(delta: float) -> void:
	orbit_clock += delta
	attack_timer = maxf(0.0, attack_timer - delta)
	var target := home + Vector3(sin(orbit_clock * 0.45) * 0.7, 0.0, cos(orbit_clock * 0.35) * 0.6)
	if is_instance_valid(game) and game.shed_built and is_instance_valid(game.player):
		var player_position: Vector3 = game.player.global_position
		var distance := Vector2(player_position.x - global_position.x, player_position.z - global_position.z).length()
		if distance < 6.2:
			target = player_position + (global_position - player_position).normalized() * 1.6
			if distance < 1.7 and attack_timer <= 0.0:
				attack_timer = 2.6
				game.take_damage()
	var flat_direction := target - global_position
	flat_direction.y = 0.0
	if flat_direction.length() > 0.08:
		global_position += flat_direction.normalized() * delta * 1.05
		model.rotation.y = lerp_angle(model.rotation.y, atan2(flat_direction.x, flat_direction.z), delta * 4.0)
	model.position.y = absf(sin(orbit_clock * 8.0)) * 0.045


func _build_model() -> void:
	model = Node3D.new()
	add_child(model)
	var pelt := _mat(Color(0.75, 0.82, 0.86), 0.90)
	var shadow_pelt := _mat(Color(0.48, 0.58, 0.65), 0.92)
	var eye_mat := _mat(Color(0.10, 0.15, 0.19), 0.42)
	var body := _sphere(model, Vector3(0.0, 0.69, 0.0), Vector3(0.75, 0.47, 0.39), pelt)
	body.rotation.x = deg_to_rad(8.0)
	_sphere(model, Vector3(0.0, 0.95, -0.55), Vector3(0.36, 0.32, 0.33), pelt)
	_sphere(model, Vector3(0.0, 0.80, -0.83), Vector3(0.24, 0.18, 0.24), pelt)
	for side in [-1.0, 1.0]:
		_sphere(model, Vector3(side * 0.23, 0.83, -0.72), Vector3(0.06, 0.07, 0.06), eye_mat)
		var ear := _cone(model, Vector3(side * 0.21, 1.24, -0.58), 0.13, 0.34, shadow_pelt)
		ear.rotation.z = side * deg_to_rad(-15.0)
		for leg_index in range(2):
			var z := -0.28 + float(leg_index) * 0.62
			var leg := _cylinder(model, Vector3(side * 0.43, 0.30, z), 0.13, 0.56, shadow_pelt)
			leg.rotation.x = deg_to_rad(4.0)
	var tail := _cone(model, Vector3(0.0, 0.78, 0.52), 0.17, 0.52, pelt)
	tail.rotation.x = deg_to_rad(-90.0)


func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material


func _sphere(parent: Node3D, at: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 8
	node.mesh = mesh
	node.scale = dimensions
	node.position = at
	node.material_override = material
	parent.add_child(node)
	return node


func _cylinder(parent: Node3D, at: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 8
	node.mesh = mesh
	node.position = at
	node.material_override = material
	parent.add_child(node)
	return node


func _cone(parent: Node3D, at: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.0
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 7
	node.mesh = mesh
	node.position = at
	node.material_override = material
	parent.add_child(node)
	return node
