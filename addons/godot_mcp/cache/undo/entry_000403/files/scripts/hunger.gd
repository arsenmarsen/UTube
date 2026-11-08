extends Control
## Голод: 15 значков со значениями 0-2, дрожание, смерть.

signal died

const COUNT := 15
const TEX0 := preload("res://Assets/HUNGRY0.png")
const TEX1 := preload("res://Assets/HUNGRY1.png")
const TEX2 := preload("res://Assets/HUNGRY2.png")
const ICON := 24

var values: Array[int] = []
var _icons: Array[TextureRect] = []
var _phases: Array[float] = []
var _base_y: Array[float] = []
var _dead := false
var _elapsed := 0.0

@onready var _row: HBoxContainer = $Row
@onready var _death: Label = get_node_or_null("../Death")


func _ready() -> void:
	for i in COUNT:
		values.append(2)
		_phases.append(randf() * TAU)
		var icon := TextureRect.new()
		icon.texture = TEX2
		icon.custom_minimum_size = Vector2(ICON, ICON)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		_row.add_child(icon)
		_icons.append(icon)
	_death.modulate = Color(1, 0, 0, 0)
	_death.hide()
	var timer := Timer.new()
	timer.wait_time = 10.0
	timer.autostart = true
	timer.timeout.connect(_on_tick)
	add_child(timer)


func feed(amount: int) -> void:
	if _dead:
		return
	var remaining := amount
	# Идём СПРАВА-НАЛЕВО, каждый значок заполняем ДО МАКСИМУМА (2), пока хватает очков
	for i in range(COUNT - 1, -1, -1):
		if remaining <= 0:
			break
		while values[i] < 2 and remaining > 0:
			values[i] += 1
			remaining -= 1
			_update_icon(i)


func damage(amount: int) -> void:
	if _dead:
		return
	var remaining := amount
	for i in range(COUNT):
		if remaining <= 0:
			break
		while values[i] > 0 and remaining > 0:
			values[i] -= 1
			remaining -= 1
			_update_icon(i)
	_after_change()


func kill_all() -> void:
	if _dead:
		return
	for i in COUNT:
		values[i] = 0
		_update_icon(i)
	_die()


func _on_tick() -> void:
	if _dead:
		return
	for i in range(COUNT):
		if values[i] > 0:
			values[i] -= 1
			_update_icon(i)
			_after_change()
			return


func _update_icon(i: int) -> void:
	match values[i]:
		2: _icons[i].texture = TEX2
		1: _icons[i].texture = TEX1
		_: _icons[i].texture = TEX0


func _after_change() -> void:
	if values.count(0) == COUNT and not _dead:
		_die()


func _die() -> void:
	_dead = true
	_death.show()
	_death.modulate = Color(1, 0, 0, 1)
	died.emit()
	_death.scale = Vector2(0.4, 0.4)
	_death.pivot_offset = _death.size * 0.5
	var t := create_tween()
	t.set_parallel(true)
	t.tween_property(_death, "scale", Vector2(1.6, 1.6), 5.0).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(_death, "modulate:a", 0.0, 6.0).set_delay(1.0)


func _process(delta: float) -> void:
	if _dead:
		return
	var zeros := values.count(0)
	if zeros == 0:
		return
	var amp := float(zeros) / COUNT * 6.0
	_elapsed += delta * 8.0
	for i in COUNT:
		_icons[i].position.y = sin(_elapsed + _phases[i]) * amp
