extends CanvasLayer

const Joystick = preload("res://scripts/virtual_joystick.gd")

var game: Node
var root: Control
var header_panel: PanelContainer
var resource_label: Label
var objective_label: Label
var progress_label: Label
var progress_bar: ProgressBar
var build_button: Button
var talk_button: Button
var shovel_button: Button
var toast_label: Label
var joystick: Control


func build() -> void:
	root = Control.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	root.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(root)
	root.position = Vector2.ZERO
	root.size = get_viewport().get_visible_rect().size
	get_viewport().size_changed.connect(_sync_root_size)
	_build_header()
	_build_controls()


func _sync_root_size() -> void:
	if is_instance_valid(root):
		root.size = get_viewport().get_visible_rect().size
		if is_instance_valid(header_panel):
			header_panel.size = Vector2(maxf(300.0, root.size.x - 32.0), 154.0)
		_layout_controls()


func get_movement_vector() -> Vector2:
	var keyboard := Vector2.ZERO
	keyboard.x += float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A))
	keyboard.y += float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	if keyboard.length() > 0.1:
		return keyboard.normalized()
	return joystick.get_value() if is_instance_valid(joystick) else Vector2.ZERO


func update_state(state: Dictionary) -> void:
	resource_label.text = "WOOD  %02d     ICE  %02d     CREW  %02d     HEARTS  %d" % [
		int(state["wood"]), int(state["crystals"]), int(state["workers"]), int(state["health"])
	]
	objective_label.text = str(state["objective"])
	progress_label.text = str(state["progress_text"])
	progress_bar.value = float(state["progress"]) * 100.0
	build_button.text = str(state["build_label"])
	build_button.disabled = not bool(state["build_enabled"])
	var worker_name := str(state["worker_name"])
	talk_button.visible = not worker_name.is_empty()
	if not worker_name.is_empty():
		talk_button.text = "CHECK IN WITH %s" % worker_name.to_upper()
	set_toast(str(state["toast"]))


func set_toast(message: String) -> void:
	if is_instance_valid(toast_label):
		toast_label.text = message
		toast_label.visible = not message.is_empty()


func _build_header() -> void:
	var panel := PanelContainer.new()
	header_panel = panel
	panel.position = Vector2(16.0, 16.0)
	panel.size = Vector2(maxf(300.0, root.size.x - 32.0), 154.0)
	panel.add_theme_stylebox_override("panel", _panel_style(Color(0.055, 0.12, 0.18, 0.90), Color(0.71, 0.86, 0.93, 0.48), 16.0))
	root.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 5)
	panel.add_child(column)

	var title := Label.new()
	title.text = "FROSTBOUND   /   TRAILKEEPER"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color(0.90, 0.96, 0.99))
	column.add_child(title)

	resource_label = Label.new()
	resource_label.text = "WOOD  02     ICE  00     CREW  01     HEARTS  3"
	resource_label.add_theme_font_size_override("font_size", 13)
	resource_label.add_theme_color_override("font_color", Color(0.70, 0.86, 0.92))
	column.add_child(resource_label)

	objective_label = Label.new()
	objective_label.text = "CLEAR THE SNOW TO REACH THE GATE"
	objective_label.add_theme_font_size_override("font_size", 13)
	objective_label.add_theme_color_override("font_color", Color(1.0, 0.83, 0.48))
	column.add_child(objective_label)

	progress_label = Label.new()
	progress_label.text = "TRAIL CLEARING  ·  0 / 6"
	progress_label.add_theme_font_size_override("font_size", 11)
	progress_label.add_theme_color_override("font_color", Color(0.72, 0.86, 0.91))
	column.add_child(progress_label)

	progress_bar = ProgressBar.new()
	progress_bar.custom_minimum_size = Vector2(0.0, 12.0)
	progress_bar.show_percentage = false
	progress_bar.value = 0.0
	progress_bar.add_theme_stylebox_override("background", _bar_style(Color(0.13, 0.24, 0.30)))
	progress_bar.add_theme_stylebox_override("fill", _bar_style(Color(0.97, 0.68, 0.28)))
	column.add_child(progress_bar)


