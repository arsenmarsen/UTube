extends Control
## Цикл дня/ночи: День N, отсчёт до ночи, ночь до убийства всех зомби.

signal night_started
signal day_started(day_number: int)

const DAY_LENGTH := 40.0

@onready var _day_label: Label = $Day
@onready var _countdown_label: Label = $Countdown

var day := 0
var _time_left := DAY_LENGTH
var _is_night := false
var _sun: DirectionalLight3D
var _env: WorldEnvironment
var _day_sun_energy := 0.75
var _day_sun_color := Color(1, 1, 1)
var _day_ambient := 0.28
var _day_sky_top := Color(0.164, 0.31, 0.541)
var _day_sky_horizon := Color(0.561, 0.659, 0.784)


func setup(sun: DirectionalLight3D, env: WorldEnvironment) -> void:
	_sun = sun
	_env = env
	if _sun:
		_day_sun_energy = _sun.light_energy
		_day_sun_color = _sun.light_color
	if _env and _env.environment:
		_day_ambient = _env.environment.ambient_light_energy
		if _env.environment.sky and _env.environment.sky.sky_material is ProceduralSkyMaterial:
			var sm: ProceduralSkyMaterial = _env.environment.sky.sky_material
			_day_sky_top = sm.sky_top_color
			_day_sky_horizon = sm.sky_horizon_color


func _ready() -> void:
	_update_labels()


func _process(delta: float) -> void:
	if _is_night:
		return
	_time_left -= delta
	if _time_left <= 0.0:
		_time_left = 0.0
		_start_night()
	_update_labels()


func _update_labels() -> void:
	if _is_night:
		_day_label.text = "Ночь %d" % day
		_countdown_label.text = ""
	else:
		_day_label.text = "День %d" % day
		_countdown_label.text = str(int(ceil(_time_left)))


func _start_night() -> void:
	_is_night = true
	_update_labels()
	if _sun:
		var t := create_tween().set_parallel(true)
		t.tween_property(_sun, "light_energy", 0.45, 3.0)
		t.tween_property(_sun, "light_color", Color(0.6, 0.65, 0.95), 3.0)
	if _env and _env.environment:
		var env := _env.environment
		var t2 := create_tween().set_parallel(true)
		t2.tween_property(env, "ambient_light_energy", 0.55, 3.0)
		if env.sky and env.sky.sky_material is ProceduralSkyMaterial:
			var sm: ProceduralSkyMaterial = env.sky.sky_material
			t2.tween_property(sm, "sky_top_color", Color(0.10, 0.12, 0.28), 3.0)
			t2.tween_property(sm, "sky_horizon_color", Color(0.18, 0.20, 0.38), 3.0)
			t2.tween_property(sm, "ground_bottom_color", Color(0.05, 0.06, 0.12), 3.0)
			t2.tween_property(sm, "ground_horizon_color", Color(0.18, 0.20, 0.38), 3.0)
	night_started.emit()


func start_day() -> void:
	if not _is_night:
		return
	_is_night = false
	day += 1
	_time_left = DAY_LENGTH
	_update_labels()
	if _sun:
		var t := create_tween().set_parallel(true)
		t.tween_property(_sun, "light_energy", _day_sun_energy, 3.0)
		t.tween_property(_sun, "light_color", _day_sun_color, 3.0)
	if _env and _env.environment:
		var env := _env.environment
		var t2 := create_tween().set_parallel(true)
		t2.tween_property(env, "ambient_light_energy", _day_ambient, 3.0)
		if env.sky and env.sky.sky_material is ProceduralSkyMaterial:
			var sm: ProceduralSkyMaterial = env.sky.sky_material
			t2.tween_property(sm, "sky_top_color", _day_sky_top, 3.0)
			t2.tween_property(sm, "sky_horizon_color", _day_sky_horizon, 3.0)
			t2.tween_property(sm, "ground_bottom_color", _day_sky_top, 3.0)
			t2.tween_property(sm, "ground_horizon_color", _day_sky_horizon, 3.0)
	day_started.emit(day)
