extends Node3D

const MENU := "res://scenes/menu.tscn"

var world: Node3D
var player: CharacterBody3D
var touch_ui: Control
var hunger: Control
var hotbar: Control
var day_cycle: Control
var dialog: CanvasLayer
var _post7_active := false
var _post7_is_hero := false


func _ready() -> void:
	world = $World
	player = $Player
	touch_ui = get_node_or_null("UI/TouchUI")
	hunger = get_node_or_null("UI/Hunger")
	hotbar = get_node_or_null("UI/Hotbar")
	day_cycle = get_node_or_null("UI/DayCycle")
	dialog = get_node_or_null("Dialog")
	player.break_requested.connect(world.on_break_requested)
	player.break_cancel.connect(world.cancel_mining)
	player.fell_off_map.connect(_on_fell_off_map)
	if hunger:
		player.ate.connect(hunger.feed)
		hunger.died.connect(_on_died)
	if hotbar:
		player.bind_hotbar(hotbar)
	player.bind_grid(world.grid)
	world.chicken_picked.connect(_on_chicken_picked)
	world.dirt_picked.connect(_on_dirt_picked)
	world.arrow_picked.connect(_on_arrow_picked)
	world.gold_picked.connect(_on_gold_picked)
	world.pig_reached_player.connect(_on_pig_reached)
	if dialog:
		dialog.accepted.connect(_on_pig_accepted)
		dialog.refused.connect(_on_pig_refused)
	world.trader_reached.connect(_on_trader_reached)
	world.biter_reached.connect(_on_biter_reached)
	world.sword_trader_reached.connect(_on_sword_trader_reached)
	if dialog:
		dialog.accepted.connect(_on_sword_accepted)
		dialog.refused.connect(_on_sword_refused)
	if dialog:
		dialog.trade_accepted.connect(_on_trade_accepted)
		dialog.trade_refused.connect(_on_trade_refused)
	if day_cycle:
		day_cycle.setup($Sun, $Environment)
		day_cycle.night_started.connect(world.start_night)
		day_cycle.night_started.connect(_on_night_started)
		day_cycle.day_started.connect(_on_day_started)
	world.player_hit.connect(_on_player_hit)
	world.all_zombies_dead.connect(_on_all_zombies_dead)
	world.spawn_chicken()
	if touch_ui:
		if OS.has_feature("mobile"):
			touch_ui.move_changed.connect(player.set_move)
			touch_ui.look_delta.connect(player.look)
			touch_ui.break_block.connect(player.attack)
		else:
			touch_ui.hide()


func _on_player_hit(amount: int) -> void:
	if hunger:
		hunger.damage(amount)
	player.on_hit()


func _on_all_zombies_dead() -> void:
	if day_cycle:
		day_cycle.start_day()


func _on_sword_trader_reached() -> void:
	if dialog:
		var has_gold: bool = hotbar != null and hotbar.count_of("gold") >= 5
		dialog.show_sword_offer(has_gold)
		var trader: Node3D = world.get_sword_trader()
		if trader:
			trader.mark_biter_pending()


func _on_sword_accepted() -> void:
	if hotbar and hotbar.remove_many("gold", 5):
		hotbar.add_item("sword", 1)
		for i in 9:
			if hotbar.items[i].id == "sword":
				hotbar.select(i)
				player._on_slot_changed(hotbar.selected)
				break
	var trader: Node3D = world.get_sword_trader()
	if trader:
		trader.die_like_zombie()


func _on_sword_refused() -> void:
	var trader: Node3D = world.get_sword_trader()
	if trader:
		trader.die_like_zombie()


func _on_biter_reached() -> void:
	if not dialog:
		return
	if _post7_active:
		var has_gold5: bool = hotbar != null and hotbar.count_of("gold") >= 5
		dialog.show_post7_offer(has_gold5, false)
		var biter_p: Node3D = world.get_biter()
		if biter_p:
			biter_p.mark_biter_pending()
		if not dialog.accepted.is_connected(_on_post7_accepted):
			dialog.accepted.connect(_on_post7_accepted)
			dialog.refused.connect(_on_post7_refused)
		return
	if dialog:
		var has_gold: bool = hotbar != null and hotbar.count_of("gold") >= 3
		var has_chicken: bool = hotbar != null and hotbar.count_of("chicken") >= 1
		dialog.show_biter_offer(has_gold, has_chicken)
		var biter: Node3D = world.get_biter()
		if biter:
			biter.mark_biter_pending()
		if not dialog.accepted.is_connected(_on_biter_accepted):
			dialog.accepted.connect(_on_biter_accepted)
			dialog.refused.connect(_on_biter_refused)


