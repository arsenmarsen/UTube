extends CharacterBody3D
## Свинья: идёт к игроку, при подходе открывает диалог. Неуязвима.

signal reached_player

const WALK_SPEED := 1.2
const GRAVITY := 22.0
const STOP_RANGE := 2.5

@onready var _legs: Array[Node3D] = [$LegFrontLeft, $LegFrontRight, $LegBackLeft, $LegBackRight]

var _walk_phase := 0.0
var _dialog_opened := false


func _physics_process(delta: float) -> void:
	if global_position.y < -10.0:
		queue_free()
		return
	if not is_on_floor():
		velocity.y -= GRAVITY * delta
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
			reached_player.emit()
		elif dist > 0.1:
			var dir := to / dist
			dir = _avoid_obstacles(dir)
			rotation.y = atan2(dir.x, dir.z)
			velocity.x = dir.x * WALK_SPEED
			velocity.z = dir.z * WALK_SPEED
			_animate_walk(delta)
	move_and_slide()


func _avoid_obstacles(dir: Vector3) -> Vector3:
	if not is_on_floor():
		return dir
	var space := get_world_3d().direct_space_state
	var wall_from := global_position + Vector3(0, 0.5, 0)
	var wq := PhysicsRayQueryParameters3D.create(wall_from, wall_from + dir * 1.0)
	wq.exclude = [get_rid()]
	var wall := space.intersect_ray(wq)
	var floor_from := global_position + dir * 0.9 + Vector3(0, 0.1, 0)
	var fq := PhysicsRayQueryParameters3D.create(floor_from, floor_from + Vector3(0, -2.0, 0))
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
		var cw := PhysicsRayQueryParameters3D.create(wall_from, wall_from + cand * 1.0)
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
