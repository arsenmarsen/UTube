@tool
extends Node


func generate() -> void:
	_face().save_png("res://Assets/pig_face.png")
	_tex(8, 8, 201).save_png("res://Assets/pig_head_side.png")
	_tex(8, 8, 202).save_png("res://Assets/pig_head_top.png")
	_tex(10, 16, 203).save_png("res://Assets/pig_body_side.png")
	_tex(10, 8, 204).save_png("res://Assets/pig_body_top.png")
	_tex(4, 6, 205).save_png("res://Assets/pig_leg.png")
	_snout().save_png("res://Assets/pig_snout.png")
	print("[gen_pig] done")


func _c(rng: RandomNumberGenerator) -> Color:
	var r := rng.randf()
	if r < 0.15:
		return Color(0.95, 0.72, 0.72)
	elif r < 0.45:
		return Color(0.90, 0.65, 0.65)
	elif r < 0.75:
		return Color(0.82, 0.56, 0.56)
	else:
		return Color(0.72, 0.48, 0.48)


func _tex(w: int, h: int, seed_val: int) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	for x in w:
		for y in h:
			img.set_pixel(x, y, _c(rng))
	return img


func _face() -> Image:
	var img := _tex(8, 8, 200)
	var black := Color(0.05, 0.05, 0.05)
	var white := Color(0.98, 0.98, 0.98)
	# глаза 2x2: белый + чёрный (слева/справа)
	for y in [1, 2]:
		img.set_pixel(1, y, white)
		img.set_pixel(2, y, black)
		img.set_pixel(5, y, black)
		img.set_pixel(6, y, white)
	return img


func _snout() -> Image:
	var img := Image.create(4, 3, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.95, 0.72, 0.72))
	img.set_pixel(0, 1, Color(0.55, 0.30, 0.30))
	img.set_pixel(3, 1, Color(0.55, 0.30, 0.30))
	return img
