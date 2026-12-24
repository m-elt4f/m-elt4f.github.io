extends Control

var value := Vector2.ZERO
var active := false
var pointer_id := -1
var radius := 62.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(154.0, 154.0)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed and not active:
			active = true
			pointer_id = event.index
			_update_value(event.position)
		elif active and event.index == pointer_id and not event.pressed:
			_release()
		accept_event()
	elif event is InputEventScreenDrag and active and event.index == pointer_id:
		_update_value(event.position)
		accept_event()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			active = true
			_update_value(event.position)
		else:
			_release()
		accept_event()
	elif event is InputEventMouseMotion and active:
		_update_value(event.position)
		accept_event()


func get_value() -> Vector2:
	return value


func _update_value(pointer: Vector2) -> void:
	var center := size * 0.5
	var offset := pointer - center
	if offset.length() > radius:
		offset = offset.normalized() * radius
	value = Vector2(offset.x / radius, offset.y / radius)
	queue_redraw()


func _release() -> void:
	active = false
	pointer_id = -1
	value = Vector2.ZERO
	queue_redraw()


func _draw() -> void:
	var center := size * 0.5
	draw_circle(center, radius + 9.0, Color(0.07, 0.16, 0.23, 0.30))
	draw_arc(center, radius + 8.0, 0.0, TAU, 64, Color(0.80, 0.92, 0.98, 0.62), 2.0, true)
	var knob := center + value * radius
	draw_circle(knob, 29.0, Color(0.83, 0.94, 0.98, 0.83))
	draw_arc(knob, 28.0, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.92), 2.0, true)
