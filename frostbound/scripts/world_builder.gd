extends Node3D

const FoliageBuilder = preload("res://scripts/foliage_builder.gd")
const RockBuilder = preload("res://scripts/rock_builder.gd")
const WOOD_SHADER = preload("res://assets/shaders/wood_grain.gdshader")
const SNOW_SHADER = preload("res://assets/shaders/snow_surface.gdshader")

var gate_site := Vector3(0.0, 0.0, 4.45)
var shed_site := Vector3(-4.2, 0.0, -1.0)
var cabin_site := Vector3(3.3, 0.0, -1.4)
var lookout_site := Vector3(4.4, 0.0, -12.2)
var workers: Array[Dictionary] = []
var worker_talk_times: Dictionary = {}
var gate_root: Node3D
var gate_marker: Node3D
var north_gate_marker: Node3D
var north_gate_root: Node3D
var shed_root: Node3D
var campfire_light: OmniLight3D
var cabin_root: Node3D
var lookout_marker: Node3D
var lookout_root: Node3D
var worker_index := 0
var rng := RandomNumberGenerator.new()

var material_snow: StandardMaterial3D
var material_ice: StandardMaterial3D
var material_wood: StandardMaterial3D
var material_light_wood: StandardMaterial3D
var material_dark_wood: StandardMaterial3D
var material_log_light: ShaderMaterial
var material_log_dark: ShaderMaterial
var material_roof: StandardMaterial3D
var material_wall: StandardMaterial3D
var material_ground: StandardMaterial3D
var material_ground_edge: StandardMaterial3D
var material_base_snow: ShaderMaterial
var material_packed_snow: ShaderMaterial
var material_leaf: StandardMaterial3D
var material_leaf_shadow: StandardMaterial3D
var material_worker_blue: StandardMaterial3D
var material_worker_gold: StandardMaterial3D
var material_worker_green: StandardMaterial3D
var material_skin: StandardMaterial3D


func _ready() -> void:
	rng.seed = 20261224
	material_snow = _mat(Color(0.82, 0.92, 0.97), 0.88)
	material_ice = _mat(Color(0.57, 0.75, 0.85), 0.48)
	material_wood = _mat(Color(0.38, 0.23, 0.14), 0.94)
	material_light_wood = _mat(Color(0.70, 0.45, 0.27), 0.90)
	material_dark_wood = _mat(Color(0.22, 0.16, 0.13), 0.92)
	material_log_light = _wood_mat(Color(0.61, 0.39, 0.23), Color(0.27, 0.16, 0.09))
	material_log_dark = _wood_mat(Color(0.33, 0.22, 0.15), Color(0.11, 0.08, 0.06))
	material_roof = _mat(Color(0.19, 0.34, 0.40), 0.80)
	material_wall = _mat(Color(0.82, 0.67, 0.49), 0.92)
	material_ground = _mat(Color(0.36, 0.43, 0.46), 1.0)
	material_ground_edge = _mat(Color(0.27, 0.36, 0.40), 1.0)
	material_base_snow = ShaderMaterial.new()
	material_base_snow.shader = SNOW_SHADER
	material_base_snow.set_shader_parameter("base_color", Color(0.73, 0.85, 0.91))
	material_base_snow.set_shader_parameter("shadow_color", Color(0.48, 0.64, 0.73))
	material_packed_snow = material_base_snow.duplicate()
	material_packed_snow.set_shader_parameter("base_color", Color(0.65, 0.78, 0.85))
	material_packed_snow.set_shader_parameter("shadow_color", Color(0.38, 0.54, 0.65))
	material_packed_snow.set_shader_parameter("wear", 0.72)
	material_leaf = _mat(Color(0.45, 0.73, 0.83), 0.94)
	material_leaf_shadow = _mat(Color(0.27, 0.49, 0.61), 0.96)
	material_worker_blue = _mat(Color(0.09, 0.38, 0.57), 0.90)
	material_worker_gold = _mat(Color(0.83, 0.42, 0.18), 0.90)
	material_worker_green = _mat(Color(0.28, 0.49, 0.34), 0.92)
	material_skin = _mat(Color(0.84, 0.61, 0.44), 0.92)


