extends StaticBody3D

signal open_requested(furnace)

@export var fuel_needed := false  # для теста топливо не нужно

var input_id: String = ""
var output_id: String = ""
var progress: float = 0.0
var cooking: bool = false

const RECIPE := {"chicken_raw": "chicken"}
const COOK_TIME := 3.0


func _ready() -> void:
	add_to_group("furnace")


func request_open() -> void:
	open_requested.emit(self)


func put_input(id: String) -> bool:
	if id == "" or not RECIPE.has(id):
		return false
	input_id = id
	progress = 0.0
	cooking = true
	return true


func take_output() -> String:
	var o := output_id
	output_id = ""
	return o


func _process(delta: float) -> void:
	if not cooking:
		return
	progress += delta / COOK_TIME
	if progress >= 1.0:
		output_id = RECIPE.get(input_id, "")
		input_id = ""
		progress = 0.0
		cooking = false
