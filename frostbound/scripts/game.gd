extends Node3D

const WorldBuilder = preload("res://scripts/world_builder.gd")
const SnowField = preload("res://scripts/snow_field.gd")
const Player = preload("res://scripts/player.gd")
const HUD = preload("res://scripts/hud.gd")
const Wolf = preload("res://scripts/wolf.gd")
const Wildlife = preload("res://scripts/wildlife.gd")

const SAVE_PATH := "user://trailkeeper_save.json"
const GATE_COST := 8
const SHED_COST := 14
const LODGE_UPGRADE_COST := 20
const LOOKOUT_COST := 28

var world: Node3D
var snow_field: Node3D
var player: CharacterBody3D
var camera: Camera3D
var hud: CanvasLayer
var wildlife: Array[Node3D] = []

var wood := 2
var crystals := 0
var health := 3
var workers := 1
var cleared_count := 0
var cleared_patch_ids: Array[int] = []
var gate_built := false
var shed_built := false
var cabin_upgraded := false
var lookout_built := false
var total_talks := 0
var session_seconds := 0.0
var passive_timer := 0.0
var ui_timer := 0.0
var hit_lock := 0.0
var last_toast := ""
var toast_timer := 0.0
var camera_yaw := 0.0
var camera_zoom := 25.0
var camera_touches: Dictionary = {}
var last_pinch_distance := 0.0


func _ready() -> void:
	_load_game()
	_build_lighting()

	world = WorldBuilder.new()
	world.name = "WinterOutpost"
	add_child(world)
	world.build_world()

	snow_field = SnowField.new()
	snow_field.name = "SnowField"
	add_child(snow_field)
	snow_field.build(self)

	player = Player.new()
	player.name = "Trailkeeper"
	player.game = self
	add_child(player)
	player.global_position = Vector3(0.0, 0.0, 12.0)
	_spawn_wildlife()

	if gate_built:
		world.open_gate()
	if shed_built:
		world.build_shed()
		world.open_north_gate()
		snow_field.add_north_zone()
	if cabin_upgraded:
		world.upgrade_cabin()
	if lookout_built:
		world.build_lookout()
		snow_field.add_ridge_zone()
	elif cabin_upgraded:
		world.show_lookout_marker()
	for index in range(maxi(0, workers - 1)):
		world.add_worker()

	var wolf := Wolf.new()
	wolf.name = "PineWolf"
	wolf.game = self
	wolf.position = Vector3(3.8, 0.0, -8.5)
	add_child(wolf)

	camera = Camera3D.new()
	camera.name = "FollowCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = camera_zoom
	add_child(camera)
	camera.make_current()
	var initial_offset := Vector3(0.0, camera_zoom * 0.78, camera_zoom * 0.62).rotated(Vector3.UP, deg_to_rad(camera_yaw))
	var initial_target := player.global_position + Vector3(0.0, 0.0, -camera_zoom * 0.26).rotated(Vector3.UP, deg_to_rad(camera_yaw))
	camera.global_position = player.global_position + initial_offset
	camera.look_at(initial_target, Vector3.UP)

	hud = HUD.new()
	hud.name = "TrailHUD"
	hud.game = self
	add_child(hud)
	hud.build()
	_update_hud()


func _process(delta: float) -> void:
	session_seconds += delta
	ui_timer += delta
	toast_timer = maxf(0.0, toast_timer - delta)
	hit_lock = maxf(0.0, hit_lock - delta)

	if shed_built:
		passive_timer += delta
		if passive_timer >= 14.0:
			passive_timer = 0.0
			wood += workers
			show_toast("Your crew brought in %d timber." % workers)
			_save_game()

	if is_instance_valid(player) and is_instance_valid(camera):
		camera.size = camera_zoom
		var yaw_radians := deg_to_rad(camera_yaw)
		var look_target := player.global_position + Vector3(0.0, 0.0, -camera_zoom * 0.26).rotated(Vector3.UP, yaw_radians)
		var camera_target := player.global_position + Vector3(0.0, camera_zoom * 0.78, camera_zoom * 0.62).rotated(Vector3.UP, yaw_radians)
		var blend := 1.0 - exp(-delta * 4.0)
		camera.global_position = camera.global_position.lerp(camera_target, blend)
		camera.look_at(look_target, Vector3.UP)

	if ui_timer >= 0.12:
		ui_timer = 0.0
		_update_hud()

	if toast_timer <= 0.0 and is_instance_valid(hud):
		hud.set_toast("")


