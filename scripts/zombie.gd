extends CharacterBody3D
## Зомби: вылезает из земли, идёт к игроку, бьёт (отнимает еду), умирает за 10 ударов.

signal player_hit(amount: int)
signal died(pos: Vector3)

const MAX_HEALTH := 10
const WALK_SPEED := 1.6
const GRAVITY := 22.0
const ATTACK_RANGE := 1.6
const ATTACK_COOLDOWN := 1.4
const DAMAGE := 2
const RISE_DEPTH := 2.0
const RISE_TIME := 2.2

const MESH_PATHS := [
	"Head/Face", "Head/Back", "Head/Top", "Head/Bottom", "Head/Left", "Head/Right",
	"Body/Front", "Body/Back", "Body/Left", "Body/Right",
	"RightArm/Top", "RightArm/Bottom", "RightArm/Front", "RightArm/Back", "RightArm/Left", "RightArm/Right",
	"LeftArm/Top", "LeftArm/Bottom", "LeftArm/Front", "LeftArm/Back", "LeftArm/Left", "LeftArm/Right",
	"RightLeg", "LeftLeg",
]

@onready var _body: Node3D = $Body
@onready var _right_arm: Node3D = $RightArm
@onready var _left_arm: Node3D = $LeftArm
@onready var _right_leg: MeshInstance3D = $RightLeg
@onready var _left_leg: MeshInstance3D = $LeftLeg

@export var model_scale := 1.0
@export var speed_multiplier := 1.0
@export var limb_scale := 1.0
@export var damage_override := 0

var health := MAX_HEALTH
var _dead := false
var _rising := false
var _rise_target := 0.0
var _walk_phase := 0.0
var _attack_cd := 0.0
var _hit_flash := 0.0
var _mats: Array = []
var _orig_colors: Array = []
var _right_leg_rest: Vector3
var _left_leg_rest: Vector3


func _ready() -> void:
	add_to_group("enemy")
	_right_leg_rest = _right_leg.position
	_left_leg_rest = _left_leg.position
	for p in MESH_PATHS:
		var mi := get_node_or_null(p) as MeshInstance3D
		if mi and mi.material_override:
			var dup: StandardMaterial3D = mi.material_override.duplicate()
			mi.material_override = dup
			_mats.append(dup)
			_orig_colors.append(dup.albedo_color)
	scale = Vector3.ONE * model_scale
	if limb_scale != 1.0:
		for arm in [_right_arm, _left_arm]:
			arm.scale = Vector3(limb_scale, 1.0, limb_scale)
			var s := signf(arm.position.x)
			arm.position.x = s * (0.20 + 0.125 * limb_scale)
		for leg in [_right_leg, _left_leg]:
			leg.scale.x = limb_scale
			leg.scale.z = limb_scale
	_pivot_arms()
	_start_rise()


func _pivot_arms() -> void:
	# Сдвигаем пивот руки к плечу (верх руки), чтобы вращение шло от плеча
	const ARM_HALF := 0.375
	for arm in [_right_arm, _left_arm]:
		for child in arm.get_children():
			if child is Node3D:
				child.position.y -= ARM_HALF
		arm.position.y += ARM_HALF - 0.08


func _start_rise() -> void:
	_rising = true
	_rise_target = position.y
	position.y = _rise_target - RISE_DEPTH * model_scale
	var t := create_tween()
	t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "position:y", _rise_target, RISE_TIME)
	t.tween_callback(func(): _rising = false)


func take_damage() -> void:
	if _rising or _dead:
		return
	health -= 1
	_hit_flash = 1.0
	Audio.play_3d_rand(global_position, ["Zombie_villager_hurt1.ogg", "Zombie_villager_hurt2.ogg"])
	if is_on_floor():
		velocity.y = 3.5
	if health <= 0:
		_dead = true
		remove_from_group("enemy")
		Audio.play_3d(global_position, "Zombie_death.ogg")
		died.emit(global_position)
		_die_animation()
		for c in get_children():
			if c is CollisionShape3D:
				c.set_deferred("disabled", true)
		set_physics_process(false)


func _physics_process(delta: float) -> void:
	if global_position.y < -10.0:
		died.emit(global_position)
		queue_free()
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	if _rising:
		move_and_slide()
		_flash_update(delta)
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player:
		var to := player.global_position - global_position
		to.y = 0
		var dist := to.length()
		if dist > 0.1:
			var dir := to / dist
			dir = _avoid_obstacles(dir)
			rotation.y = atan2(dir.x, dir.z)
			if dist > ATTACK_RANGE:
				velocity.x = dir.x * WALK_SPEED * speed_multiplier
				velocity.z = dir.z * WALK_SPEED * speed_multiplier
				_animate_walk(delta)
			else:
				velocity.x = 0
				velocity.z = 0
				_animate_idle(delta)
				_try_attack(delta, dist)
	else:
		velocity.x = 0
		velocity.z = 0
		_animate_idle(delta)
	_attack_cd = max(0.0, _attack_cd - delta)
	move_and_slide()
	_flash_update(delta)


