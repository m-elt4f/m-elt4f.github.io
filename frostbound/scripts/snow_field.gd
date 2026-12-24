extends Node3D

const TILE_SIZE := 1.42
const SNOW_SHADER := preload("res://assets/shaders/snow_surface.gdshader")

var game: Node
var patches: Array[Dictionary] = []
var next_patch_id := 0
var snow_materials: Array[ShaderMaterial] = []
var base_snow_material: ShaderMaterial
var packed_snow_material: ShaderMaterial


func build(game_ref: Node) -> void:
	game = game_ref
	_make_materials()
	_add_snow_ground(Vector3(0.0, 0.006, 13.0), Vector2(13.0, 17.0), "SouthTrailSnow")
	for row in range(10):
		for column in range(-4, 5):
			_add_patch(Vector3(float(column) * TILE_SIZE, 0.09, 6.0 + float(row) * TILE_SIZE))


func add_north_zone() -> void:
	_add_snow_ground(Vector3(0.0, 0.006, -8.4), Vector2(7.4, 8.4), "NorthTrailSnow")
	for row in range(4):
		for column in range(-2, 3):
			_add_patch(Vector3(float(column) * TILE_SIZE, 0.09, -5.6 - float(row) * TILE_SIZE))


func add_ridge_zone() -> void:
	_add_snow_ground(Vector3(0.0, 0.006, -13.9), Vector2(11.0, 7.6), "RidgeApproachSnow")
	for row in range(5):
		for column in range(-2, 3):
			_add_patch(Vector3(float(column) * TILE_SIZE, 0.09, -11.0 - float(row) * TILE_SIZE))


func _add_snow_ground(center: Vector3, dimensions: Vector2, ground_name: String) -> void:
	var ground := MeshInstance3D.new()
	ground.name = ground_name
	var plane := PlaneMesh.new()
	plane.size = dimensions
	ground.mesh = plane
	ground.position = center
	ground.material_override = base_snow_material
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(ground)


func clear_near(position: Vector3, amount: float, radius: float) -> void:
	var completed: Array[Dictionary] = []
	for patch in patches:
		if bool(patch.get("cleared", false)):
			continue
		var patch_position: Vector3 = patch["position"]
		var distance := Vector2(position.x, position.z).distance_to(Vector2(patch_position.x, patch_position.z))
		if distance > radius:
			continue
		patch["progress"] = minf(1.0, float(patch["progress"]) + amount * (1.0 - distance / maxf(radius, 0.01) * 0.25))
		var snow_mesh: MeshInstance3D = patch["mesh"]
		if is_instance_valid(snow_mesh):
			var height_scale := maxf(0.18, 1.0 - float(patch["progress"]) * 0.78)
			snow_mesh.scale.y = height_scale
			snow_mesh.position.y = 0.03 - 0.03 * (1.0 - height_scale)
			var material := snow_mesh.material_override as ShaderMaterial
			if material != null:
				material.set_shader_parameter("wear", float(patch["progress"]))
		if float(patch["progress"]) >= 1.0:
			patch["cleared"] = true
			completed.append(patch)

	for patch in completed:
		var mesh_node: MeshInstance3D = patch["mesh"]
		if is_instance_valid(mesh_node):
			mesh_node.queue_free()
		_add_packed_snow(patch["position"], int(patch["id"]))
		_spawn_snow_burst(patch["position"])
		game.clear_snow_patch(int(patch["id"]), patch["position"])


