extends Area3D
## Стрела: летит к цели, при попадании в игрока отнимает еду. Raycast каждый кадр.

signal hit_player(amount: int)

const SPEED := 18.0
const GRAVITY := 4.0
const LIFETIME := 4.0

var _target := Vector3.ZERO
var _velocity := Vector3.ZERO
var _damage := 2
var _life := 0.0
var _done := false


func launch(from: Vector3, to: Vector3, damage: int) -> void:
	global_position = from
	_damage = damage
	_target = to
	var dir := (to - from).normalized()
	_velocity = dir * SPEED
	look_at(to, Vector3.UP)


func _physics_process(delta: float) -> void:
	if _done:
		return
	_life += delta
	if _life >= LIFETIME:
		queue_free()
		return
	_velocity.y -= GRAVITY * delta
	var from := global_position
	var to := global_position + _velocity * delta
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var body = hit.collider
		if body is Node and body.is_in_group("player"):
			hit_player.emit(_damage)
		queue_free()
		return
	global_position = to
	if _velocity.length_squared() > 0.01:
		look_at(global_position + _velocity.normalized(), Vector3.UP)