func _on_biter_accepted() -> void:
	print("[BITER] accepted, gold=", hotbar.count_of("gold") if hotbar else -1, " chicken=", hotbar.count_of("chicken") if hotbar else -1)
	var biter: Node3D = world.get_biter()
	print("[BITER] biter node=", biter)
	if not biter:
		return
	if not hotbar:
		return
	if hotbar.count_of("gold") < 3 or hotbar.count_of("chicken") < 1:
		print("[BITER] not enough resources, still activating for test")
	else:
		hotbar.remove_many("gold", 3)
		hotbar.remove_many("chicken", 1)
	biter.enter_biter_mode()


func _on_biter_refused() -> void:
	var biter: Node3D = world.get_biter()
	if biter:
		biter.refuse_biter()


func _on_trader_reached() -> void:
	if dialog:
		var has_dirt: bool = hotbar != null and hotbar.count_of("dirt") >= 3
		var has_arrows: bool = hotbar != null and hotbar.count_of("arrow") >= 2
		dialog.show_trade("Лук", "3 земли + 2 стрелы", has_dirt and has_arrows)


func _on_trade_accepted() -> void:
	if hotbar and hotbar.remove_many("dirt", 3) and hotbar.remove_many("arrow", 2):
		hotbar.add_item("bow", 1)
		player._on_slot_changed(hotbar.selected)
	var trader: Node3D = world.get_trader()
	if trader:
		trader.die_like_zombie()


func _on_trade_refused() -> void:
	var trader: Node3D = world.get_trader()
	if trader:
		trader.die_like_zombie()


func _on_pig_reached() -> void:
	if not dialog:
		return
	if _post7_active:
		var has_gold: bool = hotbar != null and hotbar.count_of("gold") >= 5
		dialog.show_post7_offer(has_gold, true)
		if not dialog.accepted.is_connected(_on_post7_accepted):
			dialog.accepted.connect(_on_post7_accepted)
			dialog.refused.connect(_on_post7_refused)
		return
	var has_enough: bool = hotbar != null and hotbar.count_of("chicken") >= 5
	dialog.show_offer(has_enough)


func _on_post7_accepted() -> void:
	if not hotbar or hotbar.count_of("gold") < 5:
		return
	hotbar.remove_many("gold", 5)
	if _post7_is_hero:
		var pig: Node3D = world.get_pig()
		if pig:
			pig.enter_hero_mode()
	else:
		var biter: Node3D = world.get_biter()
		if biter:
			biter.enter_biter_mode()
	_post7_active = false


func _on_post7_refused() -> void:
	if _post7_is_hero:
		var pig: Node3D = world.get_pig()
		if pig:
			pig.die_like_zombie()
	else:
		var biter: Node3D = world.get_biter()
		if biter:
			biter.refuse_biter()
	_post7_active = false


func _on_pig_accepted() -> void:
	if hotbar and hotbar.remove_many("chicken", 5):
		var pig: Node3D = world.get_pig()
		if pig:
			pig.enter_hero_mode()


func _on_pig_refused() -> void:
	var pig: Node3D = world.get_pig()
	if pig:
		pig.die_like_zombie()


func _on_fell_off_map() -> void:
	if hunger:
		hunger.kill_all()


func _on_gold_picked() -> void:
	if hotbar:
		hotbar.add_item("gold", 1)
		player._on_slot_changed(hotbar.selected)


func _on_arrow_picked() -> void:
	if hotbar:
		hotbar.add_item("arrow", 1)
		player._on_slot_changed(hotbar.selected)


func _on_dirt_picked() -> void:
	if hotbar:
		hotbar.add_item("dirt", 1)
		player._on_slot_changed(hotbar.selected)


func _on_night_started() -> void:
	var pig: Node3D = world.get_pig()
	if pig:
		pig.set_night(true)
	var biter: Node3D = world.get_biter()
	if biter:
		biter.set_night(true)


func _on_day_started(day_number: int) -> void:
	world.spawn_chicken()
	if day_number == 5:
		world.spawn_biter()
	if day_number > 7:
		_post7_active = true
		_post7_is_hero = randf() < 0.5
		if _post7_is_hero:
			world.spawn_pig()
		else:
			world.spawn_biter()
	if day_number == 1:
		world.spawn_pig()
	if day_number == 3:
		world.spawn_trader()
	var pig: Node3D = world.get_pig()
	if pig:
		pig.set_night(false)
	var biter: Node3D = world.get_biter()
	if biter:
		biter.set_night(false)


func _on_chicken_picked() -> void:
	if hotbar:
		hotbar.add_item("chicken", 1)
		player._on_slot_changed(hotbar.selected)


func _on_died() -> void:
	await get_tree().create_timer(5.0).timeout
	get_tree().change_scene_to_file(MENU)