func _input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			camera_zoom = clampf(camera_zoom - 1.0, 18.0, 32.0)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			camera_zoom = clampf(camera_zoom + 1.0, 18.0, 32.0)
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		camera_yaw -= event.relative.x * 0.25
		camera_zoom = clampf(camera_zoom + event.relative.y * 0.025, 18.0, 32.0)
	elif event is InputEventScreenTouch:
		if event.pressed and _touch_can_control_camera(event.position):
			camera_touches[event.index] = event.position
			if camera_touches.size() == 2:
				last_pinch_distance = _camera_touch_separation()
		elif not event.pressed:
			camera_touches.erase(event.index)
			if camera_touches.size() < 2:
				last_pinch_distance = 0.0
	elif event is InputEventScreenDrag and camera_touches.has(event.index):
		if camera_touches.size() >= 2:
			var other_position := _other_camera_touch(event.index)
			var current_distance: float = event.position.distance_to(other_position)
			if last_pinch_distance > 0.0:
				camera_zoom = clampf(camera_zoom + (last_pinch_distance - current_distance) * 0.025, 18.0, 32.0)
			last_pinch_distance = current_distance
		else:
			camera_yaw -= event.relative.x * 0.25
		camera_touches[event.index] = event.position


func _touch_can_control_camera(position: Vector2) -> bool:
	var viewport_size := get_viewport().get_visible_rect().size
	return position.x > viewport_size.x * 0.42 and position.y > 180.0 and position.y < viewport_size.y * 0.70


func _camera_touch_separation() -> float:
	var keys := camera_touches.keys()
	if keys.size() < 2:
		return 0.0
	return Vector2(camera_touches[keys[0]]).distance_to(Vector2(camera_touches[keys[1]]))


func _other_camera_touch(excluded_index: int) -> Vector2:
	for key in camera_touches.keys():
		if int(key) != excluded_index:
			return camera_touches[key]
	return Vector2.ZERO


func _build_lighting() -> void:
	var environment_node := WorldEnvironment.new()
	var environment := Environment.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.18, 0.34, 0.48)
	sky_material.sky_horizon_color = Color(0.78, 0.87, 0.93)
	sky_material.ground_bottom_color = Color(0.26, 0.37, 0.45)
	sky_material.ground_horizon_color = Color(0.64, 0.75, 0.82)
	sky_material.sun_angle_max = 24.0
	sky_material.sun_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = 0.68
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.adjustment_enabled = true
	environment.adjustment_contrast = 1.10
	environment.adjustment_saturation = 1.0
	environment_node.environment = environment
	add_child(environment_node)

	var sun := DirectionalLight3D.new()
	sun.name = "WinterSun"
	sun.rotation_degrees = Vector3(-52.0, -28.0, -8.0)
	sun.light_color = Color(1.0, 0.91, 0.78)
	sun.light_energy = 1.22
	sun.shadow_enabled = true
	sun.directional_shadow_max_distance = 42.0
	add_child(sun)

	var snowfall := GPUParticles3D.new()
	snowfall.name = "FallingSnow"
	snowfall.amount = 125
	snowfall.lifetime = 7.5
	snowfall.emitting = true
	snowfall.position = Vector3(0.0, 8.0, 0.0)
	var process_material := ParticleProcessMaterial.new()
	process_material.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process_material.emission_box_extents = Vector3(12.0, 4.0, 15.0)
	process_material.direction = Vector3(0.0, -1.0, 0.0)
	process_material.spread = 8.0
	process_material.initial_velocity_min = 0.35
	process_material.initial_velocity_max = 0.95
	process_material.gravity = Vector3(0.12, -0.22, 0.06)
	process_material.scale_min = 0.45
	process_material.scale_max = 0.95
	snowfall.process_material = process_material
	var flake := QuadMesh.new()
	flake.size = Vector2(0.065, 0.065)
	var flake_material := StandardMaterial3D.new()
	flake_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	flake_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flake_material.albedo_color = Color(0.95, 0.99, 1.0, 0.76)
	flake.material = flake_material
	snowfall.draw_pass_1 = flake
	add_child(snowfall)


func _spawn_wildlife() -> void:
	var hare := Wildlife.new()
	hare.name = "SnowshoeHare"
	hare.species = "hare"
	hare.game = self
	hare.position = Vector3(4.6, 0.0, 11.5)
	add_child(hare)
	wildlife.append(hare)
	if shed_built:
		_spawn_deer()


