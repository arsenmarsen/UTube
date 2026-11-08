extends Node3D

signal chicken_picked(item_id: String)
signal dirt_picked
signal pig_reached_player
signal arrow_picked
signal trader_reached
signal gold_picked
signal biter_reached
signal sword_trader_reached
signal player_hit(amount: int)
signal all_zombies_dead

const BED := preload("res://scenes/bed.tscn")
const FURNACE := preload("res://scenes/furnace.tscn")
const CHICKEN_MOB := preload("res://scenes/chicken_mob.tscn")
const COOKED := preload("res://scenes/chicken.tscn")
const CHICKEN_RAW := preload("res://scenes/chicken_raw.tscn")
const ZOMBIE := preload("res://scenes/zombie.tscn")
const BABY_ZOMBIE := preload("res://scenes/baby_zombie.tscn")
const SKELETON := preload("res://scenes/skeleton.tscn")
const CREEPER := preload("res://scenes/creeper.tscn")
const DIRT := preload("res://scenes/dirt.tscn")
const GOLD := preload("res://scenes/gold_pickup.tscn")
const BITER_PIG := preload("res://scenes/biter_pig.tscn")
const WITCH := preload("res://scenes/witch.tscn")
const CRACK_TEX := [
	preload("res://Assets/crack_0.png"),
	preload("res://Assets/crack_1.png"),
	preload("res://Assets/crack_2.png"),
	preload("res://Assets/crack_3.png"),
]
const MINE_TIME := 1.5
const PIG := preload("res://scenes/pig.tscn")
const ARROW_PICKUP := preload("res://scenes/arrow_pickup.tscn")
const GRASS := 0
const FIELD := 16

const MOB_COSTS := {"zombie": 1, "skeleton": 2, "creeper": 2, "baby": 4, "witch": 4}
const PROC_WAVE1_BASE := 10
const PROC_WAVE2_BASE := 15
const PROC_GROWTH := 2
const PROC_COUNT_MIN := 6
const PROC_COUNT_MAX := 12

@onready var grid: GridMap = $Grid

var _zombies_alive := 0
var _wave_index := 0
var _waves_this_night := 2
var _night_active := false
var _night_number := 0
var _chicken_alive := false
var _chicken_node: Node = null
var _pig_node: Node = null
var _mining_cell := Vector3i(-999, -999, -999)
var _mining_timer := 0.0
var _mining_overlay: MeshInstance3D
var _trader_node: Node = null
var _biter_node: Node = null
var _sword_trader_node: Node = null


func _ready() -> void:
	_spawn_field()
	_spawn_bed()
	_mining_overlay = _make_crack_overlay()
	add_child(_mining_overlay)


func _spawn_baby_zombie_day0() -> void:
	var b: Node3D = BABY_ZOMBIE.instantiate()
	b.position = _edge_position()
	b.player_hit.connect(_on_zombie_hit)
	b.died.connect(_on_baby_zombie_dead_drop)
	add_child(b)


func _spawn_pig() -> void:
	var p: Node3D = PIG.instantiate()
	p.position = _edge_position()
	p.reached_player.connect(_on_pig_reached)
	_pig_node = p
	add_child(p)


func spawn_trader() -> void:
	if is_instance_valid(_trader_node):
		return
	var p: Node3D = PIG.instantiate()
	p.position = _edge_position()
	p.reached_player.connect(_on_trader_reached)
	p.become_merchant()
	_trader_node = p
	add_child(p)


func spawn_biter() -> void:
	if is_instance_valid(_biter_node):
		return
	var p: Node3D = BITER_PIG.instantiate()
	p.position = _edge_position()
	p.reached_player.connect(_on_biter_reached)
	_biter_node = p
	add_child(p)


func _on_biter_reached() -> void:
	biter_reached.emit()


func spawn_witch() -> void:
	var w: Node3D = WITCH.instantiate()
	w.position = _edge_position()
	w.player_hit.connect(_on_zombie_hit)
	w.died.connect(_on_witch_died)
	add_child(w)


func spawn_sword_trader() -> void:
	if is_instance_valid(_sword_trader_node):
		return
	var p: Node3D = PIG.instantiate()
	p.position = _edge_position()
	p.reached_player.connect(_on_sword_trader_reached)
	p.become_sword_merchant()
	_sword_trader_node = p
	add_child(p)