func _process(_delta: float) -> void:
	for index in range(workers.size()):
		var worker: Node3D = workers[index]["node"]
		if is_instance_valid(worker):
			worker.position.y = sin(Time.get_ticks_msec() * 0.0018 + float(index) * 1.7) * 0.025
	if is_instance_valid(campfire_light):
		campfire_light.light_energy = 0.9 + sin(Time.get_ticks_msec() * 0.007) * 0.09


func build_world() -> void:
	_add_ground()
	_build_base()
	_build_fence()
	_build_cabin(Vector3(3.3, 0.0, -1.4), 1.0)
	_build_log_stack(Vector3(-4.1, 0.0, -2.3))
	_build_campfire(Vector3(0.2, 0.0, -1.0))
	_add_worker(Vector3(-2.1, 0.0, 1.25), "Mara")
	_build_gate_marker()
	_build_north_gate_marker()
	_build_forest()
	_build_rock_clusters()


func open_gate() -> void:
	if is_instance_valid(gate_marker):
		gate_marker.queue_free()
	gate_root = Node3D.new()
	gate_root.name = "OpenTrailGate"
	gate_root.position = Vector3(0.0, 0.0, 4.15)
	add_child(gate_root)
	_add_box(gate_root, Vector3(-0.78, 0.78, 0.0), Vector3(1.42, 1.32, 0.16), material_light_wood)
	_add_box(gate_root, Vector3(0.78, 0.78, 0.0), Vector3(1.42, 1.32, 0.16), material_light_wood)
	_add_box(gate_root, Vector3(-0.78, 0.78, -0.10), Vector3(0.10, 1.42, 0.22), material_dark_wood)
	_add_box(gate_root, Vector3(0.78, 0.78, -0.10), Vector3(0.10, 1.42, 0.22), material_dark_wood)
	var left_leaf: MeshInstance3D = gate_root.get_child(0)
	var right_leaf: MeshInstance3D = gate_root.get_child(1)
	left_leaf.rotation.y = deg_to_rad(67.0)
	right_leaf.rotation.y = deg_to_rad(-67.0)


func build_shed() -> void:
	if is_instance_valid(shed_root):
		return
	shed_root = Node3D.new()
	shed_root.name = "SupplyShed"
	shed_root.position = shed_site
	shed_root.rotation.y = PI
	add_child(shed_root)
	_add_box(shed_root, Vector3(0.0, 0.14, 0.0), Vector3(3.0, 0.28, 2.45), material_dark_wood)
	for row in range(6):
		var y := 0.38 + float(row) * 0.28
		var front := _add_cylinder(shed_root, Vector3(0.0, y, -1.13), 0.15, 2.9, material_log_light)
		front.rotation.z = deg_to_rad(90.0)
		var back := _add_cylinder(shed_root, Vector3(0.0, y, 1.13), 0.15, 2.9, material_log_light)
		back.rotation.z = deg_to_rad(90.0)
		for side in [-1.0, 1.0]:
			var side_log := _add_cylinder(shed_root, Vector3(side * 1.37, y, 0.0), 0.15, 2.3, material_log_light)
			side_log.rotation.x = deg_to_rad(90.0)
	_add_box(shed_root, Vector3(0.0, 0.79, -1.25), Vector3(0.84, 1.12, 0.12), material_dark_wood)
	for index in range(3):
		_add_box(shed_root, Vector3(0.0, 0.48 + float(index) * 0.31, -1.33), Vector3(0.66, 0.045, 0.05), material_light_wood)
	var shed_roof := _add_box(shed_root, Vector3(0.0, 1.95, 0.0), Vector3(3.45, 0.22, 2.85), material_roof)
	shed_roof.rotation.z = deg_to_rad(-8.0)
	var shed_snow := _add_box(shed_root, Vector3(0.0, 2.09, 0.02), Vector3(3.5, 0.13, 2.9), material_snow)
	shed_snow.rotation.z = deg_to_rad(-8.0)
	_add_box(shed_root, Vector3(-1.50, 0.18, 0.0), Vector3(0.65, 0.22, 0.75), material_snow)
	_build_log_stack(shed_site + Vector3(2.0, 0.0, 1.6))