func _spawn_deer() -> void:
	if wildlife.size() > 1:
		return
	var deer := Wildlife.new()
	deer.name = "WhiteTailDeer"
	deer.species = "deer"
	deer.game = self
	deer.position = Vector3(-4.0, 0.0, -8.8)
	add_child(deer)
	wildlife.append(deer)


func clear_snow_patch(patch_id: int, position: Vector3) -> void:
	if cleared_patch_ids.has(patch_id):
		return
	cleared_patch_ids.append(patch_id)
	cleared_count += 1
	wood += 1
	var is_crystal := cleared_count % 4 == 0
	if is_crystal:
		crystals += 1
	world.spawn_pickup(position, is_crystal)
	if cleared_count == 1:
		show_toast("Timber collected. Keep opening a path.")
	elif cleared_count == 6 and not gate_built:
		show_toast("Gate materials ready. Walk to the amber blueprint.")
	_save_game()


func can_build_action() -> bool:
	if not is_instance_valid(player):
		return false
	if not gate_built:
		return wood >= GATE_COST and player.global_position.distance_to(world.gate_site) < 2.8
	if not shed_built:
		return wood >= SHED_COST and player.global_position.distance_to(world.shed_site) < 7.5
	if not cabin_upgraded:
		return wood >= LODGE_UPGRADE_COST and player.global_position.distance_to(world.cabin_site) < 7.5
	if not lookout_built:
		return wood >= LOOKOUT_COST and player.global_position.distance_to(world.lookout_site) < 6.0
	var hire_cost := get_hire_cost()
	return wood >= hire_cost and player.global_position.distance_to(Vector3(0.0, 0.0, 0.0)) < 8.0


func get_build_label() -> String:
	if not gate_built:
		return "BUILD GATE  ·  %d WOOD" % GATE_COST
	if not shed_built:
		return "BUILD SUPPLY SHED  ·  %d WOOD" % SHED_COST
	if not cabin_upgraded:
		return "UPGRADE LODGE  ·  %d WOOD" % LODGE_UPGRADE_COST
	if not lookout_built:
		return "BUILD RIDGE LOOKOUT  ·  %d WOOD" % LOOKOUT_COST
	return "HIRE WORKER  ·  %d WOOD" % get_hire_cost()


func get_hire_cost() -> int:
	return 12 + maxi(0, workers - 1) * 8


func perform_build_action() -> void:
	if not can_build_action():
		if wood < GATE_COST and not gate_built:
			show_toast("Clear more snow to gather timber.")
		else:
			show_toast("Move closer to the build marker.")
		return

	if not gate_built:
		wood -= GATE_COST
		gate_built = true
		world.open_gate()
		show_toast("Gate built. You can enter the camp!")
	elif not shed_built:
		wood -= SHED_COST
		shed_built = true
		world.build_shed()
		world.open_north_gate()
		snow_field.add_north_zone()
		_spawn_deer()
		show_toast("Supply shed ready. The north trail is open!")
	elif not cabin_upgraded:
		wood -= LODGE_UPGRADE_COST
		cabin_upgraded = true
		world.upgrade_cabin()
		world.show_lookout_marker()
		show_toast("Lodge upgraded. A ridge route is marked to the north!")
	elif not lookout_built:
		wood -= LOOKOUT_COST
		lookout_built = true
		world.build_lookout()
		snow_field.add_ridge_zone()
		show_toast("Ridge lookout raised. The upper snowfield is open!")
	else:
		wood -= get_hire_cost()
		workers += 1
		world.add_worker()
		show_toast("A new trail worker joined the camp.")

	_save_game()
	_update_hud()


func get_nearby_worker_name() -> String:
	if not is_instance_valid(player) or not is_instance_valid(world):
		return ""
	for worker in world.workers:
		var worker_node: Node3D = worker.get("node")
		if is_instance_valid(worker_node) and player.global_position.distance_to(worker_node.global_position) < 2.7:
			return str(worker.get("name", "Worker"))
	return ""


func talk_to_worker() -> void:
	var worker_name := get_nearby_worker_name()
	if worker_name.is_empty():
		return
	var now := session_seconds
	var last_time := float(world.worker_talk_times.get(worker_name, -100.0))
	if now - last_time < 12.0:
		show_toast("%s is back out on the trail." % worker_name)
		return
	world.worker_talk_times[worker_name] = now
	total_talks += 1
	wood += 2
	show_toast("%s shared a timber bundle with you." % worker_name)
	_save_game()