func get_sword_trader() -> Node3D:
	if is_instance_valid(_sword_trader_node):
		return _sword_trader_node
	return null


func _on_sword_trader_reached() -> void:
	sword_trader_reached.emit()


func get_biter() -> Node3D:
	if is_instance_valid(_biter_node):
		return _biter_node
	return null


func get_trader() -> Node3D:
	if is_instance_valid(_trader_node):
		return _trader_node
	return null


func _on_trader_reached() -> void:
	trader_reached.emit()


func get_pig() -> Node3D:
	if is_instance_valid(_pig_node):
		return _pig_node
	return null


func _on_pig_reached() -> void:
	pig_reached_player.emit()


func spawn_pig() -> void:
	if is_instance_valid(_pig_node):
		return
	_spawn_pig()


func _spawn_field() -> void:
	var r2 := FIELD * FIELD
	for x in range(-FIELD, FIELD):
		for z in range(-FIELD, FIELD):
			if x * x + z * z <= r2:
				grid.set_cell_item(Vector3i(x, 0, z), GRASS)


func _spawn_bed() -> void:
	var bed: Node3D = BED.instantiate()
	bed.position = Vector3(0, 1.0, 0)
	add_child(bed)
	var furnace: Node3D = FURNACE.instantiate()
	furnace.position = Vector3(2, 1.5, 0)
	add_child(furnace)


func start_night() -> void:
	if _night_active:
		return
	_night_active = true
	_zombies_alive = 0
	_wave_index = 0
	if _night_number == 3 or _night_number == 5 or _night_number >= 7:
		_waves_this_night = 2
	elif _night_number >= 2:
		_waves_this_night = 3
	else:
		_waves_this_night = 2
	_spawn_next_wave()


func _generate_wave_dynamic(score: int) -> Dictionary:
	var counts := {"zombie": 0, "skeleton": 0, "creeper": 0, "baby": 0, "witch": 0}
	var target := randi_range(PROC_COUNT_MIN, PROC_COUNT_MAX)
	var remaining := score
	var placed := 0
	while placed < target:
		var slots_left := target - placed
		var reserve := slots_left - 1
		var max_cost := mini(4, remaining - reserve)
		if max_cost <= 0:
			break
		var roll := randf()
		var pick := "zombie"
		if max_cost >= 4 and roll < 0.20:
			pick = "witch" if randf() < 0.5 else "baby"
		elif max_cost >= 2 and roll < 0.65:
			pick = "skeleton" if randf() < 0.5 else "creeper"
		counts[pick] += 1
		remaining -= MOB_COSTS[pick]
		placed += 1
	while remaining > 0 and placed < target:
		counts["zombie"] += 1
		remaining -= 1
		placed += 1
	return counts


