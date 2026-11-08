extends CharacterBody3D
## Крипер: идёт к игроку, шипит (3 вспышки + пульс), взрывается. Fuse отменяется если игрок убежал.

signal player_hit(amount: int)
signal died
signal exploded(pos: Vector3)

const EXPLOSION_FX := preload("res://scenes/explosion_fx.tscn")

const MAX_HEALTH := 15
const WALK_SPEED := 1.4
const GRAVITY := 22.0
const TRIGGER_RANGE := 4.0
const FUSE_RANGE := 5.0
const FUSE_LOCK_AT := 1.0
const FUSE_TIME := 1.5
const EXPLOSION_RANGE := 3.0
const EXPLOSION_DAMAGE := 5
const RISE_DEPTH := 2.0
const RISE_TIME := 2.2

const MESH_PATHS := [
	"Head/Face", "Head/Back", "Head/Top", "Head/Bottom", "Head/Left", "Head/Right",
	"Body/Front", "Body/Back", "Body/Left", "Body/Right", "Body/Top", "Body/Bottom",
	"LegFrontLeft/Mesh", "LegFrontRight/Mesh", "LegBackLeft/Mesh", "LegBackRight/Mesh",
]

@onready var _legs: Array[Node3D] = [$LegFrontLeft, $LegFrontRight, $LegBackLeft, $LegBackRight]

var health := MAX_HEALTH
var _dead := false
var _rising := false
var _fusing := false
var _fuse := 0.0
var _walk_phase := 0.0
var _hit_flash := 0.0
var _mats: Array = []
var _orig_colors: Array = []
var _base_scale := Vector3.ONE
var _scale_tween: Tween
var _flash_tween: Tween


func _ready() -> void:
	add_to_group("enemy")
	for p in MESH_PATHS:
		var mi := get_node_or_null(p) as MeshInstance3D
		if mi and mi.material_override:
			var dup: StandardMaterial3D = mi.material_override.duplicate()
			dup.emission_enabled = true
			dup.emission = Color(1, 1, 1)
			dup.emission_energy_multiplier = 0.0
			mi.material_override = dup
			_mats.append(dup)
			_orig_colors.append(dup.albedo_color)
	_base_scale = scale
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
	if _rising or _fusing:
		return
	health -= 1
	_hit_flash = 1.0
	Audio.play_3d_rand(global_position, ["Creeper_hurt1.ogg", "Creeper_hurt2.ogg", "Creeper_hurt3.ogg"])
	if is_on_floor():
		velocity.y = 3.0
	if health <= 0:
		_dead = true
		remove_from_group("enemy")
		Audio.play_3d(global_position, "Creeper_death.oga")
		died.emit()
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
		remove_from_group("enemy")
		died.emit()
		queue_free()
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	if _rising:
		move_and_slide()
		_flash_update(delta)
		return
	if _fusing:
		_fuse += delta
		if _fuse < FUSE_LOCK_AT:
			var player := get_tree().get_first_node_in_group("player") as Node3D
			if player:
				var d := player.global_position.distance_to(global_position)
				if d > FUSE_RANGE:
					_cancel_fuse()
					return
		if _fuse >= FUSE_TIME:
			_explode()
		return
	var player2 := get_tree().get_first_node_in_group("player") as Node3D
	if player2:
		var to := player2.global_position - global_position
		to.y = 0
		var dist := to.length()
		if dist > 0.1:
			var dir := to / dist
			if dist > TRIGGER_RANGE:
				dir = _avoid_obstacles(dir)
			rotation.y = atan2(dir.x, dir.z)
			if dist > TRIGGER_RANGE:
				velocity.x = dir.x * WALK_SPEED
				velocity.z = dir.z * WALK_SPEED
				_animate_walk(delta)
			else:
				velocity.x = 0
				velocity.z = 0
				_start_fuse()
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


func _start_fuse() -> void:
	if _fusing:
		return
	_fusing = true
	_fuse = 0.0
	Audio.play_3d(global_position, "Creeper_fuse.ogg")
	_play_fuse_tween()


func _cancel_fuse() -> void:
	if not _fusing:
		return
	_fusing = false
	_fuse = 0.0
	if _scale_tween and _scale_tween.is_running():
		_scale_tween.kill()
	if _flash_tween and _flash_tween.is_running():
		_flash_tween.kill()
	scale = _base_scale
	_set_emission(0.0)


func _play_fuse_tween() -> void:
	_scale_tween = create_tween()
	_scale_tween.set_loops(3)
	var step := FUSE_TIME / 6.0
	_scale_tween.tween_property(self, "scale", _base_scale * 1.2, step).set_trans(Tween.TRANS_SINE)
	_scale_tween.tween_property(self, "scale", _base_scale, step).set_trans(Tween.TRANS_SINE)

	_flash_tween = create_tween().set_loops(3)
	var flash_step := FUSE_TIME / 3.0
	_flash_tween.tween_callback(func(): _set_emission(3.0))
	_flash_tween.tween_interval(flash_step * 0.5)
	_flash_tween.tween_callback(func(): _set_emission(0.0))
	_flash_tween.tween_interval(flash_step * 0.5)


func _set_emission(k: float) -> void:
	for m in _mats:
		var mat: StandardMaterial3D = m
		mat.emission_energy_multiplier = k


func _explode() -> void:
	remove_from_group("enemy")
	Audio.play_3d(global_position, "Explosion1.ogg")
	died.emit()
	var pos := global_position
	_spawn_fx(pos)
	exploded.emit(pos)
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player:
		var d := player.global_position.distance_to(pos)
		if d <= EXPLOSION_RANGE:
			player_hit.emit(EXPLOSION_DAMAGE)
	queue_free()


func _spawn_fx(pos: Vector3) -> void:
	var fx: Node3D = EXPLOSION_FX.instantiate()
	get_tree().current_scene.add_child(fx)
	fx.global_position = pos


func _animate_walk(delta: float) -> void:
	_walk_phase += delta * 10.0
	var s := sin(_walk_phase) * 0.5
	_legs[0].rotation.x = s
	_legs[1].rotation.x = -s
	_legs[2].rotation.x = -s
	_legs[3].rotation.x = s


func _flash_update(delta: float) -> void:
	if _hit_flash <= 0.0 or _fusing:
		return
	_hit_flash = max(0.0, _hit_flash - delta * 4.0)
	var t := _hit_flash
	for i in _mats.size():
		var orig: Color = _orig_colors[i]
		_mats[i].albedo_color = Color(orig.r, orig.g * (1.0 - t) + 0.1 * t, orig.b * (1.0 - t) + 0.1 * t, orig.a)
