extends Node3D
## Рука: взмах, курица/земля в руке, анимация еды.

const REST_POS := Vector3(0.62, -0.52, -0.7)
const REST_ROT := Vector3(-0.45, -0.30, 0.20)
const SWING_POS := Vector3(0.55, -0.72, -0.85)
const SWING_ROT := Vector3(-1.30, -0.30, 0.20)
const EAT_POS := Vector3(0.15, -0.25, -0.5)
const EAT_ROT := Vector3(-1.1, -0.15, 0.15)

var _tween: Tween
var _eating := false
var _eat_phase := 0.0
var _chicken: Sprite3D
var _dirt: Node3D
var _dirt_body: Node3D
var _arrow: Sprite3D
var _bow: Node3D
var _bob: Node3D


func _ready() -> void:
	position = REST_POS
	rotation = REST_ROT
	_bob = get_node_or_null("Bob")
	if not _bob:
		_bob = self
	_build_chicken()
	_build_dirt()
	_build_arrow()
	_build_bow()


func _build_chicken() -> void:
	_chicken = Sprite3D.new()
	_chicken.texture = load("res://Assets/CHIENCOOK.png")
	_chicken.pixel_size = 0.0035
	_chicken.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_chicken.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_chicken.position = Vector3(0.12, 0.45, 0.0)
	_chicken.rotation_degrees = Vector3(0, 0, -15)
	_chicken.hide()
	_bob.add_child(_chicken)


func _build_dirt() -> void:
	_dirt = Node3D.new()
	_dirt.position = Vector3(0.1, 0.42, 0.05)
	_dirt.hide()
	_bob.add_child(_dirt)
	_dirt_body = Node3D.new()
	_dirt.add_child(_dirt_body)
	var s := 0.22
	var quads := [
		{"xform": Transform3D(Basis.IDENTITY, Vector3(0, 0, s / 2.0)), "tex": "res://Assets/grass_side.png"},
		{"xform": Transform3D(Basis(Vector3.UP, PI), Vector3(0, 0, -s / 2.0)), "tex": "res://Assets/grass_side.png"},
		{"xform": Transform3D(Basis(Vector3.UP, PI / 2.0), Vector3(s / 2.0, 0, 0)), "tex": "res://Assets/grass_side.png"},
		{"xform": Transform3D(Basis(Vector3.UP, -PI / 2.0), Vector3(-s / 2.0, 0, 0)), "tex": "res://Assets/grass_side.png"},
		{"xform": Transform3D(Basis(Vector3.RIGHT, -PI / 2.0), Vector3(0, s / 2.0, 0)), "tex": "res://Assets/grasup.png"},
		{"xform": Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, -s / 2.0, 0)), "tex": "res://Assets/grass_bottom.png"},
	]
	for q in quads:
		var mi := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = Vector2(s, s)
		mi.mesh = quad
		mi.transform = q["xform"]
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = load(q["tex"])
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mat
		_dirt_body.add_child(mi)


func _build_arrow() -> void:
	_arrow = Sprite3D.new()
	_arrow.texture = load("res://Assets/arrow.png")
	_arrow.pixel_size = 0.004
	_arrow.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_arrow.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_arrow.position = Vector3(0.12, 0.45, 0.0)
	_arrow.rotation_degrees = Vector3(0, 0, -30)
	_arrow.hide()
	_bob.add_child(_arrow)


func _build_bow() -> void:
	_bow = Node3D.new()
	_bow.position = Vector3(0.12, 0.42, 0.05)
	_bow.rotation_degrees = Vector3(0, 0, -20)
	_bow.hide()
	_bob.add_child(_bow)
	var tex: Texture2D = load("res://Assets/Bow.png")
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var seg_box := BoxMesh.new()
	seg_box.size = Vector3(0.03, 0.09, 0.03)
	var segments := [
		Vector3(0, 0.22, -0.015),
		Vector3(0, 0.12, -0.06),
		Vector3(0, 0, -0.08),
		Vector3(0, -0.12, -0.06),
		Vector3(0, -0.22, -0.015),
	]
	var rots := [0.4, 0.15, 0.0, -0.15, -0.4]
	for i in segments.size():
		var seg := MeshInstance3D.new()
		seg.mesh = seg_box
		seg.material_override = mat
		seg.position = segments[i]
		seg.rotation.z = rots[i]
		_bow.add_child(seg)
	var string_box := BoxMesh.new()
	string_box.size = Vector3(0.005, 0.44, 0.005)
	var string_mesh := MeshInstance3D.new()
	string_mesh.mesh = string_box
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.95, 0.92, 0.8, 1)
	smat.cull_mode = BaseMaterial3D.CULL_DISABLED
	string_mesh.material_override = smat
	string_mesh.position = Vector3(0, 0, 0.02)
	_bow.add_child(string_mesh)


func show_bow() -> void:
	_chicken.hide()
	_dirt.hide()
	_arrow.hide()
	_bow.show()


func show_arrow() -> void:
	_chicken.hide()
	_dirt.hide()
	_bow.hide()
	_arrow.show()


func show_chicken() -> void:
	_dirt.hide()
	_arrow.hide()
	_bow.hide()
	_chicken.show()


func show_dirt() -> void:
	_chicken.hide()
	_arrow.hide()
	_bow.hide()
	_dirt.show()


func hide_chicken() -> void:
	_chicken.hide()


func hide_dirt() -> void:
	_dirt.hide()


func hide_all() -> void:
	_chicken.hide()
	_dirt.hide()
	_arrow.hide()
	_bow.hide()


func swing() -> void:
	if _eating:
		return
	if _tween and _tween.is_running():
		_tween.kill()
	position = REST_POS
	rotation = REST_ROT
	_tween = create_tween().set_parallel(false)
	_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.tween_property(self, "position", SWING_POS, 0.10)
	_tween.parallel().tween_property(self, "rotation", SWING_ROT, 0.10)
	_tween.chain().set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, "position", REST_POS, 0.20)
	_tween.parallel().tween_property(self, "rotation", REST_ROT, 0.20)


func start_eating() -> void:
	if _eating:
		return
	_eating = true
	_eat_phase = 0.0
	if _tween and _tween.is_running():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_tween.tween_property(self, "position", EAT_POS, 0.25)
	_tween.tween_property(self, "rotation", EAT_ROT, 0.25)


func stop_eating() -> void:
	if not _eating:
		return
	_eating = false
	if _tween and _tween.is_running():
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.set_ease(Tween.EASE_IN_OUT).set_trans(Tween.TRANS_SINE)
	_tween.tween_property(self, "position", REST_POS, 0.2)
	_tween.tween_property(self, "rotation", REST_ROT, 0.2)


func is_eating() -> bool:
	return _eating


func _process(delta: float) -> void:
	if not _eating:
		return
	_eat_phase += delta * 35.0
	_chicken.position.x = 0.12 + sin(_eat_phase) * 0.015
	_chicken.rotation_degrees.z = -15 + sin(_eat_phase * 0.5) * 8
