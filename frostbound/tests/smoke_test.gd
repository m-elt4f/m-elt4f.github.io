extends SceneTree

const Game = preload("res://scripts/game.gd")
const SAVE_PATH := "user://trailkeeper_save.json"

var passed := 0


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(SAVE_PATH))
	var game := Game.new()
	root.add_child(game)
	await process_frame
	if not _expect(game.wood == 2 and game.workers == 1, "fresh profile starts with 2 timber and 1 worker"):
		return
	if not _expect(game.snow_field.patches.size() == 90, "starting snowfield contains 90 clearable patches"):
		return
	if not _expect(game.wildlife.size() == 1 and game.wildlife[0].species == "hare", "snowshoe hare spawns in the starting forest"):
		return
	var saved_ui_size: Vector2 = game.hud.root.size
	game.hud.root.size = Vector2(390.0, 844.0)
	game.hud.header_panel.size = Vector2(358.0, 154.0)
	game.hud._layout_controls()
	var touch_controls_fit: bool = game.hud.shovel_button.position.x + game.hud.shovel_button.size.x <= 390.0 and game.hud.build_button.position.x + game.hud.build_button.size.x <= 390.0
	if not _expect(touch_controls_fit, "touch controls fit a narrow portrait viewport"):
		return
	game.hud.root.size = saved_ui_size
	game.hud.header_panel.size = Vector2(saved_ui_size.x - 32.0, 154.0)
	game.hud._layout_controls()

	var first_patch: Dictionary = game.snow_field.patches[0]
	var cleared_before: int = game.cleared_count
	var wood_before: int = game.wood
	game.snow_field.clear_near(first_patch["position"], 1.5, 1.55)
	if not _expect(game.cleared_count > cleared_before and game.wood == wood_before + game.cleared_count - cleared_before, "clearing nearby snow grants timber and progress"):
		return

	var first_worker: Node3D = game.world.workers[0]["node"]
	game.player.global_position = first_worker.global_position
	wood_before = game.wood
	game.talk_to_worker()
	if not _expect(game.total_talks == 1 and game.wood == wood_before + 2, "worker conversation grants a timber bundle"):
		return

	game.wood = 8
	game.player.global_position = game.world.gate_site
	game.perform_build_action()
	if not _expect(game.gate_built and game.wood == 0 and is_instance_valid(game.world.gate_root), "gate can be built at its site and consumes timber"):
		return
	if not _expect(game.snow_field.patches.size() == 90, "north zone remains locked until the supply shed is built"):
		return

	game.wood = 14
	game.player.global_position = game.world.shed_site
	game.perform_build_action()
	if not _expect(game.shed_built and is_instance_valid(game.world.north_gate_root), "supply shed opens the north gate"):
		return
	if not _expect(game.snow_field.patches.size() == 110, "opening the north gate adds 20 snow patches"):
		return
	if not _expect(game.wildlife.size() == 2 and game.wildlife[1].species == "deer", "deer appears beyond the north gate"):
		return
	var deer_start: Vector3 = game.wildlife[1].global_position
	game.player.global_position = deer_start + Vector3(1.0, 0.0, 0.0)
	game.wildlife[1].call("_process", 0.25)
	if not _expect(game.wildlife[1].global_position.distance_to(deer_start) > 0.1, "wildlife flees when the player approaches"):
		return

	game.passive_timer = 13.9
	game._process(0.2)
	if not _expect(game.wood == 1, "workers gather timber after the supply shed is built"):
		return

	game.wood = 20
	game.player.global_position = game.world.cabin_site
	game.perform_build_action()
	if not _expect(game.cabin_upgraded, "lodge can be upgraded with gathered timber"):
		return

	game.wood = game.LOOKOUT_COST
	game.player.global_position = game.world.lookout_site
	game.perform_build_action()
	if not _expect(game.lookout_built and is_instance_valid(game.world.lookout_root), "ridge lookout can be built after the lodge upgrade"):
		return
	if not _expect(game.snow_field.patches.size() == 135, "ridge lookout opens 25 upper snowfield patches"):
		return
	game.player.global_position = Vector3(0.0, 0.0, -24.0)
	game.player.call("_physics_process", 0.016)
	if not _expect(game.player.global_position.z >= -19.5, "lookout progression expands the northern movement boundary"):
		return

	game.wood = game.get_hire_cost()
	game.player.global_position = Vector3.ZERO
	game.perform_build_action()
	if not _expect(game.workers == 2 and game.world.workers.size() == 2, "camp can recruit an additional worker"):
		return

	game._save_game()
	game.wood = 99
	game._load_game()
	if not _expect(game.wood == 0 and game.workers == 2 and game.cabin_upgraded and game.lookout_built and game.cleared_patch_ids.has(0), "save and load restore inventory, crew, lodge, lookout, and cleared snow"):
		return

	var save_absolute := ProjectSettings.globalize_path(SAVE_PATH)
	if FileAccess.file_exists(SAVE_PATH):
		DirAccess.remove_absolute(save_absolute)
	game.queue_free()
	await process_frame
	print("SMOKE TEST PASS: %d gameplay, wildlife, and persistence checks" % passed)
	quit(0)


func _expect(condition: bool, label: String) -> bool:
	if not condition:
		push_error("SMOKE TEST FAILED: " + label)
		quit(1)
		return false
	passed += 1
	print("PASS: " + label)
	return true
