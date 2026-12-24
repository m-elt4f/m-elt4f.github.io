extends CharacterBody3D

var game: Node
var move_speed := 3.1
var shovel_held := false
var invulnerability := 0.0
var visual_root: Node3D
var shovel_root: Node3D
var left_leg_pivot: Node3D
var right_leg_pivot: Node3D
var left_arm_pivot: Node3D
var right_arm_pivot: Node3D
var snow_spray: GPUParticles3D
var walk_clock := 0.0
var shovel_clock := 0.0


func _ready() -> void:
	floor_snap_length = 0.28
	floor_max_angle = deg_to_rad(48.0)
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.75
	var collision := CollisionShape3D.new()
	collision.shape = capsule
	collision.position = Vector3(0.0, 0.9, 0.0)
	add_child(collision)
	_build_character()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(game):
		return
	var axis: Vector2 = game.hud.get_movement_vector() if is_instance_valid(game.hud) else Vector2.ZERO
	if axis.length() > 1.0:
		axis = axis.normalized()
	var direction := Vector3(axis.x, 0.0, axis.y)
	direction = direction.rotated(Vector3.UP, deg_to_rad(game.camera_yaw))
	velocity.x = direction.x * move_speed
	velocity.z = direction.z * move_speed
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	var minimum_z := 4.85
	if game.gate_built:
		minimum_z = -4.05
	if game.shed_built:
		minimum_z = -12.2
	if game.lookout_built:
		minimum_z = -19.5
	global_position.x = clampf(global_position.x, -7.0, 7.0)
	global_position.z = clampf(global_position.z, minimum_z, 16.0)

	var keyboard_shovel := Input.is_key_pressed(KEY_SPACE) or Input.is_key_pressed(KEY_E)
	var clear_intensity := 0.0
	if direction.length() > 0.12:
		clear_intensity = 0.72
	if shovel_held or keyboard_shovel:
		clear_intensity = 1.4
	if clear_intensity > 0.0:
		game.snow_field.clear_near(global_position, delta * clear_intensity, 1.55 if clear_intensity > 1.0 else 1.22)
	if is_instance_valid(snow_spray):
		snow_spray.emitting = shovel_held or keyboard_shovel

	if direction.length() > 0.1:
		var facing := atan2(direction.x, direction.z)
		visual_root.rotation.y = lerp_angle(visual_root.rotation.y, facing, delta * 11.0)
		walk_clock += delta * 10.0
		visual_root.position.y = absf(sin(walk_clock * 0.5)) * 0.035
	else:
		visual_root.position.y = lerpf(visual_root.position.y, 0.0, delta * 9.0)
	var gait := sin(walk_clock) * 0.42 if direction.length() > 0.1 else 0.0
	left_leg_pivot.rotation.x = lerpf(left_leg_pivot.rotation.x, gait, delta * 12.0)
	right_leg_pivot.rotation.x = lerpf(right_leg_pivot.rotation.x, -gait, delta * 12.0)
	left_arm_pivot.rotation.x = lerpf(left_arm_pivot.rotation.x, -gait * 0.55, delta * 9.0)
	if shovel_held or keyboard_shovel:
		shovel_clock += delta * 11.0
		shovel_root.rotation.x = -0.22 + sin(shovel_clock) * 0.20
		shovel_root.rotation.z = deg_to_rad(-28.0) + sin(shovel_clock * 0.5) * 0.10
		right_arm_pivot.rotation.x = lerpf(right_arm_pivot.rotation.x, -0.42 + sin(shovel_clock) * 0.20, delta * 12.0)
	else:
		shovel_root.rotation.x = lerpf(shovel_root.rotation.x, 0.0, delta * 7.0)
		shovel_root.rotation.z = lerpf(shovel_root.rotation.z, deg_to_rad(-28.0), delta * 7.0)
		right_arm_pivot.rotation.x = lerpf(right_arm_pivot.rotation.x, gait * 0.55, delta * 9.0)

	if invulnerability > 0.0:
		invulnerability -= delta
		visual_root.visible = fmod(invulnerability, 0.16) > 0.08
	else:
		visual_root.visible = true


