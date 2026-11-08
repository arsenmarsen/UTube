extends CanvasLayer

signal closed

var _furnace: Node = null

var input_icon: TextureRect
var output_icon: TextureRect
var input_count_label: Label
var output_count_label: Label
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
	input_count_label = _make_count_label(get_node_or_null("Panel/InputSlot"))
	output_count_label = _make_count_label(get_node_or_null("Panel/OutputSlot"))
	var input_slot = get_node_or_null("Panel/InputSlot")
	if input_slot:
		input_slot.set_drag_forwarding(Callable(), _can_drop_input, _drop_input)
	hide()


func _make_count_label(parent: Node) -> Label:
	if not parent:
		return null
	var lbl := Label.new()
	lbl.anchor_left = 1.0
	lbl.anchor_top = 1.0
	lbl.anchor_right = 1.0
	lbl.anchor_bottom = 1.0
	lbl.offset_left = -26.0
	lbl.offset_top = -22.0
	lbl.offset_right = -3.0
	lbl.offset_bottom = -2.0
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	lbl.add_theme_font_size_override("font_size", 16)
	lbl.add_theme_color_override("font_color", Color.WHITE)
	lbl.add_theme_color_override("font_outline_color", Color.BLACK)
	lbl.add_theme_constant_override("outline_size", 4)
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = ""
	parent.add_child(lbl)
	return lbl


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


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			_close()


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
		if input_count_label:
			input_count_label.text = ""
		if output_count_label:
			output_count_label.text = ""
		return
	input_icon.texture = TEX.get(_furnace.input_id, null) if _furnace.input_count > 0 else null
	output_icon.texture = TEX.get(_furnace.output_id, null) if _furnace.output_count > 0 else null
	bar.value = _furnace.progress * 100.0
	if input_count_label:
		input_count_label.text = str(_furnace.input_count) if _furnace.input_count > 1 else ""
	if output_count_label:
		output_count_label.text = str(_furnace.output_count) if _furnace.output_count > 1 else ""


func try_take_output() -> Dictionary:
	if not _furnace:
		return {}
	return _furnace.take_output()


func try_put_input(id: String, amount: int) -> int:
	if not _furnace:
		return 0
	return _furnace.put_input(id, amount)


func _on_slot_input_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var inv := get_tree().get_first_node_in_group("inventory")
		if inv and _furnace:
			var avail: int = inv.count_of("chicken_raw")
			if avail > 0:
				var put: int = _furnace.put_input("chicken_raw", avail)
				if put > 0:
					inv.remove_many("chicken_raw", put)


func _on_slot_output_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var out: Dictionary = try_take_output()
		if out and out.get("count", 0) > 0:
			var inv := get_tree().get_first_node_in_group("inventory")
			if inv:
				inv.add_item(out["id"], out["count"])


func _can_drop_input(at_position: Vector2, data: Variant) -> bool:
	if not _furnace:
		return false
	if typeof(data) != TYPE_DICTIONARY:
		return false
	if data.get("id", "") != "chicken_raw":
		return false
	if _furnace.input_id != "" and _furnace.input_id != "chicken_raw":
		return false
	return true


func _drop_input(at_position: Vector2, data: Variant) -> void:
	if not _furnace:
		return
	var inv := get_tree().get_first_node_in_group("inventory")
	if not inv:
		return
	var want: int = data.get("count", 1)
	var have: int = inv.count_of("chicken_raw")
	var amount: int = min(want, have)
	if amount <= 0:
		return
	var put: int = _furnace.put_input("chicken_raw", amount)
	if put > 0:
		inv.remove_many("chicken_raw", put)
