extends CanvasLayer
## Диалог: имя, картинка курицы, реплика, кнопки. Скрываем детей (CanvasLayer не CanvasItem).

signal accepted
signal refused

@onready var _dim: ColorRect = $Dim
@onready var _panel: Panel = $Panel
@onready var _name: Label = $Panel/Center/Name
@onready var _message: Label = $Panel/Center/Message
@onready var _btn_accept: Button = $Panel/Center/Buttons/Accept
@onready var _btn_refuse: Button = $Panel/Center/Buttons/Refuse
@onready var _btn_continue: Button = $Panel/Center/Continue

var _hero_accepted := false
var _type_tween: Tween

const CHARS_PER_SEC := 60.0


func _ready() -> void:
	_hide()
	_btn_accept.pressed.connect(_on_accept)
	_btn_refuse.pressed.connect(_on_refuse)
	_btn_continue.pressed.connect(_on_continue)


func _hide() -> void:
	_dim.hide()
	_panel.hide()
	remove_from_group("modal_dialog")


func _show() -> void:
	_dim.show()
	_panel.show()
	add_to_group("modal_dialog")
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)


func show_offer(has_enough: bool) -> void:
	_name.text = "Свинья-герой"
	_btn_accept.show()
	_btn_accept.text = "Согласен (5 кур)"
	_btn_accept.disabled = not has_enough
	_btn_refuse.show()
	_btn_continue.hide()
	_typewriter("Хрю! Здравствуй, путник. Я — свинья-герой. За 5 жареных кур я пойду с тобой и буду жечь врагов лазерами из глаз. Согласен?")
	_show()


func _typewriter(text: String) -> void:
	_message.text = text
	_message.visible_characters = 0
	if _type_tween and _type_tween.is_running():
		_type_tween.kill()
	_type_tween = create_tween()
	var total := text.length()
	var dur := total / CHARS_PER_SEC
	_type_tween.tween_method(_set_chars, 0, total, dur)
	_type_tween.tween_callback(func(): _message.visible_characters = -1)


func _set_chars(n: float) -> void:
	_message.visible_characters = int(n)


func _on_accept() -> void:
	_name.text = "Свинья-герой"
	_typewriter("Хрю-хрю! Отлично! Мы их всех победим и защитим твою кровать! Ура-а-а!")
	_btn_accept.hide()
	_btn_refuse.hide()
	_btn_continue.show()
	_hero_accepted = true


func _on_continue() -> void:
	_hide()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if _hero_accepted:
		accepted.emit()
	_hero_accepted = false


func _on_refuse() -> void:
	_hide()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	refused.emit()