func _add_patch(position: Vector3) -> void:
	var patch_id := next_patch_id
	var art_rng := RandomNumberGenerator.new()
	art_rng.seed = 1489 + patch_id * 811
	position.x += art_rng.randf_range(-0.31, 0.31)
	position.z += art_rng.randf_range(-0.31, 0.31)
	var cleared_before: bool = game.cleared_patch_ids.has(patch_id)
	var patch: Dictionary = {
		"id": patch_id,
		"position": position,
		"progress": 1.0 if cleared_before else 0.0,
		"cleared": cleared_before,
		"mesh": null
	}
	if cleared_before:
		_add_packed_snow(position, patch_id)
	else:
		var mesh_node := MeshInstance3D.new()
		mesh_node.name = "SnowDrift_%03d" % patch_id
		mesh_node.mesh = _build_snow_drift(patch_id)
		mesh_node.position = Vector3(position.x, 0.03, position.z)
		mesh_node.material_override = snow_materials[posmod(patch_id, snow_materials.size())].duplicate()
		mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mesh_node.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
		add_child(mesh_node)
		patch["mesh"] = mesh_node
	patches.append(patch)
	next_patch_id += 1


func _build_snow_drift(seed_value: int) -> ArrayMesh:
	const SEGMENTS := 24
	var rng := RandomNumberGenerator.new()
	rng.seed = 7459 + seed_value * 631
	var vertices := PackedVector3Array([Vector3(0.0, 0.071 + rng.randf_range(-0.006, 0.006), 0.0)])
	var normals := PackedVector3Array([Vector3.UP])
	var uvs := PackedVector2Array([Vector2(0.5, 0.5)])
	var radius_scale := rng.randf_range(0.78, 1.16)
	var ring_radii := [0.24 * radius_scale, 0.48 * radius_scale, 0.73 * radius_scale, 0.94 * radius_scale]
	var ring_heights := [0.068, 0.054, 0.031, 0.006]
	for ring_index in range(ring_radii.size()):
		for segment in range(SEGMENTS):
			var angle := TAU * float(segment) / float(SEGMENTS)
			var wobble := rng.randf_range(-0.055, 0.055) if ring_index == 3 else rng.randf_range(-0.025, 0.025)
			var radius: float = float(ring_radii[ring_index]) + wobble
			var height: float = float(ring_heights[ring_index]) + rng.randf_range(-0.006, 0.006)
			var x := cos(angle) * radius
			var z := sin(angle) * radius
			vertices.append(Vector3(x, height, z))
			normals.append(Vector3(cos(angle) * 0.18, 1.0, sin(angle) * 0.18).normalized())
			uvs.append(Vector2(x / 1.7 + 0.5, z / 1.7 + 0.5))
	var bottom_start := vertices.size()
	for segment in range(SEGMENTS):
		var top_vertex: Vector3 = vertices[1 + 3 * SEGMENTS + segment]
		var normal := Vector3(top_vertex.x, 0.0, top_vertex.z).normalized()
		vertices.append(Vector3(top_vertex.x, -0.03, top_vertex.z))
		normals.append(normal)
		uvs.append(Vector2(top_vertex.x / 1.7 + 0.5, top_vertex.z / 1.7 + 0.5))

	var indices := PackedInt32Array()
	for segment in range(SEGMENTS):
		var next := (segment + 1) % SEGMENTS
		var ring_one := 1 + segment
		var ring_one_next := 1 + next
		indices.append_array(PackedInt32Array([0, ring_one, ring_one_next]))
		for ring_index in range(3):
			var inner := 1 + ring_index * SEGMENTS
			var outer := inner + SEGMENTS
			var a := inner + segment
			var b := outer + segment
			var c := outer + next
			var d := inner + next
			indices.append_array(PackedInt32Array([a, c, d, a, b, c]))
		var top := 1 + 3 * SEGMENTS + segment
		var top_next := 1 + 3 * SEGMENTS + next
		var bottom := bottom_start + segment
		var bottom_next := bottom_start + next
		indices.append_array(PackedInt32Array([top, bottom_next, top_next, top, bottom, bottom_next]))

	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _add_packed_snow(position: Vector3, patch_id: int) -> void:
	var packed := MeshInstance3D.new()
	packed.name = "PackedTrail_%03d" % patch_id
	packed.mesh = _build_packed_disc(patch_id)
	packed.position = Vector3(position.x, 0.012, position.z)
	packed.material_override = packed_snow_material
	packed.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	packed.gi_mode = GeometryInstance3D.GI_MODE_DISABLED
	add_child(packed)


