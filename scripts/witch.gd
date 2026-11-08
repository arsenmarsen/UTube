extends CharacterBody3D
## Ведьма: держит дистанцию, призывает мобов раз в 12 сек, не атакует.

signal player_hit(amount: int)
signal died(pos: Vector3)

const MAX_HEALTH := 15
const WALK_SPEED := 1.2
const GRAVITY := 22.0
const KEEP_DIST := 8.0
const SUMMON_CD := 12.0
const SUMMON_ANIM_TIME := 1.5
const MOB_SPAWN_OFFSET := 3.0
const RISE_DEPTH := 2.0
const RISE_TIME := 2.0

const ZOMBIE := preload("res://scenes/zombie.tscn")
const SKELETON := preload("res://scenes/skeleton.tscn")
const CREEPER := preload("res://scenes/creeper.tscn")
const BABY := preload("res://scenes/baby_zombie.tscn")

@onready var _right_arm: MeshInstance3D = $RightArm
@onready var _left_arm: MeshInstance3D = $LeftArm

var health := MAX_HEALTH
var _dead := false
var _rising := false
var _animating := false
var _summoned := false
var _summon_cd := 3.0
var _summon_anim := 0.0
var _hit_flash := 0.0
var _mats: Array = []
var _orig_colors: Array = []
var _right_arm_rest_y := 1.125
var _left_arm_rest_y := 1.125


func _ready() -> void:
	add_to_group("enemy")
	Audio.play_3d(global_position, "Witch_celebrate.ogg.mp3")
	_right_arm_rest_y = _right_arm.position.y
	_left_arm_rest_y = _left_arm.position.y
	var meshes := _collect_meshes(self)
	for mi in meshes:
		if mi.material_override:
			var dup: StandardMaterial3D = mi.material_override.duplicate()
			mi.material_override = dup
			_mats.append(dup)
			_orig_colors.append(dup.albedo_color)
	_start_rise()


func _collect_meshes(node: Node) -> Array:
	var result: Array = []
	for child in node.get_children():
		if child is MeshInstance3D:
			result.append(child)
		result.append_array(_collect_meshes(child))
	return result


func _start_rise() -> void:
	_rising = true
	var target := position.y
	position.y = target - RISE_DEPTH
	var t := create_tween()
	t.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "position:y", target, RISE_TIME)
	t.tween_callback(func(): _rising = false)


func take_damage() -> void:
	if _rising or _dead:
		return
	health -= 1
	_hit_flash = 1.0
	Audio.play_3d_rand(global_position, ["Witch_death1.ogg", "Witch_death2.ogg", "Witch_death3.ogg"])
	if is_on_floor():
		velocity.y = 3.0
	if health <= 0:
		_dead = true
		remove_from_group("enemy")
		died.emit(global_position)
		_die_animation()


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


func _physics_process(delta: float) -> void:
	if global_position.y < -10.0:
		died.emit(global_position)
		queue_free()
		return
	if _dead:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	if _rising:
		move_and_slide()
		return
	if _animating:
		_summon_anim -= delta
		_animate_summon()
		velocity.x = 0
		velocity.z = 0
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
			rotation.y = atan2(dir.x, dir.z)
			if dist < KEEP_DIST:
				velocity.x = -dir.x * WALK_SPEED
				velocity.z = -dir.z * WALK_SPEED
			elif dist > KEEP_DIST + 2.5:
				velocity.x = dir.x * WALK_SPEED
				velocity.z = dir.z * WALK_SPEED
			else:
				velocity.x = 0
				velocity.z = 0
	_summon_cd -= delta
	if _summon_cd <= 0.0:
		_summon_cd = SUMMON_CD
		_start_summon()
	move_and_slide()
	_flash_update(delta)


func _start_summon() -> void:
	_animating = true
	_summoned = false
	_summon_anim = SUMMON_ANIM_TIME


func _animate_summon() -> void:
	var elapsed := SUMMON_ANIM_TIME - _summon_anim
	var t := elapsed / SUMMON_ANIM_TIME
	var lift := 0.0
	if t < 0.35:
		lift = t / 0.35
	elif t < 0.7:
		lift = 1.0
	else:
		lift = max(0.0, (1.0 - t) / 0.3)
	var shake := 0.0
	if t >= 0.35 and t < 0.7:
		shake = sin(_summon_anim * 25.0) * 0.15
	_right_arm.position.y = _right_arm_rest_y + lift * 0.5
	_left_arm.position.y = _left_arm_rest_y + lift * 0.5
	_right_arm.rotation.z = shake
	_left_arm.rotation.z = -shake
	if t >= 0.4 and not _summoned:
		_summoned = true
		_do_summon()
	if _summon_anim <= 0.0:
		_animating = false
		_right_arm.position.y = _right_arm_rest_y
		_left_arm.position.y = _left_arm_rest_y
		_right_arm.rotation.z = 0.0
		_left_arm.rotation.z = 0.0


func _do_summon() -> void:
	var right := global_transform.basis.x.normalized()
	_spawn_one(global_position + right * MOB_SPAWN_OFFSET + Vector3(0, 0.5, 0))
	_spawn_one(global_position - right * MOB_SPAWN_OFFSET + Vector3(0, 0.5, 0))


func _spawn_one(pos: Vector3) -> void:
	var roll := randf()
	var scene: PackedScene
	if roll < 0.40:
		scene = ZOMBIE
	elif roll < 0.70:
		scene = SKELETON
	elif roll < 0.90:
		scene = CREEPER
	else:
		scene = BABY
	var mob: Node3D = scene.instantiate()
	mob.position = pos
	var parent := get_parent()
	if parent.has_method("register_summoned_mob"):
		parent.register_summoned_mob(mob)
	parent.add_child(mob)


func _flash_update(delta: float) -> void:
	if _hit_flash <= 0.0:
		return
	_hit_flash = max(0.0, _hit_flash - delta * 4.0)
	var t := _hit_flash
	for i in _mats.size():
		var orig: Color = _orig_colors[i]
		_mats[i].albedo_color = Color(orig.r, orig.g * (1.0 - t) + 0.1 * t, orig.b * (1.0 - t) + 0.1 * t, orig.a)
