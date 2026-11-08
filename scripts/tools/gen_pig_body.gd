@tool
extends Node


func generate() -> void:
	var src: Image = load("res://Assets/pigup.png").get_image()
	if src.is_compressed():
		src.decompress()
	_sample(src, 10, 16, 12).save_png("res://Assets/pig_body_side2.png")
	_sample(src, 10, 16, 12).save_png("res://Assets/pig_body_top2.png")
	_sample(src, 4, 6, 11).save_png("res://Assets/pig_leg2.png")
	print("[gen_pig_body] done")


func _sample(src: Image, w: int, h: int, seed_val: int) -> Image:
	var dst := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var sw := src.get_width()
	var sh := src.get_height()
	for x in w:
		for y in h:
			var sx := rng.randi_range(0, sw - 1)
			var sy := rng.randi_range(0, sh - 1)
			dst.set_pixel(x, y, src.get_pixel(sx, sy))
	return dst
