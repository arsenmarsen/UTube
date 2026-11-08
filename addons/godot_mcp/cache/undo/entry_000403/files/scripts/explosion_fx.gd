extends Node3D
## Взрыв: 25 частиц в полусфере над точкой, случайный возраст + цвет, старение.

const FRAME_COUNT := 16
const FRAME_SIZE := 32
const PARTICLE_COUNT := 25
const SPHERE_RADIUS := 1.8
const LIFETIME := 0.7
const PIXEL_SIZE := 0.04

var _particles: Array[Sprite3D] = []
var _ages: Array[float] = []
var _start_frames: Array[int] = []
var _tex: Texture2D


func _ready() -> void:
	_tex = load("res://Assets/boom.png")
	for i in PARTICLE_COUNT:
		_spawn_particle()


func _spawn_particle() -> void:
	var sprite := Sprite3D.new()
	sprite.texture = _tex
	sprite.hframes = FRAME_COUNT
	sprite.vframes = 1
	sprite.pixel_size = PIXEL_SIZE
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.shaded = false
	# случайная точка в полусфере (верхняя половина сферы)
	var u := randf()
	var v := randf()
	var theta := u * TAU
	var phi := acos(randf()) * 0.6
	var r := SPHERE_RADIUS * pow(randf(), 0.5)
	var x := r * sin(phi) * cos(theta)
	var z := r * sin(phi) * sin(theta)
	var y := r * cos(phi) * 0.8
	sprite.position = Vector3(x, 0.8 + y, z)
	# случайный стартовый кадр
	var start_frame := randi_range(0, FRAME_COUNT - 2)
	sprite.frame = start_frame
	_start_frames.append(start_frame)
	# случайный фильтр: 0 = тёмно-серый, 1 = светло-серый, 2 = без
	var tint_roll := randi_range(0, 2)
	var tint: Color
	match tint_roll:
		0: tint = Color(0.55, 0.55, 0.55)
		1: tint = Color(0.85, 0.85, 0.85)
		_: tint = Color(1, 1, 1)
	sprite.modulate = tint
	add_child(sprite)
	_particles.append(sprite)
	_ages.append(0.0)


func _process(delta: float) -> void:
	var all_done := true
	for i in _particles.size():
		var sp := _particles[i]
		if not is_instance_valid(sp):
			continue
		_ages[i] += delta
		var t := _ages[i] / LIFETIME
		if t >= 1.0:
			sp.queue_free()
			continue
		all_done = false
		var start: int = _start_frames[i]
		var frame_float := float(start) + t * float(FRAME_COUNT - start - 1)
		sp.frame = int(clamp(frame_float, 0, FRAME_COUNT - 1))
		sp.modulate.a = 1.0 - t
		sp.scale = Vector3.ONE * (1.0 + t * 0.5)
	if all_done:
		queue_free()
