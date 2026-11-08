extends CanvasLayer

signal closed

var _furnace: Node = null

var input_icon: TextureRect
var output_icon: TextureRect
var bar: ProgressBar
var close_btn: Button

const TEX := {
	"chicken": preload("res://Assets/CHIENCOOK.png"),
	"chicken_raw": preload("res://Assets/CHICKENNOCOOC.png"),
}


func _ready() -> void:
	add_to_group("furnace_ui")
	input_icon = get_node_or_null("Panel/InputSlot/InputIcon")
	output_icon = get_node_or_null("Panel/OutputSlot/OutputIcon")
	bar = get_node_or_null("Panel/Progress")
	close_btn = get_node_or_null("Panel/CloseBtn")
	if close_btn:
		close_btn.pressed.connect(_close)
	var input_slot = get_node_or_null("Panel/InputSlot")
	if input_slot:
		input_slot.set_drag_forwarding(Callable(), _can_drop_input, _drop_input)
	hide()


func open(furnace: Node) -> void:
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
	if not input_icon or not output_icon or not bar:
		return
	if not _furnace:
		input_icon.texture = null
		output_icon.texture = null
		bar.value = 0
		return
	input_icon.texture = TEX.get(_furnace.input_id, null)
	output_icon.texture = TEX.get(_furnace.output_id, null)
	bar.value = _furnace.progress * 100.0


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


func _can_drop_input(at_position: Vector2, data: Variant) -> bool:
	if not _furnace:
		return false
	if typeof(data) != TYPE_DICTIONARY:
		return false
	if data.get("id", "") != "chicken_raw":
		return false
	return _furnace.input_id == ""


func _drop_input(at_position: Vector2, data: Variant) -> void:
	if not _furnace:
		return
	var inv := get_tree().get_first_node_in_group("inventory")
	if not inv:
		return
	if inv.count_of("chicken_raw") <= 0:
		return
	if _furnace.put_input("chicken_raw"):
		inv.remove_many("chicken_raw", 1)
