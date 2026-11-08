extends CharacterBody3D
## Свинья: идёт к игроку, диалог, режим героя (днём гуляет, ночью лазеры).

signal reached_player

const WALK_SPEED := 1.2
const WANDER_SPEED := 0.9
const GRAVITY := 22.0
const STOP_RANGE := 2.5
const LASER_INTERVAL := 1.0
const LASER_RANGE := 25.0
const WANDER_INTERVAL := 3.5
const WANDER_RADIUS := 8.0
const BITER_SPEED := 7.5
const BITE_RANGE := 2.2
const BITE_CD := 2.0
const BITE_DAMAGE := 2

@onready var _legs: Array[Node3D] = [$LegFrontLeft, $LegFrontRight, $LegBackLeft, $LegBackRight]
@onready var _head: Node3D = $Head

var _walk_phase := 0.0
var _dialog_opened := false
var _hero := false
var _night := false
var _merchant := false
var _sword_merchant := false
var _sword_icon: Sprite3D
var _biter := false
var _biter_pending := false
var _bite_cd := 0.0
var _bow_icon: Sprite3D
var _laser_cd := 0.0
var _head_rest_y := 0.0
var _dead := false
var _beams: Array[MeshInstance3D] = []
var _beam_mat: StandardMaterial3D
var _wander_dir := Vector3.ZERO
var _wander_timer := 0.0
var _hero_origin := Vector3.ZERO


func _ready() -> void:
	_head_rest_y = _head.position.y


func become_sword_merchant() -> void:
	_sword_merchant = true
	Audio.play_3d(global_position, "Pig_boost1.wav.ogg")
	if _sword_icon == null:
		_sword_icon = Sprite3D.new()
		_sword_icon.texture = load("res://Assets/SWORD.png")
		_sword_icon.pixel_size = 0.005
		_sword_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_sword_icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_sword_icon.position = Vector3(0, 1.5, 0)
		add_child(_sword_icon)


func become_merchant() -> void:
	_merchant = true
	Audio.play_3d(global_position, "Pig_boost1.wav.ogg")
	if _bow_icon == null:
		_bow_icon = Sprite3D.new()
		_bow_icon.texture = load("res://Assets/Bow.png")
		_bow_icon.pixel_size = 0.005
		_bow_icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		_bow_icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		_bow_icon.position = Vector3(0, 1.5, 0)
		add_child(_bow_icon)


func set_night(v: bool) -> void:
	_night = v
	if not v:
		_hide_beams()


func _physics_process(delta: float) -> void:
	if global_position.y < -10.0:
		queue_free()
		return
	if _dead:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	if _hero:
		if _night:
			velocity.x = 0
			velocity.z = 0
			move_and_slide()
			_hero_attack(delta)
		else:
			_hero_wander(delta)
			move_and_slide()
		return
	if _biter:
		if _night:
			_biter_attack(delta)
		else:
			_hero_wander(delta)
		move_and_slide()
		return
	if _dialog_opened:
		velocity.x = 0
		velocity.z = 0
		move_and_slide()
		return
	var player := get_tree().get_first_node_in_group("player") as Node3D
	if player:
		var to := player.global_position - global_position
		to.y = 0
		var dist := to.length()
		if dist <= STOP_RANGE:
			velocity.x = 0
			velocity.z = 0
			_dialog_opened = true
			_raise_head()
			reached_player.emit()
		elif dist > 0.1:
			var dir := to / dist
			dir = _avoid_obstacles(dir)
			rotation.y = atan2(dir.x, dir.z)
			velocity.x = dir.x * WALK_SPEED
			velocity.z = dir.z * WALK_SPEED
			_animate_walk(delta)
	move_and_slide()


func _raise_head() -> void:
	var t := create_tween().set_parallel(true)
	t.tween_property(_head, "position:y", _head_rest_y + 0.3, 0.4).set_ease(Tween.EASE_OUT)
	t.tween_property(_head, "rotation:x", -0.35, 0.4).set_ease(Tween.EASE_OUT)


