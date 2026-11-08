extends Control
## Хотбар: 9 слотов, предметы, счётчики, выбор колесом и цифрами.

signal selection_changed(index: int)

const SLOT_COUNT := 9
const SLOT_SIZE := 48
const TEX_CHICKEN := preload("res://Assets/CHIENCOOK.png")
const TEX_CHICKEN_RAW := preload("res://Assets/CHICKENNOCOOC.png")
const TEX_DIRT := preload("res://Assets/grass_side.png")
const TEX_ARROW := preload("res://Assets/arrow.png")
const TEX_BOW := preload("res://Assets/Bow.png")
const TEX_GOLD := preload("res://Assets/GOLD.png")
const TEX_SWORD := preload("res://Assets/SWORD.png")

@onready var _slots: HBoxContainer = $Slots

var selected := 0
var items: Array = []
var _panels: Array = []
var _icons: Array = []
var _counts: Array = []
var _normal: StyleBoxFlat
var _sel_style: StyleBoxFlat


func _ready() -> void:
	add_to_group("inventory")
	_normal = StyleBoxFlat.new()
	_normal.bg_color = Color(0.10, 0.10, 0.10, 0.65)
	_normal.set_border_width_all(2)
	_normal.border_color = Color(0.30, 0.30, 0.30, 1.0)
	_sel_style = StyleBoxFlat.new()
	_sel_style.bg_color = Color(0.10, 0.10, 0.10, 0.85)
	_sel_style.set_border_width_all(3)
	_sel_style.border_color = Color(1.0, 1.0, 1.0, 1.0)
	for i in SLOT_COUNT:
		var panel := Panel.new()
		panel.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
		panel.mouse_filter = Control.MOUSE_FILTER_STOP
		panel.set_drag_forwarding(_get_slot_drag_data.bind(i, panel), Callable(), Callable())
		_slots.add_child(panel)
		var icon := TextureRect.new()
		icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		icon.offset_left = 6
		icon.offset_top = 6
		icon.offset_right = -6
		icon.offset_bottom = -6
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		panel.add_child(icon)
		var cnt := Label.new()
		cnt.anchor_left = 1.0
		cnt.anchor_top = 1.0
		cnt.anchor_right = 1.0
		cnt.anchor_bottom = 1.0
		cnt.offset_left = -22
		cnt.offset_top = -22
		cnt.offset_right = -3
		cnt.offset_bottom = -2
		cnt.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		cnt.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		cnt.add_theme_font_size_override("font_size", 16)
		cnt.add_theme_color_override("font_color", Color.WHITE)
		cnt.add_theme_color_override("font_outline_color", Color.BLACK)
		cnt.add_theme_constant_override("outline_size", 4)
		cnt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		panel.add_child(cnt)
		_panels.append(panel)
		_icons.append(icon)
		_counts.append(cnt)
		items.append({"id": "", "count": 0})
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var n: int = event.keycode - KEY_1
		if n >= 0 and n < SLOT_COUNT:
			select(n)
	elif event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			select((selected + 1) % SLOT_COUNT)
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP:
			select((selected - 1 + SLOT_COUNT) % SLOT_COUNT)


func select(index: int) -> void:
	if index == selected:
		return
	selected = index
	_refresh()
	selection_changed.emit(index)


func selected_id() -> String:
	return items[selected].id


func selected_count() -> int:
	return items[selected].count


func add_item(id: String, amount: int) -> bool:
	for i in SLOT_COUNT:
		if items[i].id == id:
			items[i].count += amount
			_update(i)
			return true
	for i in SLOT_COUNT:
		if items[i].id == "":
			items[i] = {"id": id, "count": amount}
			_update(i)
			return true
	return false


func count_of(id: String) -> int:
	var total := 0
	for i in SLOT_COUNT:
		if items[i].id == id:
			total += items[i].count
	return total


func remove_many(id: String, amount: int) -> bool:
	var need := amount
	for i in SLOT_COUNT:
		if items[i].id == id:
			var take: int = min(items[i].count, need)
			items[i].count -= take
			need -= take
			if items[i].count == 0:
				items[i] = {"id": "", "count": 0}
			_update(i)
			if need <= 0:
				return true
	return need <= 0


func remove_one(index: int) -> void:
	if items[index].count <= 0:
		return
	items[index].count -= 1
	if items[index].count == 0:
		items[index] = {"id": "", "count": 0}
	_update(index)


func _get_slot_drag_data(at_position: Vector2, i: int, panel: Panel) -> Variant:
	var it: Dictionary = items[i]
	if it.id == "" or it.count <= 0:
		return null
	var preview := TextureRect.new()
	preview.texture = _icons[i].texture
	preview.custom_minimum_size = Vector2(SLOT_SIZE, SLOT_SIZE)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	preview.modulate = Color(1, 1, 1, 0.8)
	panel.set_drag_preview(preview)
	return {"id": it.id, "count": it.count}


func _update(i: int) -> void:
	var it: Dictionary = items[i]
	match it.id:
		"chicken": _icons[i].texture = TEX_CHICKEN
		"chicken_raw": _icons[i].texture = TEX_CHICKEN_RAW
		"dirt": _icons[i].texture = TEX_DIRT
		"arrow": _icons[i].texture = TEX_ARROW
		"bow": _icons[i].texture = TEX_BOW
		"gold": _icons[i].texture = TEX_GOLD
		"sword": _icons[i].texture = TEX_SWORD
		_: _icons[i].texture = null
	_counts[i].text = str(it.count) if it.count > 0 else ""


func _refresh() -> void:
	for i in SLOT_COUNT:
		_panels[i].add_theme_stylebox_override("panel", _sel_style if i == selected else _normal)
