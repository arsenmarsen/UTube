extends CharacterBody3D

signal break_requested(collider: Object, hit_pos: Vector3)
signal break_cancel
signal ate(amount: int)
signal fell_off_map

const SPEED := 4.5
const JUMP := 6.5
const GRAVITY := 22.0
const REACH := 5.0
const SENSITIVITY := 0.0022
const PITCH_LIMIT := 1.45
const EAT_TIME := 2.0
const EAT_HEAL := 12
const BOW_FOV := 55.0
const BASE_FOV := 70.0
const PLAYER_ARROW := preload("res://scenes/player_arrow.tscn")

@onready var head: Node3D = $Head
@onready var camera: Camera3D = $Head/Camera3D
@onready var hand: Node3D = get_node_or_null("Head/Camera3D/Hand")

var _held := {}
var _move := Vector2.ZERO
var _yaw := 0.0
var _pitch := 0.0
var _jump := false
var _right_down := false
var _eat_elapsed := 0.0
var _eating := false
var _eat_sound_timer := 0.0
var _aiming := false
var _hotbar: Node = null
var _mining := false
var _grid: GridMap = null
var _knockback := Vector3.ZERO
var _bob_phase := 0.0
var _bob_amount := 0.0
var _head_rest_y := 0.75
var _bob_node: Node3D = null
var _bob_rest: Vector3
var _bob_rest_rot: Vector3


func _ready() -> void:
	add_to_group("player")
	_head_rest_y = head.position.y
	_bob_node = get_node_or_null("Head/Camera3D/Hand/Bob")
	if _bob_node:
		_bob_rest = _bob_node.position
		_bob_rest_rot = _bob_node.rotation
	if not OS.has_feature("mobile"):
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)


func bind_hotbar(hb: Node) -> void:
	_hotbar = hb
	hb.selection_changed.connect(_on_slot_changed)
	_on_slot_changed(hb.selected)


func bind_grid(g: GridMap) -> void:
	_grid = g


func _on_slot_changed(_index: int) -> void:
	if not hand:
		return
	if not _hotbar:
		hand.hide_all()
		return
	var id: String = _hotbar.selected_id()
	var cnt: int = _hotbar.selected_count()
	if cnt <= 0:
		hand.hide_all()
		return
	if id == "chicken":
		hand.show_chicken()
	elif id == "chicken_raw":
		hand.show_chicken_raw()
	elif id == "dirt":
		hand.show_dirt()
	elif id == "arrow":
		hand.show_arrow()
	elif id == "bow":
		hand.show_bow()
	elif id == "gold":
		hand.show_gold()
	elif id == "sword":
		hand.show_sword()
	else:
		hand.hide_all()


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().get_nodes_in_group("modal_dialog").size() > 0:
		return
	if event is InputEventMouseMotion:
		if Input.get_mouse_mode() == Input.MOUSE_MODE_CAPTURED:
			look(event.relative)
	elif event is InputEventMouseButton:
		_on_mouse_button(event)
	elif event is InputEventKey:
		_on_key(event)


func _on_mouse_button(event: InputEventMouseButton) -> void:
	if event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			if Input.get_mouse_mode() != Input.MOUSE_MODE_CAPTURED:
				Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
			attack()
			_start_mining()
		else:
			attack_release()
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		if event.pressed:
			_right_down = true
			var f := _raycast_furnace()
			if f:
				var ui := get_tree().get_first_node_in_group("furnace_ui")
				if ui:
					ui.open(f)
				return
			if _hotbar and _hotbar.selected_id() == "dirt":
				_try_place_block()
			elif _hotbar and _hotbar.selected_id() in ["chicken", "chicken_raw"]:
				_try_start_eating()
			elif _hotbar and _hotbar.selected_id() == "bow":
				_start_aiming()
		else:
			_right_down = false
			_cancel_eating()
			if _aiming:
				_fire_bow()