func _build_packed_disc(seed_value: int) -> ArrayMesh:
	const SEGMENTS := 24
	var rng := RandomNumberGenerator.new()
	rng.seed = 9203 + seed_value * 257
	var vertices := PackedVector3Array([Vector3.ZERO])
	var normals := PackedVector3Array([Vector3.UP])
	var uvs := PackedVector2Array([Vector2(0.5, 0.5)])
	for segment in range(SEGMENTS):
		var angle := TAU * float(segment) / float(SEGMENTS)
		var radius := 0.84 + rng.randf_range(-0.025, 0.025)
		var x := cos(angle) * radius
		var z := sin(angle) * radius
		vertices.append(Vector3(x, 0.0, z))
		normals.append(Vector3.UP)
		uvs.append(Vector2(x / 1.7 + 0.5, z / 1.7 + 0.5))
	var indices := PackedInt32Array()
	for segment in range(SEGMENTS):
		indices.append_array(PackedInt32Array([0, 1 + (segment + 1) % SEGMENTS, 1 + segment]))
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh


func _spawn_snow_burst(position: Vector3) -> void:
	var burst := GPUParticles3D.new()
	burst.name = "SnowPuff"
	burst.amount = 18
	burst.lifetime = 0.52
	burst.one_shot = true
	burst.explosiveness = 0.95
	burst.position = Vector3(position.x, 0.16, position.z)
	burst.visibility_aabb = AABB(Vector3(-2.0, -1.0, -2.0), Vector3(4.0, 3.0, 4.0))
	var process_material := ParticleProcessMaterial.new()
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	process_material.emission_sphere_radius = 0.26
	process_material.direction = Vector3(0.0, 1.0, 0.0)
	process_material.spread = 72.0
	process_material.initial_velocity_min = 0.75
	process_material.initial_velocity_max = 1.9
	process_material.gravity = Vector3(0.0, -3.4, 0.0)
	process_material.scale_min = 0.55
	process_material.scale_max = 1.05
	burst.process_material = process_material
	var particle_mesh := SphereMesh.new()
	particle_mesh.radius = 0.055
	particle_mesh.height = 0.11
	var particle_material := StandardMaterial3D.new()
	particle_material.albedo_color = Color(0.88, 0.96, 1.0)
	particle_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	particle_mesh.material = particle_material
	burst.draw_pass_1 = particle_mesh
	add_child(burst)
	get_tree().create_timer(0.8).timeout.connect(burst.queue_free)


func _make_materials() -> void:
	var colors := [
		Color(0.84, 0.93, 0.98),
		Color(0.78, 0.89, 0.96),
		Color(0.91, 0.96, 0.99),
		Color(0.81, 0.91, 0.97)
	]
	for color in colors:
		var material := ShaderMaterial.new()
		material.shader = SNOW_SHADER
		material.set_shader_parameter("base_color", color)
		material.set_shader_parameter("shadow_color", Color(0.53, 0.69, 0.80))
		snow_materials.append(material)
	base_snow_material = ShaderMaterial.new()
	base_snow_material.shader = SNOW_SHADER
	base_snow_material.set_shader_parameter("base_color", Color(0.88, 0.95, 0.99))
	base_snow_material.set_shader_parameter("shadow_color", Color(0.65, 0.78, 0.87))
	packed_snow_material = ShaderMaterial.new()
	packed_snow_material.shader = SNOW_SHADER
	packed_snow_material.set_shader_parameter("base_color", Color(0.72, 0.85, 0.92))
	packed_snow_material.set_shader_parameter("shadow_color", Color(0.42, 0.59, 0.70))
	packed_snow_material.set_shader_parameter("wear", 0.92)