func _spawn_next_wave() -> void:
	_wave_index += 1
	var z := 0
	var s := 0
	var c := 0
	var b := 0
	var wcount := 0
	if _night_number == 0:
		z = 3
	elif _night_number == 1:
		if _wave_index == 1:
			z = 3; s = 1
		else:
			z = 2; s = 2
	elif _night_number == 3:
		if _wave_index == 1:
			z = 2; s = 7
		else:
			c = 1
	elif _night_number == 4:
		if _wave_index == 1:
			b = 2
		else:
			c = 2; b = 1; s = 2
	elif _night_number == 5:
		if _wave_index == 1:
			c = 3; s = 4; b = 1
		else:
			b = 2; z = 4
	elif _night_number == 6:
		if _wave_index == 1:
			z = 0
		elif _wave_index == 2:
			s = 4
		else:
			z = 0
	elif _night_number == 7:
		if _wave_index == 1:
			b = 1
		else:
			z = 7; b = 2
	elif _night_number >= 8:
		var base_score: int = PROC_WAVE1_BASE if _wave_index == 1 else PROC_WAVE2_BASE
		var score: int = base_score + (_night_number - 8) * PROC_GROWTH
		var counts := _generate_wave_dynamic(score)
		z = counts["zombie"]
		s = counts["skeleton"]
		c = counts["creeper"]
		b = counts["baby"]
		wcount = counts["witch"]
		print("[WAVE] night=", _night_number, " wave=", _wave_index, " score=", score, " counts=", counts)
	else:
		if _wave_index == 1:
			z = 2; s = 1; c = 1
		elif _wave_index == 2:
			s = 3; c = 1
		else:
			c = 3
	for i in z:
		var mob: Node3D = ZOMBIE.instantiate()
		mob.position = _edge_position()
		mob.player_hit.connect(_on_zombie_hit)
		mob.died.connect(_on_zombie_dead_drop)
		_zombies_alive += 1
		add_child(mob)
	for i in s:
		var mob: Node3D = SKELETON.instantiate()
		mob.position = _edge_position()
		mob.player_hit.connect(_on_zombie_hit)
		mob.died.connect(_on_skeleton_dead_drop)
		_zombies_alive += 1
		add_child(mob)
	for i in c:
		var mob: Node3D = CREEPER.instantiate()
		mob.position = _edge_position()
		mob.player_hit.connect(_on_zombie_hit)
		mob.died.connect(_on_zombie_died)
		mob.exploded.connect(_on_creeper_exploded)
		_zombies_alive += 1
		add_child(mob)
	for i in b:
		var mob: Node3D = BABY_ZOMBIE.instantiate()
		mob.position = _edge_position()
		mob.player_hit.connect(_on_zombie_hit)
		mob.died.connect(_on_baby_zombie_dead_drop)
		_zombies_alive += 1
		add_child(mob)
	for i in wcount:
		var witch_node_dyn: Node3D = WITCH.instantiate()
		witch_node_dyn.position = _edge_position()
		witch_node_dyn.player_hit.connect(_on_zombie_hit)
		witch_node_dyn.died.connect(_on_witch_died)
		_zombies_alive += 1
		add_child(witch_node_dyn)
	if _night_number == 6:
		var witch_count := 0
		if _wave_index == 1:
			witch_count = 1
		elif _wave_index == 2:
			witch_count = 1
		else:
			witch_count = 2
		for i in witch_count:
			var witch_node6: Node3D = WITCH.instantiate()
			witch_node6.position = _edge_position()
			witch_node6.player_hit.connect(_on_zombie_hit)
			witch_node6.died.connect(_on_witch_died)
			_zombies_alive += 1
			add_child(witch_node6)


func _edge_position() -> Vector3:
	for attempt in 30:
		var r := FIELD - 2
		var angle := randf() * TAU
		var px := cos(angle) * r
		var pz := sin(angle) * r
		var p := Vector3(px, 1.0, pz)
		var cell := Vector3i(int(px), 0, int(pz))
		if grid.get_cell_item(cell) != GridMap.INVALID_CELL_ITEM:
			return p
	return Vector3(0, 1.5, 0)


func _on_zombie_hit(amount: int) -> void:
	player_hit.emit(amount)


func _on_baby_zombie_dead_drop(pos: Vector3) -> void:
	var gold: Node3D = GOLD.instantiate()
	gold.position = pos + Vector3(0, 0.5, 0)
	gold.picked_up.connect(_on_gold_picked)
	add_child(gold)
	_on_zombie_died()


func _on_gold_picked() -> void:
	gold_picked.emit()


func register_summoned_mob(mob: Node3D) -> void:
	if mob.has_signal("player_hit"):
		mob.player_hit.connect(_on_zombie_hit)
	if mob.has_signal("died"):
		var baby := mob.scene_file_path.contains("baby_zombie")
		if baby:
			mob.died.connect(_on_baby_zombie_dead_drop)
		elif mob.scene_file_path.contains("creeper"):
			mob.died.connect(_on_zombie_died)
			if mob.has_signal("exploded"):
				mob.exploded.connect(_on_creeper_exploded)
		elif mob.scene_file_path.contains("skeleton"):
			mob.died.connect(_on_skeleton_dead_drop)
		else:
			mob.died.connect(_on_zombie_dead_drop)
	_zombies_alive += 1


func _on_witch_died(pos: Vector3) -> void:
	var gold: Node3D = GOLD.instantiate()
	gold.position = pos + Vector3(0, 0.5, 0)
	gold.picked_up.connect(_on_gold_picked)
	add_child(gold)
	_on_zombie_died()


func _on_zombie_dead_drop(pos: Vector3) -> void:
	var dirt: Node3D = DIRT.instantiate()
	dirt.position = pos + Vector3(0, 0.5, 0)
	dirt.picked_up.connect(_on_dirt_picked)
	add_child(dirt)
	_on_zombie_died()