func _raycast_furnace() -> Node:
	var dir := -camera.global_transform.basis.z
	var from := camera.global_position
	var to := from + dir * REACH
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return null
	var col = hit.collider
	if col and col.is_in_group("furnace"):
		return col
	return null


func _start_aiming() -> void:
	if not _hotbar or _hotbar.count_of("arrow") <= 0:
		return
	_aiming = true
	var t := create_tween()
	t.tween_property(camera, "fov", BOW_FOV, 0.15)


func _fire_bow() -> void:
	_aiming = false
	Audio.play("Bow_shoot.ogg")
	var t := create_tween()
	t.tween_property(camera, "fov", BASE_FOV, 0.15)
	if not _hotbar or _hotbar.count_of("arrow") <= 0:
		return
	_hotbar.remove_many("arrow", 1)
	_on_slot_changed(_hotbar.selected)
	var dir := -camera.global_transform.basis.z
	var from := camera.global_position + dir * 0.5
	var arrow: Area3D = PLAYER_ARROW.instantiate()
	get_tree().current_scene.add_child(arrow)
	arrow.launch(from, dir)


func _try_start_eating() -> void:
	if not _hotbar:
		return
	if not ["chicken", "chicken_raw"].has(_hotbar.selected_id()):
		return
	if _hotbar.selected_count() <= 0:
		return
	_eating = true
	_eat_elapsed = 0.0
	_eat_sound_timer = 0.0
	if hand:
		hand.start_eating()


func _cancel_eating() -> void:
	if not _eating:
		return
	_eating = false
	_eat_elapsed = 0.0
	if hand:
		hand.stop_eating()


func _on_key(event: InputEventKey) -> void:
	if event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		if event.pressed:
			Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
		return
	var code := event.physical_keycode
	if event.pressed:
		_held[code] = true
		if code == KEY_SPACE:
			_jump = true
	else:
		_held.erase(code)
	_update_move()


func _update_move() -> void:
	var x := float(_held.has(KEY_D) or _held.has(KEY_RIGHT)) - float(_held.has(KEY_A) or _held.has(KEY_LEFT))
	var y := float(_held.has(KEY_S) or _held.has(KEY_DOWN)) - float(_held.has(KEY_W) or _held.has(KEY_UP))
	set_move(Vector2(x, y))


func set_move(direction: Vector2) -> void:
	_move = direction.limit_length(1.0)


func look(relative: Vector2) -> void:
	_yaw -= relative.x * SENSITIVITY
	_pitch = clampf(_pitch - relative.y * SENSITIVITY, -PITCH_LIMIT, PITCH_LIMIT)
	rotation.y = _yaw
	head.rotation.x = _pitch


var _shake_time := 0.0
var _shake_dur := 0.0
var _shake_amp := 0.0


func on_hit() -> void:
	Audio.play_rand(["Zombie_hit_metal1.ogg", "Zombie_hit_metal2.ogg", "Zombie_hit_metal3.ogg"])
	if is_on_floor():
		velocity.y = 3.5
	_shake_dur = 0.35
	_shake_time = 0.35
	_shake_amp = 0.06
	var back := head.global_transform.basis.z
	back.y = 0
	back = back.normalized()
	_knockback = back * 5.5
	var t := create_tween()
	t.tween_property(head, "rotation:x", _pitch + 0.2, 0.08)
	t.tween_property(head, "rotation:x", _pitch, 0.28)


func _apply_shake(delta: float) -> void:
	if _shake_time <= 0.0:
		return
	_shake_time = max(0.0, _shake_time - delta)
	var k := _shake_time / _shake_dur
	var offset := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _shake_amp * k
	camera.h_offset = offset.x
	camera.v_offset = offset.y
	if _shake_time <= 0.0:
		camera.h_offset = 0.0
		camera.v_offset = 0.0


