extends CharacterBody3D
## Скелет: вылезает, идёт к игроку, стреляет стрелами.

signal player_hit(amount: int)
signal died(pos: Vector3)

const MAX_HEALTH := 10
const WALK_SPEED := 1.4
const GRAVITY := 22.0
const ATTACK_RANGE := 12.0
const MIN_RANGE := 4.0
const ATTACK_COOLDOWN := 2.2
const DAMAGE := 3
const RISE_DEPTH := 2.0
const RISE_TIME := 2.2
const ARROW_SCENE := preload("res://scenes/arrow.tscn")

const MESH_PATHS := [
	"Head/Face", "Head/Back", "Head/Top", "Head/Bottom", "Head/Left", "Head/Right",
	"Body",
	"RightArm/Mesh", "LeftArm/Mesh", "RightLeg/Mesh", "LeftLeg/Mesh",
]

@onready var _head: Node3D = $Head
@onready var _right_arm: Node3D = $RightArm
@onready var _left_arm: Node3D = $LeftArm
@onready var _right_leg: Node3D = $RightLeg
@onready var _left_leg: Node3D = $LeftLeg
@onready var _bow: Node3D = $RightArm/Bow

var health := MAX_HEALTH
var _dead := false
var _rising := false
var _walk_phase := 0.0
var _attack_cd := 0.0
var _hit_flash := 0.0
var _mats: Array = []
var _orig_colors: Array = []


func _ready() -> void:
	add_to_group("enemy")
	for p in MESH_PATHS:
		var mi := get_node_or_null(p) as MeshInstance3D
		if mi and mi.material_override:
			var dup: StandardMaterial3D = mi.material_override.duplicate()
			mi.material_override = dup
			_mats.append(dup)
			_orig_colors.append(dup.albedo_color)
	_start_rise()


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
	Audio.play_3d_rand(global_position, ["Skeleton_hurt1.ogg", "Skeleton_hurt2.ogg", "Skeleton_hurt3.ogg", "Skeleton_hurt4.ogg"])
	if is_on_floor():
		velocity.y = 3.0
	if health <= 0:
		_dead = true
		remove_from_group("enemy")
		Audio.play_3d(global_position, "Skeleton_death.ogg")
		died.emit(global_position)
		_die_animation()
		for c in get_children():
			if c is CollisionShape3D:
				c.set_deferred("disabled", true)
		set_physics_process(false)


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
			if dist > ATTACK_RANGE:
				dir = _avoid_obstacles(dir)
			rotation.y = atan2(dir.x, dir.z)
			if dist > ATTACK_RANGE:
				velocity.x = dir.x * WALK_SPEED
				velocity.z = dir.z * WALK_SPEED
				_animate_walk(delta)
			elif dist < MIN_RANGE:
				velocity.x = -dir.x * WALK_SPEED
				velocity.z = -dir.z * WALK_SPEED
				_animate_walk(delta)
			else:
				velocity.x = 0
				velocity.z = 0
				_animate_idle(delta)
				_try_shoot(delta, player)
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


func _try_shoot(_delta: float, player: Node3D) -> void:
	if _attack_cd > 0.0:
		return
	_attack_cd = ATTACK_COOLDOWN
	var origin := _bow.global_position
	var target := player.global_position + Vector3(0, 1.2, 0)
	var arrow: Node3D = ARROW_SCENE.instantiate()
	get_tree().current_scene.add_child(arrow)
	arrow.hit_player.connect(func(a): player_hit.emit(a))
	arrow.launch(origin, target, DAMAGE)
	_swing_arms()


const ARM_AIM := -1.2
const ARM_RELEASE := -1.55
const LEFT_ARM_AIM := Vector3(-1.45, -0.35, -0.5)
const LEFT_ARM_RELEASE := Vector3(-1.75, -0.35, -0.5)


func _swing_arms() -> void:
	var t := create_tween().set_parallel(true)
	t.tween_property(_right_arm, "rotation:x", ARM_RELEASE, 0.12)
	t.tween_property(_left_arm, "rotation", LEFT_ARM_RELEASE, 0.12)
	t.chain().tween_property(_right_arm, "rotation:x", ARM_AIM, 0.25)
	t.parallel().tween_property(_left_arm, "rotation", LEFT_ARM_AIM, 0.25)


func _animate_walk(delta: float) -> void:
	_walk_phase += delta * 8.0
	var swing := sin(_walk_phase) * 0.45
	_right_leg.rotation.x = swing
	_left_leg.rotation.x = -swing
	_right_arm.rotation.x = ARM_AIM
	_left_arm.rotation = LEFT_ARM_AIM


func _animate_idle(delta: float) -> void:
	_right_leg.rotation.x = lerp(_right_leg.rotation.x, 0.0, delta * 6.0)
	_left_leg.rotation.x = lerp(_left_leg.rotation.x, 0.0, delta * 6.0)
	_right_arm.rotation.x = lerp(_right_arm.rotation.x, ARM_AIM, delta * 6.0)
	_left_arm.rotation = _left_arm.rotation.lerp(LEFT_ARM_AIM, delta * 6.0)


func _flash_update(delta: float) -> void:
	if _hit_flash <= 0.0:
		return
	_hit_flash = max(0.0, _hit_flash - delta * 4.0)
	var t := _hit_flash
	for i in _mats.size():
		var orig: Color = _orig_colors[i]
		_mats[i].albedo_color = Color(orig.r, orig.g * (1.0 - t) + 0.1 * t, orig.b * (1.0 - t) + 0.1 * t, orig.a)
