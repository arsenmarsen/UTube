extends Node3D
## Золотой слиток: качается, смотрит на игрока, подбирается.

signal picked_up

var _base_y := 0.0
var _phase := 0.0
var _taken := false

@onready var _area: Area3D = $Area
@onready var _sprite: Sprite3D = $Sprite


func _ready() -> void:
	_base_y = position.y
	_phase = randf() * TAU
	_area.body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_phase += delta * 3.0
	position.y = _base_y + sin(_phase) * 0.08
	var p := get_tree().get_first_node_in_group("player") as Node3D
	if p:
		var look := p.global_position
		look.y = _sprite.global_position.y
		if look.distance_squared_to(_sprite.global_position) > 0.001:
			_sprite.look_at(look, Vector3.UP)


func _on_body_entered(body: Node) -> void:
	if _taken:
		return
	if not body.is_in_group("player"):
		return
	_taken = true
	picked_up.emit()
	queue_free()
