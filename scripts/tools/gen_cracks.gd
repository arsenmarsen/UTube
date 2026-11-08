@tool
extends Node

const SIZE := 16


func generate() -> void:
	for s in 4:
		_crack(s).save_png("res://Assets/crack_%d.png" % s)
	print("[gen_cracks] done")


func _crack(stage: int) -> Image:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var cx := SIZE / 2.0
	var cy := SIZE / 2.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 300 + stage
	var branch_count := 4 + stage * 2
	var reach := 2.0 + stage * 2.5
	for b in branch_count:
		var ang := rng.randf() * TAU
		var step := 0.8
		var radius := 0.0
		while radius < reach:
			var x := int(round(cx + cos(ang) * radius))
			var y := int(round(cy + sin(ang) * radius))
			if x >= 0 and x < SIZE and y >= 0 and y < SIZE:
				var a := clampf(0.9 - radius / reach * 0.4, 0.3, 1.0)
				img.set_pixel(x, y, Color(0, 0, 0, a))
				if stage > 0 and x + 1 < SIZE:
					img.set_pixel(x + 1, y, Color(0, 0, 0, a * 0.6))
			radius += step
			ang += rng.randf_range(-0.12, 0.12)
	return img
