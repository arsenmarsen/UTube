@tool
extends Node


func generate() -> void:
	_face().save_png("res://Assets/witch_face.png")
	_head_side().save_png("res://Assets/witch_head_side.png")
	_head_top().save_png("res://Assets/witch_head_top.png")
	_body_front().save_png("res://Assets/witch_body_front.png")
	_body_side().save_png("res://Assets/witch_body_side.png")
	_body_top().save_png("res://Assets/witch_body_top.png")
	_solid(4, 12, Color(0.22, 0.13, 0.36)).save_png("res://Assets/witch_arm.png")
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


func _pale_skin(img: Image, w: int, h: int, rng: RandomNumberGenerator) -> void:
	var base := Color(0.88, 0.80, 0.68)
	for x in w:
		for y in h:
			var d := rng.randf_range(-0.03, 0.03)
			img.set_pixel(x, y, Color(base.r + d, base.g + d, base.b + d, 1.0))


func _face() -> Image:
	var w := 8
	var h := 10
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 911
	_pale_skin(img, w, h, rng)
	var dark_brow := Color(0.22, 0.15, 0.10, 1.0)
	var pale_green := Color(0.72, 0.92, 0.62, 1.0)
	var salmon := Color(0.92, 0.62, 0.48, 1.0)
	var green_mouth := Color(0.35, 0.60, 0.20, 1.0)
	# Тёмная горизонтальная полоса на уровне глаз (2 строки)
	for x in w:
		img.set_pixel(x, 3, dark_brow)
		img.set_pixel(x, 4, dark_brow)
	# Глаза: бледно-зелёные, по 2 пикселя на каждый, внутри полосы
	for x in [1, 2, 5, 6]:
		img.set_pixel(x, 3, pale_green)
		img.set_pixel(x, 4, pale_green)
	# Нос: 2 пикселя шириной, 3-4 пикселя высотой, из-под полосы вниз
	for y in [5, 6, 7]:
		img.set_pixel(3, y, salmon)
		img.set_pixel(4, y, salmon)
	# Рот: маленькая зелёная точка под носом
	img.set_pixel(3, 8, green_mouth)
	img.set_pixel(4, 8, green_mouth)
	return img


func _head_side() -> Image:
	var w := 8
	var h := 10
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 912
	_pale_skin(img, w, h, rng)
	return img


func _head_top() -> Image:
	var w := 8
	var h := 8
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 913
	_pale_skin(img, w, h, rng)
	return img


func _body_front() -> Image:
	var w := 8
	var h := 12
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.20, 0.10, 0.38, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 914
	for x in w:
		for y in h:
			var d := rng.randf_range(-0.04, 0.04)
			img.set_pixel(x, y, Color(0.20 + d, 0.10 + d, 0.38 + d, 1.0))
	# зелёная полоса по центру (2 широких)
	for y in h:
		img.set_pixel(3, y, Color(0.28, 0.55, 0.15, 1.0))
		img.set_pixel(4, y, Color(0.22, 0.45, 0.12, 1.0))
	return img


func _body_side() -> Image:
	var w := 6
	var h := 12
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.20, 0.10, 0.38, 1.0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 915
	for x in w:
		for y in h:
			var d := rng.randf_range(-0.04, 0.04)
			img.set_pixel(x, y, Color(0.20 + d, 0.10 + d, 0.38 + d, 1.0))
	return img


func _body_top() -> Image:
	var w := 8
	var h := 6
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.20, 0.10, 0.38, 1.0))
	return img


func _leg() -> Image:
	var w := 4
	var h := 12
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for x in w:
		for y in h:
			var c: Color
			if y >= 9:
				c = Color(0.20, 0.15, 0.22, 1.0)
			else:
				c = Color(0.32, 0.20, 0.15, 1.0)
			img.set_pixel(x, y, c)
	return img


func _hat_top() -> Image:
	var w := 8
	var h := 12
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.06, 0.06, 0.06, 1.0))
	# фиолетовая лента внизу тульи (3 строки)
	for x in w:
		img.set_pixel(x, h - 1, Color(0.28, 0.15, 0.55, 1.0))
		img.set_pixel(x, h - 2, Color(0.32, 0.18, 0.58, 1.0))
		img.set_pixel(x, h - 3, Color(0.28, 0.15, 0.55, 1.0))
	# зелёная пряжка в центре ленты
	for x in [3, 4]:
		for y in [h - 1, h - 2, h - 3]:
			img.set_pixel(x, y, Color(0.35, 0.75, 0.25, 1.0))
	return img


func _buckle() -> Image:
	var img := Image.create(2, 2, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.35, 0.75, 0.25, 1.0))
	return img