func upgrade_cabin() -> void:
	if not is_instance_valid(cabin_root):
		return
	var porch := _add_box(cabin_root, Vector3(0.0, 0.15, -1.95), Vector3(2.8, 0.20, 1.05), material_light_wood)
	porch.name = "LodgePorch"
	_add_box(cabin_root, Vector3(0.0, 2.20, -2.08), Vector3(3.05, 0.20, 1.20), material_roof)
	_add_box(cabin_root, Vector3(-1.25, 1.18, -2.38), Vector3(0.14, 2.1, 0.14), material_dark_wood)
	_add_box(cabin_root, Vector3(1.25, 1.18, -2.38), Vector3(0.14, 2.1, 0.14), material_dark_wood)
	var warm_glass := _mat(Color(1.0, 0.67, 0.26), 0.34)
	warm_glass.emission_enabled = true
	warm_glass.emission = Color(0.95, 0.38, 0.08)
	_add_box(cabin_root, Vector3(-1.02, 1.53, -1.49), Vector3(0.40, 0.38, 0.10), warm_glass)
	_add_box(cabin_root, Vector3(1.02, 1.53, -1.49), Vector3(0.40, 0.38, 0.10), warm_glass)
	var lodge_light := OmniLight3D.new()
	lodge_light.name = "LodgeWindowGlow"
	lodge_light.position = Vector3(0.0, 1.7, 2.1)
	lodge_light.light_color = Color(1.0, 0.56, 0.24)
	lodge_light.light_energy = 0.65
	lodge_light.omni_range = 4.5
	cabin_root.add_child(lodge_light)


func open_north_gate() -> void:
	if is_instance_valid(north_gate_marker):
		north_gate_marker.queue_free()
	north_gate_root = Node3D.new()
	north_gate_root.name = "OpenNorthernTrailGate"
	north_gate_root.position = Vector3(0.0, 0.0, -4.6)
	add_child(north_gate_root)
	_add_box(north_gate_root, Vector3(-0.78, 0.78, 0.0), Vector3(1.42, 1.32, 0.16), material_light_wood)
	_add_box(north_gate_root, Vector3(0.78, 0.78, 0.0), Vector3(1.42, 1.32, 0.16), material_light_wood)
	var left_leaf: MeshInstance3D = north_gate_root.get_child(0)
	var right_leaf: MeshInstance3D = north_gate_root.get_child(1)
	left_leaf.rotation.y = deg_to_rad(-67.0)
	right_leaf.rotation.y = deg_to_rad(67.0)


func show_lookout_marker() -> void:
	if is_instance_valid(lookout_root) or is_instance_valid(lookout_marker):
		return
	lookout_marker = Node3D.new()
	lookout_marker.name = "RidgeLookoutBlueprint"
	lookout_marker.position = lookout_site
	add_child(lookout_marker)
	var amber := _mat(Color(1.0, 0.69, 0.23), 0.42)
	amber.emission_enabled = true
	amber.emission = Color(0.80, 0.34, 0.06)
	var disk := _add_cylinder(lookout_marker, Vector3(0.0, 0.06, 0.0), 1.6, 0.12, amber)
	disk.scale = Vector3(1.0, 0.5, 0.82)
	for side in [-1.0, 1.0]:
		_add_box(lookout_marker, Vector3(side * 1.14, 1.55, 0.0), Vector3(0.10, 3.0, 0.10), amber)
		_add_box(lookout_marker, Vector3(0.0, 1.55, side * 1.14), Vector3(0.10, 3.0, 0.10), amber)
	_add_box(lookout_marker, Vector3(0.0, 3.02, 0.0), Vector3(2.5, 0.10, 2.5), amber)


