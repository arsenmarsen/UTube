extends Control
## Мобильное управление: джойстик слева, обзор и удар — справа.

signal move_changed(direction: Vector2)
signal look_delta(relative: Vector2)
signal break_block()

const RADIUS := 110.0
const DEAD_ZONE := 0.18
const TAP_DISTANCE := 18.0
const TAP_MS := 250.0

var _joy_index := -1
var _joy_origin := Vector2.ZERO
var _joy_offset := Vector2.ZERO

var _look_index := -1
var _look_travel := 0.0
var _look_started := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		_touch(event)
	elif event is InputEventScreenDrag:
		_drag(event)


func _touch(event: InputEventScreenTouch) -> void:
	if event.pressed:
		_begin(event)
	elif event.index == _joy_index:
		_joy_index = -1
		_joy_offset = Vector2.ZERO
		move_changed.emit(Vector2.ZERO)
		queue_redraw()
	elif event.index == _look_index:
		_look_index = -1
		if Time.get_ticks_msec() - _look_started <= TAP_MS and _look_travel < TAP_DISTANCE:
			break_block.emit()


func _begin(event: InputEventScreenTouch) -> void:
	if _joy_index == -1 and event.position.x < size.x * 0.4:
		_joy_index = event.index
		_joy_origin = event.position
		_joy_offset = Vector2.ZERO
		queue_redraw()
	elif _look_index == -1:
		_look_index = event.index
		_look_travel = 0.0
		_look_started = Time.get_ticks_msec()


func _drag(event: InputEventScreenDrag) -> void:
	if event.index == _joy_index:
		_joy_offset = (event.position - _joy_origin).limit_length(RADIUS)
		var value := _joy_offset / RADIUS
		move_changed.emit(Vector2.ZERO if value.length() < DEAD_ZONE else value)
		queue_redraw()
	elif event.index == _look_index:
		look_delta.emit(event.relative)
		_look_travel += event.relative.length()


func _draw() -> void:
	if _joy_index == -1:
		return
	draw_circle(_joy_origin, RADIUS, Color(1.0, 1.0, 1.0, 0.10))
	draw_arc(_joy_origin, RADIUS, 0.0, TAU, 48, Color(1.0, 1.0, 1.0, 0.35), 2.0, true)
	draw_circle(_joy_origin + _joy_offset, RADIUS * 0.42, Color(1.0, 1.0, 1.0, 0.32))
