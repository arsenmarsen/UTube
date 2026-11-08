class_name LevelButton
extends Button
## Квадратная кнопка уровня: скруглённая, реагирует на наведение и нажатие.

const SIZE := 128.0
const RADIUS := 22
const FONT_SIZE := 42

const IDLE := Color("2a3140")
const HOVER := Color("3b4559")
const PRESSED := Color("1e232c")
const TEXT := Color("e6edf7")

var level: int = 1:
	set(value):
		level = value
		text = str(value)


func _ready() -> void:
	custom_minimum_size = Vector2(SIZE, SIZE)
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_font_size_override("font_size", FONT_SIZE)
	add_theme_color_override("font_color", TEXT)
	add_theme_color_override("font_hover_color", TEXT)
	add_theme_color_override("font_pressed_color", TEXT)
	add_theme_stylebox_override("normal", _style(IDLE))
	add_theme_stylebox_override("hover", _style(HOVER))
	add_theme_stylebox_override("pressed", _style(PRESSED))


func _style(color: Color) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(RADIUS)
	return box