func _avoid_obstacles(dir: Vector3) -> Vector3:
	if not is_on_floor():
		return dir
	var space := get_world_3d().direct_space_state
	var probe_from := global_position + Vector3(0, 0.5, 0)
	var wall_query := PhysicsRayQueryParameters3D.create(probe_from, probe_from + dir * 1.0)
	wall_query.exclude = [get_rid()]
	var wall := space.intersect_ray(wall_query)
	var floor_from := global_position + dir * 0.9 + Vector3(0, 0.1, 0)
	var floor_query := PhysicsRayQueryParameters3D.create(floor_from, floor_from + Vector3(0, -2.0, 0))
	floor_query.exclude = [get_rid()]
	var floor_hit := space.intersect_ray(floor_query)
	var blocked := not wall.is_empty() or floor_hit.is_empty()
	if not blocked:
		return dir
	var left := dir.rotated(Vector3.UP, PI / 3.0)
	var right := dir.rotated(Vector3.UP, -PI / 3.0)
	for candidate in [left, right]:
		var c_from: Vector3 = global_position + candidate * 0.9 + Vector3(0, 0.1, 0)
		var c_query := PhysicsRayQueryParameters3D.create(c_from, c_from + Vector3(0, -2.0, 0))
		c_query.exclude = [get_rid()]
		var c_floor := space.intersect_ray(c_query)
		var c_wall_from := global_position + Vector3(0, 0.5, 0)
		var c_wall_query := PhysicsRayQueryParameters3D.create(c_wall_from, c_wall_from + candidate * 1.0)
		c_wall_query.exclude = [get_rid()]
		var c_wall := space.intersect_ray(c_wall_query)
		if not c_floor.is_empty() and c_wall.is_empty():
			return candidate
	return dir


func _try_attack(_delta: float, _dist: float) -> void:
	if _attack_cd > 0.0:
		return
	Audio.play_3d_rand(global_position, ["Zombie_hit_metal1.ogg", "Zombie_hit_metal2.ogg", "Zombie_hit_metal3.ogg"])
	_attack_cd = ATTACK_COOLDOWN
	_swing_arms()
	var dmg := DAMAGE
	if damage_override > 0:
		dmg = damage_override
	player_hit.emit(dmg)


func _swing_arms() -> void:
	var base := -PI / 2.0
	var t := create_tween().set_parallel(true)
	t.tween_property(_right_arm, "rotation:x", base - 0.4, 0.1)
	t.tween_property(_left_arm, "rotation:x", base - 0.4, 0.1)
	t.chain().tween_property(_right_arm, "rotation:x", base, 0.2)
	t.parallel().tween_property(_left_arm, "rotation:x", base, 0.2)


func _animate_walk(delta: float) -> void:
	_walk_phase += delta * 8.0
	var swing := sin(_walk_phase) * 0.45
	_right_leg.rotation.x = swing
	_left_leg.rotation.x = -swing
	_right_leg.position = _right_leg_rest
	_left_leg.position = _left_leg_rest
	var base := -PI / 2.0
	_right_arm.rotation.x = base + sin(_walk_phase) * 0.1
	_left_arm.rotation.x = base - sin(_walk_phase) * 0.1


func _animate_idle(delta: float) -> void:
	_right_leg.rotation.x = lerp(_right_leg.rotation.x, 0.0, delta * 6.0)
	_left_leg.rotation.x = lerp(_left_leg.rotation.x, 0.0, delta * 6.0)
	var base := -PI / 2.0
	_right_arm.rotation.x = lerp(_right_arm.rotation.x, base, delta * 6.0)
	_left_arm.rotation.x = lerp(_left_arm.rotation.x, base, delta * 6.0)


func _die_animation() -> void:
	var t := create_tween().set_parallel(true)
	t.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "rotation:z", rotation.z - 1.4, 1.6)
	t.tween_property(self, "position:y", position.y - 1.2, 1.6)
	for m in _mats:
		var mat: StandardMaterial3D = m
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		t.tween_property(mat, "albedo_color:a", 0.0, 1.6)
	t.chain().tween_callback(queue_free)


func _flash_update(delta: float) -> void:
	if _hit_flash <= 0.0:
		return
	_hit_flash = max(0.0, _hit_flash - delta * 4.0)
	var t := _hit_flash
	for i in _mats.size():
		var orig: Color = _orig_colors[i]
		_mats[i].albedo_color = Color(orig.r, orig.g * (1.0 - t) + 0.1 * t, orig.b * (1.0 - t) + 0.1 * t, orig.a)