func build_lookout() -> void:
	if is_instance_valid(lookout_root):
		return
	if is_instance_valid(lookout_marker):
		lookout_marker.queue_free()
	lookout_root = Node3D.new()
	lookout_root.name = "RidgeWatchtower"
	lookout_root.position = lookout_site
	add_child(lookout_root)
	for side_x in [-1.0, 1.0]:
		for side_z in [-1.0, 1.0]:
			_add_cylinder(lookout_root, Vector3(side_x * 1.18, 2.05, side_z * 1.18), 0.13, 4.1, material_log_dark)
	_add_box(lookout_root, Vector3(0.0, 3.92, 0.0), Vector3(3.2, 0.25, 3.2), material_light_wood)
	for plank in range(7):
		_add_box(lookout_root, Vector3(-1.40 + float(plank) * 0.47, 4.08, 0.0), Vector3(0.40, 0.08, 3.0), material_light_wood)
	for side in [-1.0, 1.0]:
		var front_rail := _add_cylinder(lookout_root, Vector3(0.0, 4.55, side * 1.18), 0.075, 2.4, material_log_dark)
		front_rail.rotation.z = deg_to_rad(90.0)
		var front_top_rail := _add_cylinder(lookout_root, Vector3(0.0, 4.80, side * 1.18), 0.085, 2.4, material_log_light)
		front_top_rail.rotation.z = deg_to_rad(90.0)
		var side_rail := _add_cylinder(lookout_root, Vector3(side * 1.18, 4.55, 0.0), 0.075, 2.4, material_log_dark)
		side_rail.rotation.x = deg_to_rad(90.0)
		var side_top_rail := _add_cylinder(lookout_root, Vector3(side * 1.18, 4.80, 0.0), 0.085, 2.4, material_log_light)
		side_top_rail.rotation.x = deg_to_rad(90.0)
	for side in [-1.0, 1.0]:
		_add_cylinder(lookout_root, Vector3(-1.62 + side * 0.38, 2.15, 1.48), 0.065, 4.3, material_log_dark)
	for rung in range(10):
		var rung_bar := _add_cylinder(lookout_root, Vector3(-1.62, 0.30 + float(rung) * 0.40, 1.48), 0.045, 0.78, material_log_light)
		rung_bar.rotation.z = deg_to_rad(90.0)
	var roof_left := _add_box(lookout_root, Vector3(-0.85, 5.37, 0.0), Vector3(1.85, 0.16, 3.35), material_roof)
	roof_left.rotation.z = deg_to_rad(28.0)
	var roof_right := _add_box(lookout_root, Vector3(0.85, 5.37, 0.0), Vector3(1.85, 0.16, 3.35), material_roof)
	roof_right.rotation.z = deg_to_rad(-28.0)
	var lookout_snow := _mat(Color(0.84, 0.93, 0.97), 0.86)
	var lookout_snow_left := _add_box(lookout_root, Vector3(-0.85, 5.52, 0.0), Vector3(1.65, 0.10, 3.22), lookout_snow)
	lookout_snow_left.rotation.z = deg_to_rad(28.0)
	var lookout_snow_right := _add_box(lookout_root, Vector3(0.85, 5.52, 0.0), Vector3(1.65, 0.10, 3.22), lookout_snow)
	lookout_snow_right.rotation.z = deg_to_rad(-28.0)
	_add_box(lookout_root, Vector3(0.0, 5.90, 0.0), Vector3(0.25, 0.13, 3.5), material_snow)
	var lantern_material := _mat(Color(1.0, 0.72, 0.28), 0.28)
	lantern_material.emission_enabled = true
	lantern_material.emission = Color(1.0, 0.38, 0.08)
	_add_sphere(lookout_root, Vector3(0.0, 4.62, 0.0), Vector3(0.20, 0.29, 0.20), lantern_material)
	var beacon := OmniLight3D.new()
	beacon.position = Vector3(0.0, 4.65, 0.0)
	beacon.light_color = Color(1.0, 0.58, 0.24)
	beacon.light_energy = 1.4
	beacon.omni_range = 7.0
	lookout_root.add_child(beacon)


func add_worker() -> void:
	worker_index += 1
	var offsets := [Vector3(1.6, 0.0, 1.1), Vector3(-1.0, 0.0, 2.1), Vector3(2.5, 0.0, -1.5), Vector3(-2.8, 0.0, -1.3)]
	var names := ["Ellis", "June", "Niko", "Tess"]
	var at: Vector3 = offsets[posmod(worker_index - 1, offsets.size())]
	var label: String = names[posmod(worker_index - 1, names.size())]
	_add_worker(at, label)


func spawn_pickup(at: Vector3, is_crystal: bool) -> void:
	var pickup := Node3D.new()
	pickup.position = at + Vector3(0.0, 0.36, 0.0)
	add_child(pickup)
	var pickup_mat := _mat(Color(0.34, 0.90, 0.94) if is_crystal else Color(0.74, 0.48, 0.27), 0.34 if is_crystal else 0.80)
	if is_crystal:
		_add_sphere(pickup, Vector3.ZERO, Vector3(0.18, 0.28, 0.18), pickup_mat)
	else:
		var log := _add_cylinder(pickup, Vector3.ZERO, 0.12, 0.55, pickup_mat)
		log.rotation.z = deg_to_rad(90.0)
	var target := at + Vector3(0.0, 1.4, 0.0)
	if is_instance_valid(get_node_or_null("/root/Frostbound/Trailkeeper")):
		target = get_node("/root/Frostbound/Trailkeeper").global_position + Vector3(0.0, 1.0, 0.0)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_CUBIC)
	tween.set_ease(Tween.EASE_OUT)
	tween.tween_property(pickup, "position", target, 0.52)
	tween.tween_callback(pickup.queue_free)


