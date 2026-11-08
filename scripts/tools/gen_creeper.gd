@tool
extends Node


func generate() -> void:
	_gen_face().save_png("res://Assets/creeper_face.png")
	_tex(8, 8, 102).save_png("res://Assets/creeper_head_side.png")
	_tex(8, 8, 103).save_png("res://Assets/creeper_head_top.png")
	_tex(8, 12, 104).save_png("res://Assets/creeper_body_front.png")
	_tex(4, 12, 105).save_png("res://Assets/creeper_body_side.png")
	_tex(8, 4, 106).save_png("res://Assets/creeper_body_top.png")
	_tex(4, 6, 107).save_png("res://Assets/creeper_leg.png")
	print("[gen_creeper] done")


func _base_color(rng: RandomNumberGenerator) -> Color:
	var r := rng.randf()
	if r < 0.10:
		return Color(0.55, 0.82, 0.50)
	elif r < 0.30:
		return Color(0.42, 0.72, 0.38)
	elif r < 0.55:
		return Color(0.28, 0.52, 0.24)
	elif r < 0.75:
		return Color(0.20, 0.38, 0.18)
	else:
		return Color(0.32, 0.60, 0.28)


func _tex(w: int, h: int, seed_val: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for x in w:
		for y in h:
			img.set_pixel(x, y, _base_color(rng))
	return img


func _gen_face() -> Image:
	var img := _tex(8, 8, 100)
	var black := Color(0.02, 0.02, 0.02)
	# глаза: 2x2 на y=2-3, x=1-2 и x=5-6
	for y in [2, 3]:
		img.set_pixel(1, y, black)
		img.set_pixel(2, y, black)
		img.set_pixel(5, y, black)
		img.set_pixel(6, y, black)
	# рот верхняя часть: 4 пикселя на y=4-5 (x=2..5)
	for y in [4, 5]:
		for x in [2, 3, 4, 5]:
			img.set_pixel(x, y, black)
	# рот нижние «клыки»: y=6-7 по краям (x=2 и x=5)
	for y in [6, 7]:
		img.set_pixel(2, y, black)
		img.set_pixel(5, y, black)
	return img
