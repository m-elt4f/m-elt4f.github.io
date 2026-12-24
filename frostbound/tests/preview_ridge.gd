extends SceneTree

const Game = preload("res://scripts/game.gd")


func _initialize() -> void:
	call_deferred("_prepare_preview")


func _prepare_preview() -> void:
	var game := Game.new()
	root.add_child(game)
	await process_frame

	game.gate_built = true
	if not is_instance_valid(game.world.gate_root):
		game.world.open_gate()
	game.shed_built = true
	if not is_instance_valid(game.world.shed_root):
		game.world.build_shed()
	if not is_instance_valid(game.world.north_gate_root):
		game.world.open_north_gate()
	if game.snow_field.patches.size() < 110:
		game.snow_field.add_north_zone()
	if not game.cabin_upgraded:
		game.cabin_upgraded = true
		game.world.upgrade_cabin()
	game.lookout_built = true
	if not is_instance_valid(game.world.lookout_root):
		game.world.build_lookout()
	if game.snow_field.patches.size() < 135:
		game.snow_field.add_ridge_zone()
	game._spawn_deer()
	game.wood = 36
	game.crystals = 4
	while game.world.workers.size() < 2:
		game.world.add_worker()
	game.workers = game.world.workers.size()
	game.player.global_position = Vector3(1.0, 0.0, -14.5)
	game.camera_zoom = 18.0
	game.camera_yaw = 0.0
	game.camera.size = game.camera_zoom
	var look_target := Vector3(4.4, 2.2, -12.2)
	game.camera.global_position = look_target + Vector3(0.0, 13.5, 17.0)
	game.camera.look_at(look_target, Vector3.UP)
	game.set_process(false)
	game.player.set_physics_process(false)
	game.last_toast = ""
	game.toast_timer = 0.0
	game._update_hud()
	print("RIDGE PREVIEW READY")