func _build_controls() -> void:
	joystick = Joystick.new()
	joystick.name = "MovementJoystick"
	root.add_child(joystick)

	shovel_button = Button.new()
	shovel_button.text = "SHOVEL"
	_style_button(shovel_button, Color(0.07, 0.42, 0.57), Color(0.47, 0.87, 0.94))
	shovel_button.button_down.connect(_on_shovel_down)
	shovel_button.button_up.connect(_on_shovel_up)
	root.add_child(shovel_button)

	build_button = Button.new()
	build_button.text = "BUILD GATE  ·  8 WOOD"
	_style_button(build_button, Color(0.72, 0.40, 0.15), Color(1.0, 0.77, 0.36))
	build_button.pressed.connect(_on_build_pressed)
	root.add_child(build_button)

	talk_button = Button.new()
	talk_button.text = "CHECK IN WITH MARA"
	_style_button(talk_button, Color(0.13, 0.34, 0.45), Color(0.58, 0.86, 0.94))
	talk_button.visible = false
	talk_button.pressed.connect(_on_talk_pressed)
	root.add_child(talk_button)

	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	toast_label.add_theme_font_size_override("font_size", 13)
	toast_label.add_theme_color_override("font_color", Color(1.0, 0.93, 0.74))
	toast_label.visible = false
	root.add_child(toast_label)
	_layout_controls()


func _layout_controls() -> void:
	if not is_instance_valid(root) or not is_instance_valid(joystick):
		return
	var width := root.size.x
	var height := root.size.y
	var joystick_size := clampf(width * 0.30, 124.0, 154.0)
	var shovel_width := clampf(width * 0.27, 118.0, 142.0)
	var action_x := 20.0 + joystick_size + 14.0
	var action_width := maxf(150.0, width - action_x - 20.0)
	var lower_margin := maxf(20.0, height * 0.04)
	joystick.position = Vector2(20.0, height - lower_margin - joystick_size)
	joystick.size = Vector2(joystick_size, joystick_size)
	shovel_button.position = Vector2(width - 20.0 - shovel_width, height - lower_margin - 72.0)
	shovel_button.size = Vector2(shovel_width, 72.0)
	build_button.position = Vector2(action_x, height - lower_margin - 144.0)
	build_button.size = Vector2(action_width, 62.0)
	talk_button.position = Vector2(action_x, height - lower_margin - 218.0)
	talk_button.size = Vector2(action_width, 58.0)
	toast_label.position = Vector2(24.0, height - lower_margin - 268.0)
	toast_label.size = Vector2(maxf(250.0, width - 48.0), 38.0)


func _on_shovel_down() -> void:
	if is_instance_valid(game) and is_instance_valid(game.player):
		game.player.set_shovel_held(true)


func _on_shovel_up() -> void:
	if is_instance_valid(game) and is_instance_valid(game.player):
		game.player.set_shovel_held(false)


func _on_build_pressed() -> void:
	if is_instance_valid(game):
		game.perform_build_action()


func _on_talk_pressed() -> void:
	if is_instance_valid(game):
		game.talk_to_worker()


func _style_button(button: Button, base: Color, border: Color) -> void:
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color(0.97, 0.98, 0.98))
	button.add_theme_color_override("font_disabled_color", Color(0.67, 0.72, 0.75))
	button.add_theme_stylebox_override("normal", _panel_style(base, border, 13.0))
	button.add_theme_stylebox_override("hover", _panel_style(base.lightened(0.10), border.lightened(0.18), 13.0))
	button.add_theme_stylebox_override("pressed", _panel_style(base.darkened(0.12), border, 13.0))
	button.add_theme_stylebox_override("disabled", _panel_style(Color(0.12, 0.18, 0.21, 0.80), Color(0.55, 0.65, 0.68, 0.32), 13.0))


func _panel_style(background: Color, border: Color, radius: float) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(1)
	style.set_corner_radius_all(int(radius))
	style.content_margin_left = 13.0
	style.content_margin_right = 13.0
	style.content_margin_top = 9.0
	style.content_margin_bottom = 8.0
	return style


func _bar_style(background: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.set_corner_radius_all(6)
	return style
