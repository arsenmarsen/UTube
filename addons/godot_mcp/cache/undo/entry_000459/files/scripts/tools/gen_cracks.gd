@tool
extends Node


func generate() -> void:
	for s in 4:
		_crack(s).save_png("res://Assets/crack_%d.png" % s)
	print("[gen_cracks] done")


func _crack(stage: int) -> Image:
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 200 + stage
	var branches := 3 + stage * 2
	for b in branches:
		var ang := rng.randf() * TAU
		var cx := 8.0
		var cy := 8.0
		var steps := 3 + stage * 2
		for s in steps:
			var x := int(cx)
			var y := int(cy)
			if x >= 0 and x < 16 and y >= 0 and y < 16:
				var a := 0.6 + 0.1 * stage
				img.set_pixel(x, y, Color(0, 0, 0, a))
				if s > 0 and (s % 2 == 0):
					if x + 1 < 16:
						img.set_pixel(x + 1, y, Color(0, 0, 0, a * 0.8))
			cx += cos(ang)
			cy += sin(ang)
			ang += rng.randf_range(-0.35, 0.35)
	return img