func _lower_head() -> void:
	var t := create_tween().set_parallel(true)
	t.tween_property(_head, "position:y", _head_rest_y, 0.4).set_ease(Tween.EASE_OUT)
	t.tween_property(_head, "rotation:x", 0.0, 0.4).set_ease(Tween.EASE_OUT)


func enter_biter_mode() -> void:
	_biter = true
	Audio.play_3d(global_position, "Pig_boost1.wav.ogg")
	_biter_pending = false
	_dialog_opened = false
	_hero_origin = global_position
	_lower_head()
	print("[PIG] enter_biter_mode at ", global_position)


func mark_biter_pending() -> void:
	_biter_pending = true
	_dialog_opened = true


func refuse_biter() -> void:
	die_like_zombie()


func _biter_attack(delta: float) -> void:
	_bite_cd = max(0.0, _bite_cd - delta)
	var target := _nearest_enemy()
	if target == null:
		velocity.x = 0
		velocity.z = 0
		return
	var to := target.global_position - global_position
	to.y = 0
	var dist := to.length()
	if dist < 0.1:
		return
	var dir := to / dist
	rotation.y = atan2(dir.x, dir.z)
	if dist > BITE_RANGE:
		velocity.x = dir.x * BITER_SPEED
		velocity.z = dir.z * BITER_SPEED
		_animate_walk(delta)
	else:
		velocity.x = 0
		velocity.z = 0
		if _bite_cd <= 0.0 and target.has_method("take_damage"):
			_bite_cd = BITE_CD
			for i in BITE_DAMAGE:
				target.take_damage()
			_play_bite()


func _play_bite() -> void:
	var t := create_tween()
	t.tween_property(_head, "rotation:x", 0.5, 0.1).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	t.tween_property(_head, "rotation:x", 0.0, 0.2).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


func enter_hero_mode() -> void:
	_hero = true
	Audio.play_3d(global_position, "Pig_boost1.wav.ogg")
	_dialog_opened = false
	_hero_origin = global_position
	if _beams.is_empty():
		_beams.append(_create_beam())
		_beams.append(_create_beam())


func die_like_zombie() -> void:
	if _dead:
		return
	_dead = true
	velocity = Vector3.ZERO
	for b in _beams:
		if is_instance_valid(b):
			b.queue_free()
	_beams.clear()
	var mats: Array = []
	for m in _all_meshes(self):
		var mi := m as MeshInstance3D
		if mi and mi.material_override:
			var dup: StandardMaterial3D = mi.material_override.duplicate()
			mi.material_override = dup
			mats.append(dup)
	var t := create_tween().set_parallel(true)
	t.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	t.tween_property(self, "rotation:z", rotation.z - 1.4, 1.6)
	t.tween_property(self, "position:y", position.y - 1.2, 1.6)
	for m in mats:
		var mat: StandardMaterial3D = m
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		t.tween_property(mat, "albedo_color:a", 0.0, 1.6)
	t.chain().tween_callback(queue_free)


func _all_meshes(node: Node) -> Array:
	var result: Array = []
	for child in node.get_children():
		if child is MeshInstance3D:
			result.append(child)
		result.append_array(_all_meshes(child))
	return result


func _hero_wander(delta: float) -> void:
	if _is_head_raised():
		_lower_head()
	_wander_timer -= delta
	if _wander_timer <= 0.0:
		_wander_timer = WANDER_INTERVAL
		var angle := randf() * TAU
		_wander_dir = Vector3(cos(angle), 0, sin(angle))
	var toward_origin := _hero_origin - global_position
	toward_origin.y = 0
	if toward_origin.length() > WANDER_RADIUS:
		_wander_dir = toward_origin.normalized()
	var dir := _avoid_obstacles(_wander_dir)
	rotation.y = atan2(dir.x, dir.z)
	velocity.x = dir.x * WANDER_SPEED
	velocity.z = dir.z * WANDER_SPEED
	_animate_walk(delta)


func _is_head_raised() -> bool:
	return _head.position.y > _head_rest_y + 0.05