func _add_ground() -> void:
	var floor := _add_box(self, Vector3(0.0, -0.42, 0.0), Vector3(54.0, 0.5, 54.0), material_ground_edge)
	floor.name = "FrozenGround"
	var body := StaticBody3D.new()
	body.name = "GroundCollision"
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(54.0, 0.4, 54.0)
	shape.shape = box
	shape.position = Vector3(0.0, -0.2, 0.0)
	body.add_child(shape)
	add_child(body)


func _build_base() -> void:
	_add_box(self, Vector3(0.0, -0.08, 0.0), Vector3(13.2, 0.16, 9.3), material_ground)
	var snow_floor := _add_box(self, Vector3(0.0, 0.018, 0.0), Vector3(13.0, 0.035, 9.1), material_base_snow)
	snow_floor.name = "CampSnowCover"
	var trail := _add_box(self, Vector3(0.0, 0.042, 1.55), Vector3(2.0, 0.018, 5.7), material_packed_snow)
	trail.name = "PackedSnowTrail"
	var lodge_path := _add_box(self, Vector3(1.82, 0.045, -1.55), Vector3(2.15, 0.018, 1.18), material_packed_snow)
	lodge_path.name = "LodgeApproach"
	for index in range(8):
		var x := -5.2 + float(index) * 1.5
		_add_box(self, Vector3(x, 0.012, -3.9), Vector3(0.54, 0.035, 0.50), material_light_wood)
	var snow_edge := _add_box(self, Vector3(0.0, -0.005, 4.58), Vector3(13.2, 0.05, 0.48), material_snow)
	snow_edge.name = "GateThreshold"


func _build_fence() -> void:
	_build_fence_line(Vector3(-6.4, 0.0, -4.6), Vector3(-1.55, 0.0, -4.6))
	_build_fence_line(Vector3(1.55, 0.0, -4.6), Vector3(6.4, 0.0, -4.6))
	_build_fence_line(Vector3(-6.4, 0.0, -4.6), Vector3(-6.4, 0.0, 4.55))
	_build_fence_line(Vector3(6.4, 0.0, -4.6), Vector3(6.4, 0.0, 4.55))
	_build_fence_line(Vector3(-6.4, 0.0, 4.55), Vector3(-1.55, 0.0, 4.55))
	_build_fence_line(Vector3(1.55, 0.0, 4.55), Vector3(6.4, 0.0, 4.55))
	_add_box(self, Vector3(-1.55, 1.18, 4.55), Vector3(0.18, 1.75, 0.18), material_dark_wood)
	_add_box(self, Vector3(1.55, 1.18, 4.55), Vector3(0.18, 1.75, 0.18), material_dark_wood)


func _build_fence_line(start: Vector3, finish: Vector3) -> void:
	var distance := start.distance_to(finish)
	var direction := (finish - start).normalized()
	var count := maxi(1, int(distance / 0.58))
	for index in range(count + 1):
		var at := start + direction * (distance * float(index) / float(count))
		_add_cylinder(self, at + Vector3(0.0, 0.57, 0.0), 0.105, 1.14, material_log_light)
		_add_sphere(self, at + Vector3(0.0, 1.17, 0.0), Vector3(0.13, 0.12, 0.13), material_light_wood)
	for height in [0.40, 1.03]:
		var rail := _add_cylinder(self, (start + finish) * 0.5 + Vector3(0.0, height, 0.0), 0.085, distance + 0.1, material_log_dark)
		if absf(direction.x) > 0.5:
			rail.rotation.z = deg_to_rad(90.0)
		else:
			rail.rotation.x = deg_to_rad(90.0)