func _try_place_block() -> void:
	if not _grid or not _hotbar:
		return
	if _hotbar.selected_count() <= 0:
		return
	var dir := -camera.global_transform.basis.z
	var from := camera.global_position
	var to := from + dir * REACH
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return
	if hit.collider != _grid:
		return
	var place_pos: Vector3 = hit.position + hit.normal * 0.5
	var cell := _grid.local_to_map(_grid.to_local(place_pos))
	if _grid.get_cell_item(cell) != GridMap.INVALID_CELL_ITEM:
		return
	_grid.set_cell_item(cell, 0)
	_hotbar.remove_one(_hotbar.selected)
	_on_slot_changed(_hotbar.selected)


func _start_mining() -> void:
	_mining = true


func attack_release() -> void:
	if _mining:
		_mining = false
		break_cancel.emit()


func attack() -> void:
	if _eating:
		return
	if hand:
		hand.swing()
	var dir := -camera.global_transform.basis.z
	var from := camera.global_position + dir * 0.5
	var to := from + dir * REACH
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var target = hit.collider
		if _hotbar and _hotbar.selected_id() == "sword" and target is Node and target.is_in_group("enemy") and target.has_method("take_damage"):
			target.take_damage()
		var pos: Vector3 = hit.position - hit.normal * 0.05
		break_requested.emit(target, pos)


func _physics_process(delta: float) -> void:
	if get_tree().get_nodes_in_group("modal_dialog").size() > 0:
		_move = Vector2.ZERO
		_held.clear()
		_jump = false
		velocity.x = 0
		velocity.z = 0
		if _aiming:
			_aiming = false
			var bt := create_tween()
			bt.tween_property(camera, "fov", BASE_FOV, 0.15)
	if global_position.y < -10.0:
		fell_off_map.emit()
		global_position = Vector3(0, 3, 0)
		velocity = Vector3.ZERO
		return
	if _eating:
		_eat_elapsed += delta
		_eat_sound_timer -= delta
		if _eat_sound_timer <= 0.0:
			_eat_sound_timer = 0.2
			Audio.play_rand(["Eat1.ogg", "Eat2.ogg", "Eat3.ogg"])
		if not _right_down:
			_cancel_eating()
		elif _eat_elapsed >= EAT_TIME:
			_finish_eating()
	if not is_on_floor():
		_jump = false
		velocity.y -= GRAVITY * delta
	elif _jump:
		velocity.y = JUMP
		_jump = false
	else:
		velocity.y = 0.0
	var wish := global_transform.basis * Vector3(_move.x, 0.0, _move.y)
	velocity.x = wish.x * SPEED
	velocity.z = wish.z * SPEED
	if _knockback.length() > 0.05:
		velocity.x += _knockback.x
		velocity.z += _knockback.z
		_knockback = _knockback.move_toward(Vector3.ZERO, delta * 14.0)
	move_and_slide()
	_apply_bob(delta)
	_apply_shake(delta)


func _apply_bob(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	var moving := is_on_floor() and speed > 0.5 and _move.length() > 0.1
	if moving:
		_bob_phase += delta * 14.0
		_bob_amount = min(1.0, _bob_amount + delta * 5.0)
	else:
		_bob_amount = max(0.0, _bob_amount - delta * 5.0)
	var s := sin(_bob_phase)
	var c := cos(_bob_phase * 0.5)
	head.position.y = _head_rest_y + s * 0.06 * _bob_amount
	if _bob_node:
		_bob_node.position = _bob_rest + Vector3(c * 0.008, s * 0.01, 0) * _bob_amount
		_bob_node.rotation = _bob_rest_rot + Vector3(s * 0.04, c * 0.03, 0) * _bob_amount


func _finish_eating() -> void:
	_eating = false
	Audio.play("Burp.ogg")
	_eat_elapsed = 0.0
	if hand:
		hand.stop_eating()
	var heal := EAT_HEAL
	if _hotbar and _hotbar.selected_id() == "chicken_raw":
		heal = 1
	if _hotbar:
		_hotbar.remove_one(_hotbar.selected)
		_on_slot_changed(_hotbar.selected)
	ate.emit(heal)
