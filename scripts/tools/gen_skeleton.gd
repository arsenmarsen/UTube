@tool
extends Node


func generate() -> void:
	var src: Image = load("res://Assets/shup.png").get_image()
	if src.is_compressed():
		src.decompress()
	_sample_pattern(src, 10).save_png("res://Assets/sk_body.png")
	_sample_pattern(src, 20).save_png("res://Assets/sk_arm.png")
	_sample_pattern(src, 30).save_png("res://Assets/sk_leg.png")
	print("[gen_skeleton] done")


func _sample_pattern(src: Image, seed_val: int) -> Image:
	var size := 16
	var dst := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_val
	var sw := src.get_width()
	var sh := src.get_height()
	for x in size:
		for y in size:
			var sx := rng.randi_range(0, sw - 1)
			var sy := rng.randi_range(0, sh - 1)
			dst.set_pixel(x, y, src.get_pixel(sx, sy))
	return dst