func take_damage() -> void:
	if hit_lock > 0.0 or health <= 0:
		return
	hit_lock = 1.5
	health = maxi(0, health - 1)
	show_toast("A pine wolf snapped at you. Keep space!")
	if is_instance_valid(player):
		player.push_away_from(Vector3(3.8, 0.0, -8.5))
	_save_game()
	if health == 0:
		health = 3
		player.global_position = Vector3(0.0, 0.0, 9.0)
		show_toast("The crew helped you recover at camp.")


func show_toast(message: String) -> void:
	last_toast = message
	toast_timer = 2.7
	if is_instance_valid(hud):
		hud.set_toast(message)


func _get_objective() -> String:
	if not gate_built:
		return "CLEAR THE SNOW TO REACH THE GATE"
	if not shed_built:
		return "OPEN THE TRAIL AND STOCK THE CAMP"
	if not cabin_upgraded:
		return "UPGRADE THE LODGE FOR YOUR CREW"
	if not lookout_built:
		return "RAISE THE RIDGE LOOKOUT"
	return "GROW YOUR CREW · KEEP THE TRAIL OPEN"


func _get_progress() -> float:
	if not gate_built:
		return clampf(float(cleared_count) / 6.0, 0.0, 1.0)
	if not shed_built:
		return clampf(float(wood) / float(SHED_COST), 0.0, 1.0)
	if not cabin_upgraded:
		return clampf(float(wood) / float(LODGE_UPGRADE_COST), 0.0, 1.0)
	if not lookout_built:
		return clampf(float(wood) / float(LOOKOUT_COST), 0.0, 1.0)
	return clampf(float(workers) / 5.0, 0.0, 1.0)


func _update_hud() -> void:
	if is_instance_valid(hud):
		hud.update_state({
			"wood": wood,
			"crystals": crystals,
			"workers": workers,
			"health": health,
			"objective": _get_objective(),
			"progress": _get_progress(),
			"progress_text": _get_progress_text(),
			"build_label": get_build_label(),
			"build_enabled": can_build_action(),
			"worker_name": get_nearby_worker_name(),
			"toast": last_toast if toast_timer > 0.0 else ""
		})


func _get_progress_text() -> String:
	if not gate_built:
		return "TRAIL CLEARING  ·  %d / 6" % mini(cleared_count, 6)
	if not shed_built:
		return "SUPPLY SHED  ·  %d / %d WOOD" % [mini(wood, SHED_COST), SHED_COST]
	if not cabin_upgraded:
		return "LODGE UPGRADE  ·  %d / %d WOOD" % [mini(wood, LODGE_UPGRADE_COST), LODGE_UPGRADE_COST]
	if not lookout_built:
		return "RIDGE LOOKOUT  ·  %d / %d WOOD" % [mini(wood, LOOKOUT_COST), LOOKOUT_COST]
	return "CREW  ·  %d WORKER%s" % [workers, "" if workers == 1 else "S"]


func _save_game() -> void:
	var payload := {
		"wood": wood,
		"crystals": crystals,
		"health": health,
		"workers": workers,
		"cleared_patch_ids": cleared_patch_ids,
		"gate_built": gate_built,
		"shed_built": shed_built,
		"cabin_upgraded": cabin_upgraded,
		"lookout_built": lookout_built,
		"total_talks": total_talks
	}
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(payload))


func _load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	if typeof(parsed) != TYPE_DICTIONARY:
		return
	var data: Dictionary = parsed
	cleared_patch_ids.clear()
	wood = maxi(0, int(data.get("wood", wood)))
	crystals = maxi(0, int(data.get("crystals", crystals)))
	health = clampi(int(data.get("health", health)), 1, 3)
	workers = maxi(1, int(data.get("workers", workers)))
	gate_built = bool(data.get("gate_built", false))
	shed_built = bool(data.get("shed_built", false))
	cabin_upgraded = bool(data.get("cabin_upgraded", false))
	lookout_built = bool(data.get("lookout_built", false))
	total_talks = maxi(0, int(data.get("total_talks", 0)))
	var saved_ids: Variant = data.get("cleared_patch_ids", [])
	if saved_ids is Array:
		for value in saved_ids:
			cleared_patch_ids.append(int(value))
	cleared_count = cleared_patch_ids.size()