func _build_cabin(at: Vector3, scale_factor: float) -> void:
	cabin_root = Node3D.new()
	cabin_root.name = "PioneerCabin"
	cabin_root.position = at
	cabin_root.rotation.y = PI
	cabin_root.scale = Vector3.ONE * scale_factor
	add_child(cabin_root)
	var cabin := cabin_root
	_add_box(cabin, Vector3(0.0, 0.20, 0.0), Vector3(3.6, 0.40, 3.0), material_dark_wood)
	for row in range(7):
		var y := 0.46 + float(row) * 0.29
		var back_log := _add_cylinder(cabin, Vector3(0.0, y, 1.26), 0.17, 3.42, material_log_light)
		back_log.rotation.z = deg_to_rad(90.0)
		for side in [-1.0, 1.0]:
			var side_log := _add_cylinder(cabin, Vector3(side * 1.60, y, 0.0), 0.17, 2.58, material_log_light)
			side_log.rotation.x = deg_to_rad(90.0)
		if row <= 3:
			for side in [-1.0, 1.0]:
				var door_log := _add_cylinder(cabin, Vector3(side * 1.12, y, -1.26), 0.17, 1.16, material_log_light)
				door_log.rotation.z = deg_to_rad(90.0)
		else:
			var front_log := _add_cylinder(cabin, Vector3(0.0, y, -1.26), 0.17, 3.42, material_log_light)
			front_log.rotation.z = deg_to_rad(90.0)
	_add_box(cabin, Vector3(0.0, 0.91, -1.38), Vector3(0.88, 1.39, 0.12), material_dark_wood)
	for plank in range(4):
		_add_box(cabin, Vector3(-0.31 + float(plank) * 0.20, 0.91, -1.46), Vector3(0.055, 1.27, 0.045), material_light_wood)
	_add_box(cabin, Vector3(0.25, 0.92, -1.51), Vector3(0.07, 0.07, 0.04), material_worker_gold)
	for side in [-1.0, 1.0]:
		_add_box(cabin, Vector3(side * 1.02, 1.62, -1.39), Vector3(0.68, 0.65, 0.10), material_dark_wood)
		_add_box(cabin, Vector3(side * 1.02, 1.62, -1.45), Vector3(0.48, 0.45, 0.045), material_ice)
		_add_box(cabin, Vector3(side * 1.02, 1.62, -1.49), Vector3(0.055, 0.52, 0.035), material_light_wood)
		_add_box(cabin, Vector3(side * 1.02, 1.62, -1.49), Vector3(0.55, 0.055, 0.035), material_light_wood)
	var roof_left := _add_box(cabin, Vector3(-0.91, 2.56, 0.0), Vector3(1.92, 0.24, 3.18), material_roof)
	roof_left.rotation.z = deg_to_rad(31.0)
	var roof_right := _add_box(cabin, Vector3(0.91, 2.56, 0.0), Vector3(1.92, 0.24, 3.18), material_roof)
	roof_right.rotation.z = deg_to_rad(-31.0)
	var roof_snow_color := _mat(Color(0.81, 0.90, 0.95), 0.88)
	var roof_snow_left := _add_box(cabin, Vector3(-0.91, 2.72, 0.0), Vector3(1.70, 0.11, 3.18), roof_snow_color)
	roof_snow_left.rotation.z = deg_to_rad(31.0)
	var roof_snow_right := _add_box(cabin, Vector3(0.91, 2.72, 0.0), Vector3(1.70, 0.11, 3.18), roof_snow_color)
	roof_snow_right.rotation.z = deg_to_rad(-31.0)
	_add_box(cabin, Vector3(0.0, 3.08, 0.0), Vector3(0.32, 0.24, 3.30), material_snow)
	_add_box(cabin, Vector3(-1.1, 3.08, 0.45), Vector3(0.42, 1.0, 0.42), material_dark_wood)
	_add_box(cabin, Vector3(-1.1, 3.61, 0.45), Vector3(0.58, 0.15, 0.58), material_snow)
	_add_box(cabin, Vector3(-1.1, 3.08, 0.45), Vector3(0.27, 0.66, 0.27), material_light_wood)
	for step in range(3):
		_add_box(cabin, Vector3(0.0, 0.16 + float(step) * 0.16, -1.67 - float(step) * 0.24), Vector3(1.05 + float(step) * 0.24, 0.16, 0.34), material_light_wood)


func _build_log_stack(at: Vector3) -> void:
	for row in range(3):
		for column in range(4 - row):
			var x := float(column) * 0.36 + float(row) * 0.18 - 0.54
			var y := 0.18 + float(row) * 0.32
			var log := _add_cylinder(self, at + Vector3(x, y, 0.0), 0.15, 1.25, material_log_light)
			log.rotation.z = deg_to_rad(90.0)
			log.rotation.x = float(column % 2) * 0.08
	for index in range(5):
		var stump := _add_cylinder(self, at + Vector3(-1.0 + float(index) * 0.5, 0.15, 0.9), 0.15, 0.28, material_log_dark)
		stump.rotation.x = deg_to_rad(90.0)


