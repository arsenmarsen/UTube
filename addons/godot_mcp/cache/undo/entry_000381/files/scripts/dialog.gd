extends CanvasLayer
## Диалоговое окно: показ реплики, кнопка закрыть.

signal closed

@onready var _label: Label = $Panel/Center/VBox/Message
@onready var _button: Button = $Panel/Center/VBox/CloseButton


func _ready() -> void:
	hide()
	_button.pressed.connect(_on_close)


func show_message(text: String) -> void:
	_label.text = text
	show()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func _on_close() -> void:
	hide()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	closed.emit()