func _hero_attack(delta: float) -> void:
	_laser_cd = max(0.0, _laser_cd - delta)
	var target := _nearest_enemy()
	if target == null:
		_hide_beams()
		return
	var to := target.global_position - global_position
	to.y = 0
	if to.length_squared() > 0.01:
		rotation.y = atan2(to.x, to.z)
	var eye_l := _head.to_global(Vector3(-0.13, 0.08, 0.26))
	var eye_r := _head.to_global(Vector3(0.13, 0.08, 0.26))
	var aim: Vector3 = target.global_position + Vector3(0, 0.9, 0)
	_update_beam(_beams[0], eye_l, aim)
	_update_beam(_beams[1], eye_r, aim)
	if _laser_cd <= 0.0:
		_laser_cd = LASER_INTERVAL
		if target.has_method("take_damage"):
			target.take_damage()


func _nearest_enemy() -> Node3D:
	var best: Node3D = null
	var best_d := LASER_RANGE
	for e in get_tree().get_nodes_in_group("enemy"):
		if not is_instance_valid(e):
			continue
		var n3 := e as Node3D
		if n3 == null:
			continue
		var d := global_position.distance_to(n3.global_position)
		if d < best_d:
			best_d = d
			best = n3
	return best


func _create_beam() -> MeshInstance3D:
	var beam := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.08, 0.08, 1.0)
	beam.mesh = box
	if _beam_mat == null:
		_beam_mat = StandardMaterial3D.new()
		_beam_mat.albedo_color = Color(1, 0.2, 0.1, 1)
		_beam_mat.emission_enabled = true
		_beam_mat.emission = Color(1, 0.3, 0.15)
		_beam_mat.emission_energy_multiplier = 5.0
		_beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = _beam_mat
	get_tree().current_scene.add_child(beam)
	beam.hide()
	return beam


func _update_beam(beam: MeshInstance3D, from: Vector3, to: Vector3) -> void:
	if not is_instance_valid(beam):
		return
	var dist := from.distance_to(to)
	if dist < 0.1:
		beam.hide()
		return
	beam.show()
	beam.global_position = (from + to) * 0.5
	beam.look_at(to, Vector3.UP)
	beam.scale = Vector3(1.0, 1.0, dist)


func _hide_beams() -> void:
	for b in _beams:
		if is_instance_valid(b):
			b.hide()


func _avoid_obstacles(dir: Vector3) -> Vector3:
	if not is_on_floor():
		return dir
	var space := get_world_3d().direct_space_state
	var wf := global_position + Vector3(0, 0.5, 0)
	var wq := PhysicsRayQueryParameters3D.create(wf, wf + dir * 1.0)
	wq.exclude = [get_rid()]
	var wall := space.intersect_ray(wq)
	var ff := global_position + dir * 0.9 + Vector3(0, 0.1, 0)
	var fq := PhysicsRayQueryParameters3D.create(ff, ff + Vector3(0, -2.0, 0))
	fq.exclude = [get_rid()]
	var floor_hit := space.intersect_ray(fq)
	if wall.is_empty() and not floor_hit.is_empty():
		return dir
	for ang in [PI / 3.0, -PI / 3.0, PI / 2.0, -PI / 2.0, PI * 2.0 / 3.0, -PI * 2.0 / 3.0]:
		var cand := dir.rotated(Vector3.UP, ang)
		var cf := global_position + cand * 0.9 + Vector3(0, 0.1, 0)
		var cq := PhysicsRayQueryParameters3D.create(cf, cf + Vector3(0, -2.0, 0))
		cq.exclude = [get_rid()]
		var cfloor := space.intersect_ray(cq)
		var cw := PhysicsRayQueryParameters3D.create(wf, wf + cand * 1.0)
		cw.exclude = [get_rid()]
		var cwall := space.intersect_ray(cw)
		if not cfloor.is_empty() and cwall.is_empty():
			return cand
	return Vector3.ZERO


func _animate_walk(delta: float) -> void:
	_walk_phase += delta * 8.0
	var s := sin(_walk_phase) * 0.45
	_legs[0].rotation.x = s
	_legs[1].rotation.x = -s
	_legs[2].rotation.x = -s
	_legs[3].rotation.x = s
