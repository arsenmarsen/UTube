extends CharacterBody3D
## Свинья: идёт к игроку, диалог, режим героя (лазеры) или смерть.

signal reached_player

const WALK_SPEED := 1.2
const GRAVITY := 22.0
const STOP_RANGE := 2.5
const LASER_INTERVAL := 1.0
const LASER_RANGE := 25.0

@onready var _legs: Array[Node3D] = [$LegFrontLeft, $LegFrontRight, $LegBackLeft, $LegBackRight]
@onready var _head: Node3D = $Head

var _walk_phase := 0.0
var _dialog_opened := false
var _hero := false
var _laser_cd := 0.0
var _head_rest_y := 0.0
var _dead := false


func _ready() -> void:
	_head_rest_y = _head.position.y


func _physics_process(delta: float) -> void:
	if global_position.y < -10.0:
		queue_free()
		return
	if _dead:
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
	if _hero:
		velocity.x = 0
		velocity.z = 0
		move_and_slide()
		_hero_lasers(delta)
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


func enter_hero_mode() -> void:
	_hero = true
	_dialog_opened = false


func die_like_zombie() -> void:
	if _dead:
		return
	_dead = true
	velocity = Vector3.ZERO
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


func _hero_lasers(delta: float) -> void:
	_laser_cd = max(0.0, _laser_cd - delta)
	if _laser_cd > 0.0:
		return
	var target := _nearest_enemy()
	if target == null:
		return
	_laser_cd = LASER_INTERVAL
	var eye_l := _head.to_global(Vector3(-0.15, 0.15, 0.26))
	var eye_r := _head.to_global(Vector3(0.15, 0.15, 0.26))
	var aim: Vector3 = target.global_position + Vector3(0, 0.9, 0)
	_spawn_beam(eye_l, aim)
	_spawn_beam(eye_r, aim)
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


func _spawn_beam(from: Vector3, to: Vector3) -> void:
	var dist := from.distance_to(to)
	if dist < 0.1:
		return
	var beam := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.06, 0.06, dist)
	beam.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1, 0.25, 0.15, 1)
	mat.emission_enabled = true
	mat.emission = Color(1, 0.4, 0.2)
	mat.emission_energy_multiplier = 4.0
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam.material_override = mat
	get_tree().current_scene.add_child(beam)
	beam.global_position = (from + to) * 0.5
	beam.look_at(to, Vector3.UP)
	var t := beam.create_tween()
	t.tween_property(mat, "albedo_color:a", 0.0, 0.2)
	t.tween_callback(beam.queue_free)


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
	for ang in [PI / 3.0, -PI / 3.0, PI / 2.0, -PI / 2.0]:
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
	return dir


func _animate_walk(delta: float) -> void:
	_walk_phase += delta * 8.0
	var s := sin(_walk_phase) * 0.45
	_legs[0].rotation.x = s
	_legs[1].rotation.x = -s
	_legs[2].rotation.x = -s
	_legs[3].rotation.x = s
