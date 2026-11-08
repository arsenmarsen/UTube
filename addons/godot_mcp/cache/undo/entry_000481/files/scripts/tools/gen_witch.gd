@tool
extends Node


func generate() -> void:
	_face().save_png("res://Assets/witch_face.png")
	_head_side().save_png("res://Assets/witch_head_side.png")
	_head_top().save_png("res://Assets/witch_head_top.png")
	_body_front().save_png("res://Assets/witch_body_front.png")
	_body_side().save_png("res://Assets/witch_body_side.png")
	_body_top().save_png("res://Assets/witch_body_top.png")
	_solid(4, 12, Color(0.18, 0.10, 0.28)).save_png("res://Assets/witch_arm.png")
	_leg().save_png("res://Assets/witch_leg.png")
	_hat_top().save_png("res://Assets/witch_hat_top.png")
	_solid(10, 10, Color(0.05, 0.05, 0.05)).save_png("res://Assets/witch_hat_rim_top.png")
	_solid(10, 2, Color(0.05, 0.05, 0.05)).save_png("res://Assets/witch_hat_rim_side.png")
	_buckle().save_png("res://Assets/witch_buckle.png")
	print("[gen_witch] done")


func _solid(w: int, h: int, col: Color) -> Image:
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(col)
	return img


func _skin_var(img: Image, w: int, h: int, rng: RandomNumberGenerator) -> void:
	var base := Color(0.62, 0.50, 0.45)
	for x in w:
		for y in h:
			var d := rng.randf_range(-0.05, 0.05)
			img.set_pixel(x, y, Color(base.r + d, base.g + d, base.b + d, 1.0))


func _face() -> Image:
	var w := 8
	var h := 10
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 901
	_skin_var(img, w, h, rng)
	# бровь (тёмная)
	for x in w:
		img.set_pixel(x, 3, Color(0.15, 0.10, 0.10, 1.0))
	# глаза 2x1 зелёные
	for x in [1, 2, 5, 6]:
		img.set_pixel(x, 4, Color(0.20, 0.90, 0.30, 1.0))
	# зрачок (тёмный) в каждом глазу
	img.set_pixel(1, 4, Color(0.10, 0.55, 0.15, 1.0))
	img.set_pixel(6, 4, Color(0.10, 0.55, 0.15, 1.0))
	# нос (коричневый, 2x3 по центру)
	for x in [3, 4]:
		for y in [5, 6, 7]:
			img.set_pixel(x, y, Color(0.45, 0.28, 0.20, 1.0))
	# рот (тёмный)
	img.set_pixel(3, 8, Color(0.20, 0.10, 0.10, 1.0))
	img.set_pixel(4, 8, Color(0.20, 0.10, 0.10, 1.0))
	return img


func _head_side() -> Image:
	var w := 8
	var h := 10
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 902
	_skin_var(img, w, h, rng)
	return img


func _head_top() -> Image:
	var w := 8
	var h := 8
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 903
	_skin_var(img, w, h, rng)
	return img


func _body_front() -> Image:
	var w := 8
	var h := 12
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.20, 0.12, 0.32, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 904
	for x in w:
		for y in h:
			var d := rng.randf_range(-0.03, 0.03)
			img.set_pixel(x, y, Color(0.20 + d, 0.12 + d, 0.32 + d, 1.0))
	# зелёная полоса по центру
	for y in h:
		img.set_pixel(3, y, Color(0.30, 0.55, 0.15, 1.0))
		img.set_pixel(4, y, Color(0.22, 0.42, 0.12, 1.0))
	return img


func _body_side() -> Image:
	var w := 6
	var h := 12
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.20, 0.12, 0.32, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 905
	for x in w:
		for y in h:
			var d := rng.randf_range(-0.03, 0.03)
			img.set_pixel(x, y, Color(0.20 + d, 0.12 + d, 0.32 + d, 1.0))
	return img


func _body_top() -> Image:
	var w := 8
	var h := 6
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.20, 0.12, 0.32, 1.0))
	return img


func _leg() -> Image:
	var w := 4
	var h := 12
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for x in w:
		for y in h:
			var c: Color
			if y >= 10:
				c = Color(0.20, 0.20, 0.20, 1.0)
			else:
				c = Color(0.35, 0.22, 0.15, 1.0)
			img.set_pixel(x, y, c)
	return img


func _hat_top() -> Image:
	var w := 6
	var h := 8
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.05, 0.05, 0.05, 1.0))
	# фиолетовая лента (2 верхних пикселя)
	for x in w:
		img.set_pixel(x, 0, Color(0.35, 0.20, 0.55, 1.0))
		img.set_pixel(x, 1, Color(0.30, 0.15, 0.50, 1.0))
	# зелёная пряжка в центре ленты
	img.set_pixel(2, 0, Color(0.30, 0.65, 0.20, 1.0))
	img.set_pixel(3, 0, Color(0.30, 0.65, 0.20, 1.0))
	return img


func _buckle() -> Image:
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.30, 0.65, 0.20, 1.0))
	return img
