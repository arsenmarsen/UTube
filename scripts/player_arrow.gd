extends Area3D
## Стрела игрока: летит по направлению, наносит урон врагам.

const SPEED := 28.0
const GRAVITY := 3.0
const LIFETIME := 4.0
const DAMAGE := 5

var _velocity := Vector3.ZERO
var _life := 0.0
var _done := false


func launch(from: Vector3, dir: Vector3) -> void:
	global_position = from
	_velocity = dir.normalized() * SPEED
	if _velocity.length_squared() > 0.01:
		look_at(global_position + _velocity.normalized(), Vector3.UP)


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
		if body is Node and body.is_in_group("enemy"):
			Audio.play_3d_rand(global_position, ["Arrow_hit1.ogg", "Arrow_hit4.ogg"])
			if body.has_method("take_damage"):
				for i in DAMAGE:
					body.take_damage()
		queue_free()
		return
	global_position = to
	if _velocity.length_squared() > 0.01:
		look_at(global_position + _velocity.normalized(), Vector3.UP)