func _build_campfire(at: Vector3) -> void:
	for index in range(8):
		var angle := float(index) * TAU / 8.0
		var stone := _add_sphere(self, at + Vector3(cos(angle) * 0.62, 0.15, sin(angle) * 0.62), Vector3(0.22, 0.16, 0.22), material_ice)
		stone.rotation.y = angle
	var ember_material := _mat(Color(1.0, 0.38, 0.10), 0.55)
	ember_material.emission_enabled = true
	ember_material.emission = Color(1.0, 0.21, 0.04)
	_add_sphere(self, at + Vector3(0.0, 0.34, 0.0), Vector3(0.24, 0.48, 0.23), ember_material)
	campfire_light = OmniLight3D.new()
	campfire_light.position = at + Vector3(0.0, 1.0, 0.0)
	campfire_light.light_color = Color(1.0, 0.52, 0.22)
	campfire_light.light_energy = 0.9
	campfire_light.omni_range = 5.0
	add_child(campfire_light)


func _build_gate_marker() -> void:
	gate_marker = Node3D.new()
	gate_marker.name = "AmberGateBlueprint"
	gate_marker.position = gate_site
	add_child(gate_marker)
	var amber := _mat(Color(1.0, 0.72, 0.26), 0.35)
	amber.emission_enabled = true
	amber.emission = Color(0.7, 0.29, 0.05)
	var platform := _add_cylinder(gate_marker, Vector3(0.0, 0.05, 0.0), 1.25, 0.08, amber)
	platform.scale = Vector3(1.0, 0.5, 0.72)
	_add_box(gate_marker, Vector3(-1.2, 0.76, 0.0), Vector3(0.13, 1.45, 0.13), amber)
	_add_box(gate_marker, Vector3(1.2, 0.76, 0.0), Vector3(0.13, 1.45, 0.13), amber)
	_add_box(gate_marker, Vector3(0.0, 1.48, 0.0), Vector3(2.5, 0.12, 0.13), amber)


func _build_north_gate_marker() -> void:
	north_gate_marker = Node3D.new()
	north_gate_marker.name = "LockedNorthGate"
	north_gate_marker.position = Vector3(0.0, 0.0, -4.6)
	add_child(north_gate_marker)
	var marker := _mat(Color(0.36, 0.66, 0.73), 0.55)
	_add_box(north_gate_marker, Vector3(-1.45, 0.70, 0.0), Vector3(0.14, 1.38, 0.14), marker)
	_add_box(north_gate_marker, Vector3(1.45, 0.70, 0.0), Vector3(0.14, 1.38, 0.14), marker)
	_add_box(north_gate_marker, Vector3(0.0, 1.38, 0.0), Vector3(3.0, 0.14, 0.14), marker)


func _build_forest() -> void:
	for row in range(24):
		var z := -12.0 + float(row) * 1.32
		for side in [-1.0, 1.0]:
			var main_x: float = float(side) * 8.4 + rng.randf_range(-0.30, 0.30)
			if row % 3 != 1:
				_add_tree(Vector3(main_x, 0.0, z + rng.randf_range(-0.25, 0.25)), rng.randf_range(0.84, 1.16))
			if row % 2 == 0:
				_add_tree(Vector3(side * rng.randf_range(10.0, 11.9), 0.0, z + 0.55), rng.randf_range(0.82, 1.12))
	for column in range(18):
		var x := -10.5 + float(column) * 1.24 + rng.randf_range(-0.15, 0.15)
		if absf(x) > 6.0:
			_add_tree(Vector3(x, 0.0, -14.3 + rng.randf_range(-0.4, 0.4)), rng.randf_range(0.88, 1.30))
		if column % 2 == 0:
			_add_tree(Vector3(x + 0.35, 0.0, 17.3 + rng.randf_range(-0.45, 0.45)), rng.randf_range(0.80, 1.15))
	for index in range(5):
		_add_tree(Vector3(-9.0 + float(index) * 2.1, 0.0, -7.7 + rng.randf_range(-0.4, 0.4)), rng.randf_range(0.9, 1.2))
	for index in range(5):
		_add_tree(Vector3(-8.6 + float(index) * 2.0, 0.0, 8.0 + rng.randf_range(-0.4, 0.4)), rng.randf_range(0.9, 1.2))