func _on_dirt_picked() -> void:
	dirt_picked.emit()


func _on_skeleton_dead_drop(pos: Vector3) -> void:
	var arrow: Node3D = ARROW_PICKUP.instantiate()
	arrow.position = pos + Vector3(0, 0.5, 0)
	arrow.picked_up.connect(_on_arrow_picked)
	add_child(arrow)
	_on_zombie_died()


func _on_arrow_picked() -> void:
	arrow_picked.emit()


func _on_zombie_died() -> void:
	_zombies_alive -= 1
	if not _night_active or _zombies_alive > 0:
		return
	if _wave_index < _waves_this_night:
		_spawn_next_wave()
	else:
		_night_active = false
		_night_number += 1
		all_zombies_dead.emit()


func _on_creeper_exploded(pos: Vector3) -> void:
	var ground := grid.to_local(pos)
	ground.y = 0.0
	var center := grid.local_to_map(ground)
	var candidates: Array[Vector3i] = []
	for dx in 2:
		for dz in 2:
			candidates.append(center + Vector3i(dx, 0, dz))
	candidates.shuffle()
	var broken := 0
	for cell in candidates:
		if broken >= 3:
			break
		if grid.get_cell_item(cell) != GridMap.INVALID_CELL_ITEM:
			grid.set_cell_item(cell, GridMap.INVALID_CELL_ITEM)
			broken += 1


func spawn_chicken() -> void:
	if _chicken_alive and is_instance_valid(_chicken_node):
		return
	var c: Node3D = CHICKEN_MOB.instantiate()
	var x := randi_range(-FIELD + 2, FIELD - 2)
	var z := randi_range(-FIELD + 2, FIELD - 2)
	c.position = Vector3(x, 1.0, z)
	c.died_at.connect(_on_chicken_died)
	_chicken_alive = true
	_chicken_node = c
	add_child(c)


func _on_chicken_died(pos: Vector3) -> void:
	_chicken_alive = false
	_chicken_node = null
	var drop: Node3D = CHICKEN_RAW.instantiate()
	drop.position = pos + Vector3(0, 0.3, 0)
	drop.picked_up.connect(_on_raw_picked.bind(drop.item_id))
	add_child(drop)
	if not _night_active:
		await get_tree().create_timer(2.0).timeout
		if not _night_active:
			spawn_chicken()


func _make_crack_overlay() -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = Vector3(1.005, 1.005, 1.005)
	mi.mesh = b
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = CRACK_TEX[0]
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	mat.render_priority = 1
	mi.material_override = mat
	mi.hide()
	return mi


func cancel_mining() -> void:
	_mining_cell = Vector3i(-999, -999, -999)
	_mining_timer = 0.0
	if _mining_overlay:
		_mining_overlay.hide()


func _process(delta: float) -> void:
	if _mining_cell.x == -999:
		return
	_mining_timer += delta
	var stage_f := _mining_timer / MINE_TIME * 4.0
	var stage := int(clamp(stage_f, 0, 3))
	var mat := _mining_overlay.material_override as StandardMaterial3D
	if mat:
		mat.albedo_texture = CRACK_TEX[stage]
	if _mining_timer >= MINE_TIME:
		grid.set_cell_item(_mining_cell, GridMap.INVALID_CELL_ITEM)
		cancel_mining()


func on_break_requested(collider: Object, hit_pos: Vector3) -> void:
	if collider == null:
		return
	if collider.has_method("take_damage"):
		collider.take_damage()
	elif collider == grid:
		var local := grid.to_local(hit_pos)
		var cell := grid.local_to_map(local)
		if cell == _mining_cell:
			return
		if grid.get_cell_item(cell) == GridMap.INVALID_CELL_ITEM:
			return
		_mining_cell = cell
		_mining_timer = 0.0
		var world_pos := grid.to_global(grid.map_to_local(cell))
		_mining_overlay.global_position = world_pos
		_mining_overlay.global_rotation = Vector3.ZERO
		_mining_overlay.show()
		var mat := _mining_overlay.material_override as StandardMaterial3D
		if mat:
			mat.albedo_texture = CRACK_TEX[0]


func _on_cooked_picked() -> void:
	chicken_picked.emit("chicken")


func _on_raw_picked(item_id: String) -> void:
	chicken_picked.emit(item_id)
