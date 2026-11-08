extends CharacterBody3D
## Курица: ходит, краснеет вся при ударе, машет крыльями, умирает через 5 ударов.

signal died_at(pos: Vector3)

const MAX_HEALTH := 5
const WALK_SPEED := 1.2
const GRAVITY := 22.0
const WANDER_TIME := 2.5
const IDLE_TIME := 1.5

const MESH_PATHS := [
	"Body",
	"Head/Face", "Head/Back", "Head/Top", "Head/Bottom", "Head/Left", "Head/Right",
	"Beak", "Wattle", "WingLeft", "WingRight", "LegLeft", "LegRight",
]

@onready var _body: MeshInstance3D = $Body
@onready var _leg_left: MeshInstance3D = $LegLeft
@onready var _leg_right: MeshInstance3D = $LegRight
@onready var _head: Node3D = $Head
@onready var _wing_left: MeshInstance3D = $WingLeft
@onready var _wing_right: MeshInstance3D = $WingRight

var health := MAX_HEALTH
var _wander_dir := Vector3.ZERO
var _state := "idle"
var _state_time := 0.0
var _walk_phase := 0.0
var _leg_rest_l: Vector3
var _leg_rest_r: Vector3
var _body_rest_y: float
var _head_rest_y: float
var _hit_flash := 0.0
var _mats: Array = []
var _orig_colors: Array = []
var _flap_tween: Tween


func _ready() -> void:
	_leg_rest_l = _leg_left.position
	_leg_rest_r = _leg_right.position
	_body_rest_y = _body.position.y
	_head_rest_y = _head.position.y
	# Каждой курице — свои материалы, чтобы не краснели все вместе
	for p in MESH_PATHS:
		var mi := get_node_or_null(p) as MeshInstance3D
		if mi and mi.material_override:
			var dup: StandardMaterial3D = mi.material_override.duplicate()
			mi.material_override = dup
			_mats.append(dup)
			_orig_colors.append(dup.albedo_color)
	_pick_new_state()


func _pick_new_state() -> void:
	if randf() < 0.6:
		_state = "walk"
		_state_time = WANDER_TIME
		var a := randf() * TAU
		_wander_dir = Vector3(cos(a), 0, sin(a))
	else:
		_state = "idle"
		_state_time = IDLE_TIME


func take_damage() -> void:
	health -= 1
	_hit_flash = 1.0
	Audio.play_3d_rand(global_position, ["Chicken_hurt1.ogg", "Chicken_hurt2.ogg"])
	velocity.y = 4.0
	_flap_wings()
	if health <= 0:
		_die()
	else:
		_state = "walk"
		_state_time = WANDER_TIME
		var away := -_wander_dir
		if away.length_squared() < 0.01:
			away = Vector3(1, 0, 0)
		_wander_dir = away.normalized()


func _flap_wings() -> void:
	if _flap_tween and _flap_tween.is_running():
		_flap_tween.kill()
	_wing_left.rotation.z = 0.0
	_wing_right.rotation.z = 0.0
	_flap_tween = create_tween().set_parallel(true)
	_flap_tween.tween_property(_wing_left, "rotation:z", -1.2, 0.12)
	_flap_tween.tween_property(_wing_right, "rotation:z", 1.2, 0.12)
	_flap_tween.chain().tween_property(_wing_left, "rotation:z", 0.0, 0.18)
	_flap_tween.parallel().tween_property(_wing_right, "rotation:z", 0.0, 0.18)
	_flap_tween.chain().tween_property(_wing_left, "rotation:z", -0.9, 0.1)
	_flap_tween.parallel().tween_property(_wing_right, "rotation:z", 0.9, 0.1)
	_flap_tween.chain().tween_property(_wing_left, "rotation:z", 0.0, 0.18)
	_flap_tween.parallel().tween_property(_wing_right, "rotation:z", 0.0, 0.18)


func _die() -> void:
	died_at.emit(global_position)
	queue_free()


func _physics_process(delta: float) -> void:
	if global_position.y < -10.0:
		died_at.emit(global_position)
		queue_free()
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	_state_time -= delta
	if _state_time <= 0:
		_pick_new_state()
	if _state == "walk":
		velocity.x = _wander_dir.x * WALK_SPEED
		velocity.z = _wander_dir.z * WALK_SPEED
		if _wander_dir.length_squared() > 0.01:
			var target_y := atan2(_wander_dir.x, _wander_dir.z)
			rotation.y = lerp_angle(rotation.y, target_y, delta * 6.0)
		_animate_walk(delta)
	else:
		velocity.x = 0
		velocity.z = 0
		_animate_idle(delta)
	move_and_slide()
	if _hit_flash > 0.0:
		_hit_flash = max(0.0, _hit_flash - delta * 4.0)
		var t := _hit_flash
		for i in _mats.size():
			var orig: Color = _orig_colors[i]
			_mats[i].albedo_color = Color(orig.r, orig.g * (1.0 - t) + 0.1 * t, orig.b * (1.0 - t) + 0.1 * t, orig.a)


func _animate_walk(delta: float) -> void:
	_walk_phase += delta * 10.0
	var swing := sin(_walk_phase) * 0.35
	_leg_left.rotation.x = swing
	_leg_right.rotation.x = -swing
	_body.position.y = _body_rest_y + abs(sin(_walk_phase)) * 0.015
	_head.position.y = _head_rest_y + sin(_walk_phase * 2.0) * 0.01


func _animate_idle(delta: float) -> void:
	_leg_left.rotation.x = lerp(_leg_left.rotation.x, 0.0, delta * 8.0)
	_leg_right.rotation.x = lerp(_leg_right.rotation.x, 0.0, delta * 8.0)
	_body.position.y = lerp(_body.position.y, _body_rest_y, delta * 8.0)
	var t := Time.get_ticks_msec() / 1000.0
	_head.position.y = _head_rest_y + sin(t * 3.0) * 0.008