func _add_tree(at: Vector3, scale_factor: float) -> void:
	var tree := Node3D.new()
	tree.name = "SnowLadenSpruce"
	tree.position = at
	tree.scale = Vector3.ONE * scale_factor
	add_child(tree)
	var foliage := MeshInstance3D.new()
	foliage.name = "LayeredSpruceBoughs"
	foliage.mesh = FoliageBuilder.create_spruce(rng.randi())
	var foliage_material := StandardMaterial3D.new()
	foliage_material.vertex_color_use_as_albedo = true
	foliage_material.albedo_color = Color.WHITE
	foliage_material.roughness = 0.91
	foliage_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	foliage.material_override = foliage_material
	foliage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	tree.add_child(foliage)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var trunk_shape := CylinderShape3D.new()
	trunk_shape.radius = 0.43
	trunk_shape.height = 2.6
	shape.shape = trunk_shape
	shape.position.y = 1.3
	body.add_child(shape)
	tree.add_child(body)


func _build_rock_clusters() -> void:
	var rock_material := StandardMaterial3D.new()
	rock_material.vertex_color_use_as_albedo = true
	rock_material.albedo_color = Color.WHITE
	rock_material.roughness = 0.94
	rock_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var clusters := [Vector3(-7.8, 0.0, -9.6), Vector3(7.7, 0.0, -6.4), Vector3(-8.0, 0.0, 1.2), Vector3(8.2, 0.0, 8.8), Vector3(-7.6, 0.0, 15.8), Vector3(7.4, 0.0, -17.2)]
	for cluster_index in range(clusters.size()):
		var cluster := Node3D.new()
		cluster.name = "SnowRockCluster_%02d" % cluster_index
		cluster.position = clusters[cluster_index]
		cluster.rotation.y = rng.randf_range(0.0, TAU)
		add_child(cluster)
		for rock_index in range(3):
			var radius := rng.randf_range(0.43, 0.76)
			var height := rng.randf_range(0.42, 0.78)
			var boulder := MeshInstance3D.new()
			boulder.name = "SnowCappedBoulder"
			boulder.mesh = RockBuilder.create_boulder(rng.randi(), radius, height)
			boulder.material_override = rock_material
			boulder.position = Vector3(rng.randf_range(-0.58, 0.58), 0.0, rng.randf_range(-0.52, 0.52))
			boulder.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			cluster.add_child(boulder)


func _add_worker(at: Vector3, worker_name: String) -> void:
	var worker := Node3D.new()
	worker.name = "Worker_%s" % worker_name
	worker.position = at
	add_child(worker)
	var jacket: Material = material_worker_blue if worker_index % 2 == 0 else material_worker_green
	_add_sphere(worker, Vector3(0.0, 0.91, 0.0), Vector3(0.36, 0.49, 0.30), jacket)
	_add_sphere(worker, Vector3(0.0, 1.45, 0.0), Vector3(0.25, 0.26, 0.25), material_skin)
	_add_cylinder(worker, Vector3(0.0, 1.67, 0.0), 0.27, 0.18, material_worker_gold)
	_add_box(worker, Vector3(-0.13, 0.34, 0.0), Vector3(0.18, 0.47, 0.20), material_dark_wood)
	_add_box(worker, Vector3(0.13, 0.34, 0.0), Vector3(0.18, 0.47, 0.20), material_dark_wood)
	workers.append({"node": worker, "name": worker_name})


func _add_cone(parent: Node3D, at: Vector3, radius: float, height: float, material: Material) -> MeshInstance3D:
	var mesh_node := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.02
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 7
	mesh_node.mesh = mesh
	mesh_node.material_override = material
	mesh_node.position = at
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mesh_node)
	return mesh_node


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
	mesh.radial_segments = 10
	mesh.rings = 6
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
	mesh.radial_segments = 14
	mesh_node.mesh = mesh
	mesh_node.material_override = material
	mesh_node.position = at
	mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(mesh_node)
	return mesh_node


func _wood_mat(base: Color, dark: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = WOOD_SHADER
	material.set_shader_parameter("base_color", base)
	material.set_shader_parameter("dark_color", dark)
	return material


func _mat(color: Color, roughness: float, metallic := 0.0) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material