func set_shovel_held(is_held: bool) -> void:
	shovel_held = is_held


func push_away_from(source: Vector3) -> void:
	var away := global_position - source
	away.y = 0.0
	if away.length_squared() < 0.01:
		away = Vector3(1.0, 0.0, 1.0)
	global_position += away.normalized() * 1.2
	invulnerability = 1.5


func _build_character() -> void:
	visual_root = Node3D.new()
	add_child(visual_root)

	var navy := _material(Color(0.11, 0.24, 0.39))
	var coat := _material(Color(0.08, 0.48, 0.65))
	var scarf := _material(Color(0.94, 0.39, 0.18))
	var skin := _material(Color(0.91, 0.68, 0.48))
	var boot := _material(Color(0.18, 0.15, 0.17))
	var hat := _material(Color(0.93, 0.51, 0.21))

	var mitten := _material(Color(0.16, 0.24, 0.31))
	var backpack := _material(Color(0.36, 0.23, 0.14))
	var eye := _material(Color(0.09, 0.13, 0.16), 0.45)
	var snow_trim := _material(Color(0.91, 0.96, 0.98), 0.72)

	_add_sphere(visual_root, Vector3(0.0, 1.02, 0.02), Vector3(0.50, 0.64, 0.42), coat)
	_add_sphere(visual_root, Vector3(0.0, 1.72, 0.0), Vector3(0.31, 0.33, 0.30), skin)
	_add_sphere(visual_root, Vector3(0.0, 1.72, 0.10), Vector3(0.35, 0.36, 0.31), coat)
	_add_sphere(visual_root, Vector3(0.0, 1.72, -0.17), Vector3(0.25, 0.27, 0.17), skin)
	_add_sphere(visual_root, Vector3(-0.105, 1.76, -0.309), Vector3(0.040, 0.045, 0.025), eye)
	_add_sphere(visual_root, Vector3(0.105, 1.76, -0.309), Vector3(0.040, 0.045, 0.025), eye)
	_add_sphere(visual_root, Vector3(0.0, 1.68, -0.33), Vector3(0.055, 0.06, 0.05), scarf)
	_add_sphere(visual_root, Vector3(0.0, 1.47, -0.02), Vector3(0.36, 0.16, 0.32), scarf)
	_add_box(visual_root, Vector3(-0.16, 1.28, -0.10), Vector3(0.13, 0.35, 0.13), scarf)
	_add_cylinder(visual_root, Vector3(0.0, 2.03, 0.0), 0.33, 0.14, navy)
	_add_cylinder(visual_root, Vector3(0.0, 2.14, 0.0), 0.29, 0.20, hat)
	_add_sphere(visual_root, Vector3(0.0, 2.28, 0.0), Vector3(0.10, 0.10, 0.10), snow_trim)
	_add_box(visual_root, Vector3(0.0, 0.96, 0.36), Vector3(0.48, 0.55, 0.24), backpack)
	_add_box(visual_root, Vector3(-0.28, 1.12, 0.12), Vector3(0.08, 0.58, 0.10), backpack)
	_add_box(visual_root, Vector3(0.28, 1.12, 0.12), Vector3(0.08, 0.58, 0.10), backpack)
	_add_box(visual_root, Vector3(0.0, 0.86, 0.50), Vector3(0.33, 0.18, 0.05), scarf)

	left_leg_pivot = Node3D.new()
	left_leg_pivot.position = Vector3(-0.18, 0.60, 0.0)
	visual_root.add_child(left_leg_pivot)
	_add_sphere(left_leg_pivot, Vector3(0.0, -0.19, 0.0), Vector3(0.16, 0.31, 0.16), navy)
	_add_box(left_leg_pivot, Vector3(0.0, -0.43, -0.07), Vector3(0.27, 0.17, 0.38), boot)
	right_leg_pivot = Node3D.new()
	right_leg_pivot.position = Vector3(0.18, 0.60, 0.0)
	visual_root.add_child(right_leg_pivot)
	_add_sphere(right_leg_pivot, Vector3(0.0, -0.19, 0.0), Vector3(0.16, 0.31, 0.16), navy)
	_add_box(right_leg_pivot, Vector3(0.0, -0.43, -0.07), Vector3(0.27, 0.17, 0.38), boot)

	left_arm_pivot = Node3D.new()
	left_arm_pivot.position = Vector3(-0.37, 1.28, 0.0)
	visual_root.add_child(left_arm_pivot)
	_add_sphere(left_arm_pivot, Vector3(0.0, -0.15, 0.0), Vector3(0.16, 0.30, 0.17), coat)
	_add_sphere(left_arm_pivot, Vector3(0.0, -0.36, -0.03), Vector3(0.14, 0.14, 0.14), mitten)
	right_arm_pivot = Node3D.new()
	right_arm_pivot.position = Vector3(0.37, 1.28, 0.0)
	visual_root.add_child(right_arm_pivot)
	_add_sphere(right_arm_pivot, Vector3(0.0, -0.15, 0.0), Vector3(0.16, 0.30, 0.17), coat)
	_add_sphere(right_arm_pivot, Vector3(0.0, -0.36, -0.03), Vector3(0.14, 0.14, 0.14), mitten)

	shovel_root = Node3D.new()
	shovel_root.position = Vector3(0.05, -0.34, -0.06)
	shovel_root.rotation.z = deg_to_rad(-28.0)
	right_arm_pivot.add_child(shovel_root)
	_add_box(shovel_root, Vector3(0.0, 0.0, -0.30), Vector3(0.075, 0.88, 0.075), _material(Color(0.38, 0.23, 0.13)))
	_add_box(shovel_root, Vector3(0.0, -0.43, -0.30), Vector3(0.34, 0.10, 0.22), _material(Color(0.69, 0.76, 0.81), 0.38, 0.1))

	snow_spray = GPUParticles3D.new()
	snow_spray.name = "ShovelSnowSpray"
	snow_spray.amount = 24
	snow_spray.lifetime = 0.42
	snow_spray.emitting = false
	snow_spray.position = Vector3(0.0, -0.43, -0.48)
	snow_spray.visibility_aabb = AABB(Vector3(-1.2, -1.0, -1.2), Vector3(2.4, 2.0, 2.4))
	var spray_material := ParticleProcessMaterial.new()
	spray_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	spray_material.emission_sphere_radius = 0.10
	spray_material.direction = Vector3(0.0, 1.0, -1.0)
	spray_material.spread = 48.0
	spray_material.initial_velocity_min = 0.35
	spray_material.initial_velocity_max = 1.15
	spray_material.gravity = Vector3(0.0, -2.4, 0.0)
	spray_material.scale_min = 0.35
	spray_material.scale_max = 0.85
	snow_spray.process_material = spray_material
	var flake := SphereMesh.new()
	flake.radius = 0.045
	flake.height = 0.09
	var flake_material := StandardMaterial3D.new()
	flake_material.albedo_color = Color(0.9, 0.97, 1.0)
	flake_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake.material = flake_material
	snow_spray.draw_pass_1 = flake
	shovel_root.add_child(snow_spray)


func _material(color: Color, roughness := 0.78, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _add_box(parent: Node3D, at: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = dimensions
	mesh_node.mesh = mesh
	mesh_node.material_override = material
	mesh_node.position = at
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mesh_node)
	return mesh_node


func _add_sphere(parent: Node3D, at: Vector3, dimensions: Vector3, material: Material) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	var mesh := SphereMesh.new()
	mesh.radial_segments = 12
	mesh.rings = 8
	mesh_node.mesh = mesh
	mesh_node.scale = dimensions
	mesh_node.material_override = material
	mesh_node.position = at
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mesh_node)
	return mesh_node


func _add_cylinder(parent: Node3D, at: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	mesh_node.mesh = mesh
	mesh_node.material_override = material
	mesh_node.position = at
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mesh_node)
	return mesh_node
