extends Node3D

var game: Node
var species := "hare"
var home_position := Vector3.ZERO
var roam_target := Vector3.ZERO
var roam_clock := 0.0
var move_speed := 0.65
var rng := RandomNumberGenerator.new()
var body_root: Node3D


func _ready() -> void:
	rng.randomize()
	home_position = global_position
	roam_target = home_position
	body_root = Node3D.new()
	add_child(body_root)
	if species == "deer":
		_build_deer()
	else:
		_build_hare()


func _process(delta: float) -> void:
	if not is_instance_valid(game) or not is_instance_valid(game.player):
		return
	roam_clock -= delta
	var player_position: Vector3 = game.player.global_position
	var away := global_position - player_position
	away.y = 0.0
	if away.length() < 3.2:
		roam_target = global_position + away.normalized() * 5.0
		roam_target.x = clampf(roam_target.x, home_position.x - 5.0, home_position.x + 5.0)
		roam_target.z = clampf(roam_target.z, home_position.z - 5.0, home_position.z + 5.0)
		move_speed = 3.4 if species == "deer" else 4.2
		roam_clock = 0.8
	elif roam_clock <= 0.0:
		roam_target = home_position + Vector3(rng.randf_range(-2.7, 2.7), 0.0, rng.randf_range(-2.7, 2.7))
		move_speed = 0.65 if species == "deer" else 0.85
		roam_clock = rng.randf_range(2.0, 5.0)

	var direction := roam_target - global_position
	direction.y = 0.0
	if direction.length() > 0.12:
		direction = direction.normalized()
		global_position += direction * move_speed * delta
		body_root.rotation.y = lerp_angle(body_root.rotation.y, atan2(direction.x, direction.z), delta * 5.0)
		body_root.position.y = absf(sin(Time.get_ticks_msec() * 0.012)) * (0.08 if move_speed > 1.0 else 0.025)
	else:
		body_root.position.y = lerpf(body_root.position.y, 0.0, delta * 4.0)


func _build_hare() -> void:
	var fur := _mat(Color(0.76, 0.84, 0.86), 0.96)
	var belly := _mat(Color(0.94, 0.97, 0.98), 0.92)
	var inner_ear := _mat(Color(0.82, 0.47, 0.48), 0.8)
	var eye := _mat(Color(0.10, 0.17, 0.22), 0.4)
	_add_sphere(body_root, Vector3(0.0, 0.42, 0.0), Vector3(0.52, 0.39, 0.34), fur)
	_add_sphere(body_root, Vector3(0.0, 0.66, -0.25), Vector3(0.28, 0.27, 0.25), belly)
	_add_sphere(body_root, Vector3(0.0, 0.56, 0.28), Vector3(0.18, 0.18, 0.18), belly)
	_add_sphere(body_root, Vector3(0.0, 0.85, -0.38), Vector3(0.26, 0.24, 0.24), fur)
	_add_sphere(body_root, Vector3(-0.12, 0.90, -0.58), Vector3(0.045, 0.05, 0.035), eye)
	_add_sphere(body_root, Vector3(0.12, 0.90, -0.58), Vector3(0.045, 0.05, 0.035), eye)
	_add_sphere(body_root, Vector3(0.0, 0.79, -0.60), Vector3(0.065, 0.05, 0.05), inner_ear)
	for side in [-1.0, 1.0]:
		var ear := _add_box(body_root, Vector3(side * 0.13, 1.16, -0.33), Vector3(0.14, 0.52, 0.11), fur)
		ear.rotation.z = side * deg_to_rad(-11.0)
		var inner := _add_box(body_root, Vector3(side * 0.13, 1.17, -0.395), Vector3(0.075, 0.36, 0.025), inner_ear)
		inner.rotation.z = side * deg_to_rad(-11.0)
		_add_sphere(body_root, Vector3(side * 0.18, 0.25, -0.02), Vector3(0.14, 0.17, 0.19), fur)


func _build_deer() -> void:
	var fur := _mat(Color(0.43, 0.29, 0.20), 0.94)
	var light_fur := _mat(Color(0.78, 0.67, 0.52), 0.92)
	var hoof := _mat(Color(0.17, 0.14, 0.13), 0.78)
	var antler := _mat(Color(0.73, 0.62, 0.43), 0.88)
	var eye := _mat(Color(0.08, 0.11, 0.13), 0.4)
	_add_sphere(body_root, Vector3(0.0, 1.06, 0.0), Vector3(0.74, 0.48, 0.38), fur)
	_add_sphere(body_root, Vector3(0.0, 1.33, -0.12), Vector3(0.37, 0.55, 0.29), fur)
	_add_sphere(body_root, Vector3(0.0, 1.65, -0.33), Vector3(0.30, 0.29, 0.25), light_fur)
	_add_sphere(body_root, Vector3(0.0, 1.55, -0.53), Vector3(0.16, 0.14, 0.16), light_fur)
	for side in [-1.0, 1.0]:
		_add_sphere(body_root, Vector3(side * 0.17, 1.69, -0.50), Vector3(0.045, 0.055, 0.035), eye)
		_add_segment(body_root, Vector3(side * 0.22, 1.82, -0.34), Vector3(side * 0.37, 2.25, -0.32), 0.045, antler)
		_add_segment(body_root, Vector3(side * 0.37, 2.09, -0.32), Vector3(side * 0.57, 2.19, -0.32), 0.032, antler)
		_add_segment(body_root, Vector3(side * 0.34, 2.14, -0.32), Vector3(side * 0.30, 2.32, -0.32), 0.032, antler)
		for leg_z in [-0.24, 0.23]:
			var leg_x: float = float(side) * 0.39
			_add_segment(body_root, Vector3(leg_x, 0.90, leg_z), Vector3(leg_x, 0.18, leg_z), 0.075, fur)
			_add_sphere(body_root, Vector3(leg_x, 0.10, leg_z - 0.025), Vector3(0.11, 0.10, 0.15), hoof)
	_add_sphere(body_root, Vector3(0.0, 1.18, 0.37), Vector3(0.15, 0.14, 0.12), light_fur)


func _add_segment(parent: Node3D, start: Vector3, finish: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var segment := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius * 0.75
	mesh.bottom_radius = radius
	mesh.height = start.distance_to(finish)
	mesh.radial_segments = 8
	segment.mesh = mesh
	segment.material_override = material
	segment.position = (start + finish) * 0.5
	segment.quaternion = Quaternion(Vector3.UP, (finish - start).normalized())
	parent.add_child(segment)
	return segment


func _add_box(parent: Node3D, at: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	node.mesh = mesh
	node.position = at
	node.material_override = material
	parent.add_child(node)
	return node


func _add_sphere(parent: Node3D, at: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 8
	node.mesh = mesh
	node.position = at
	node.scale = dimensions
	node.material_override = material
	parent.add_child(node)
	return node


func _mat(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	return material
