extends Node3D
## Кубик земли: качается, подбирается игроком.

signal picked_up

var _base_y := 0.0
var _phase := 0.0
var _taken := false

@onready var _area: Area3D = $Area
@onready var _body: Node3D = $Body


func _ready() -> void:
	_base_y = position.y
	_phase = randf() * TAU
	_area.body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_phase += delta * 3.0
	position.y = _base_y + sin(_phase) * 0.08
	_body.rotation.y += delta * 1.5


func _on_body_entered(body: Node) -> void:
	if _taken:
		return
	if not body.is_in_group("player"):
		return
	_taken = true
	picked_up.emit()
	queue_free()
