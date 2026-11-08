extends CanvasLayer

signal closed

var _furnace: FurnaceBlock = null

@onready var slot_input: TextureRect = $Panel/SlotInput
@onready var slot_fuel: TextureRect = $Panel/SlotFuel
@onready var slot_output: TextureRect = $Panel/SlotOutput
@onready var bar: ProgressBar = $Panel/Progress
@onready var close_btn: Button = $Panel/CloseBtn
@onready var hint: Label = $Panel/Hint

const TEX := {
	"chicken": preload("res://Assets/CHIENCOOK.png"),
	"chicken_raw": preload("res://Assets/CHICKENNOCOOC.png"),
}


func _ready() -> void:
	add_to_group("furnace_ui")
	hide()
	close_btn.pressed.connect(_close)


func open(furnace: FurnaceBlock) -> void:
	_furnace = furnace
	add_to_group("modal_dialog")
	show()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	_refresh()


func _close() -> void:
	hide()
	remove_from_group("modal_dialog")
	_furnace = null
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	closed.emit()


func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		_close()


func try_put_input(id: String) -> bool:
	if not _furnace:
		return false
	return _furnace.put_input(id)


func try_take_output() -> String:
	if not _furnace:
		return ""
	return _furnace.take_output()


func _process(_delta: float) -> void:
	if visible:
		_refresh()


func _refresh() -> void:
	if not _furnace:
		slot_input.texture = null
		slot_output.texture = null
		bar.value = 0
		return
	slot_input.texture = TEX.get(_furnace.input_id, null)
	slot_output.texture = TEX.get(_furnace.output_id, null)
	bar.value = _furnace.progress * 100.0
	hint.text = "ЛКМ по слоту ввода: положить сырую курицу. ЛКМ по выходу: забрать."


func _on_slot_input_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var inv := get_tree().get_first_node_in_group("inventory")
		if inv and _furnace and _furnace.input_id == "":
			if inv.count_of("chicken_raw") > 0:
				if try_put_input("chicken_raw"):
					inv.remove_many("chicken_raw", 1)


func _on_slot_output_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var out := try_take_output()
		if out != "":
			var inv := get_tree().get_first_node_in_group("inventory")
			if inv:
				inv.add_item(out, 1)
