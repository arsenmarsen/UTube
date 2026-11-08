extends Node3D
## Курица на земле: смотрит на игрока, качается, подбирается.

signal picked_up

@export var item_id := "chicken"

@export var item_id := "chicken"

var _base_y := 0.0
var _phase := 0.0
var _taken := false

@onready var sprite: Sprite3D = $Sprite
@onready var area: Area3D = $Area


func _ready() -> void:
	_base_y = position.y
	_phase = randf() * TAU
	area.body_entered.connect(_on_body_entered)


func _process(delta: float) -> void:
	_phase += delta * 3.0
	position.y = _base_y + sin(_phase) * 0.08
	if is_instance_valid(get_tree().current_scene):
		var p := get_tree().get_first_node_in_group("player")
		if p:
			var look: Vector3 = p.global_position
			look.y = sprite.global_position.y
			if look.distance_squared_to(sprite.global_position) > 0.001:
				sprite.look_at(look, Vector3.UP)


func _on_body_entered(body: Node) -> void:
	if _taken:
		return
	if not body.is_in_group("player"):
		return
	_taken = true
	picked_up.emit()
	queue_free()
