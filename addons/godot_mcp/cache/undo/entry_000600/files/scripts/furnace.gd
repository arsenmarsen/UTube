extends StaticBody3D

signal open_requested(furnace)

@export var fuel_needed := false  # для теста топливо не нужно

var input_id: String = ""
var input_count: int = 0
var output_id: String = ""
var output_count: int = 0
var progress: float = 0.0
var cooking: bool = false

const RECIPE := {"chicken_raw": "chicken"}
const COOK_TIME := 20.0


func _ready() -> void:
	add_to_group("furnace")


func request_open() -> void:
	open_requested.emit(self)


func put_input(id: String, amount: int = 1) -> int:
	if id == "" or not RECIPE.has(id) or amount <= 0:
		return 0
	if input_id != "" and input_id != id:
		return 0
	input_id = id
	input_count += amount
	if not cooking:
		cooking = true
	return amount


func take_output() -> Dictionary:
	if output_id == "" or output_count <= 0:
		return {}
	var r := {"id": output_id, "count": output_count}
	output_id = ""
	output_count = 0
	return r


func _process(delta: float) -> void:
	if input_count <= 0:
		if cooking:
			cooking = false
			progress = 0.0
		return
	if not cooking:
		return
	progress += delta / COOK_TIME
	if progress >= 1.0:
		progress = 0.0
		var cooked: String = RECIPE.get(input_id, "")
		input_count -= 1
		if cooked != "":
			if output_id == cooked:
				output_count += 1
			elif output_id == "":
				output_id = cooked
				output_count = 1
		if input_count <= 0:
			input_id = ""
			cooking = false
