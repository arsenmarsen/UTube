extends CanvasLayer
## Диалог: имя, картинка курицы, реплика, кнопки.

signal accepted
signal refused

@onready var _name: Label = $Panel/Center/Name
@onready var _portrait: TextureRect = $Panel/Center/Portrait
@onready var _message: Label = $Panel/Center/Message
@onready var _btn_accept: Button = $Panel/Center/Buttons/Accept
@onready var _btn_refuse: Button = $Panel/Center/Buttons/Refuse
@onready var _btn_continue: Button = $Panel/Center/Continue

var _hero_accepted := false


func _ready() -> void:
	hide()
	_btn_accept.pressed.connect(_on_accept)
	_btn_refuse.pressed.connect(_on_refuse)
	_btn_continue.pressed.connect(_on_continue)


func show_offer() -> void:
	_name.text = "Свинья-герой"
	_message.text = "Хрю! Здравствуй, путник. Я — свинья-герой. За 5 жареных кур я пойду с тобой и буду жечь врагов лазерами из глаз. Согласен?"
	_btn_accept.show()
	_btn_accept.text = "Согласен (5 кур)"
	_btn_refuse.show()
	_btn_continue.hide()
	_show()


func _on_accept() -> void:
	_name.text = "Свинья-герой"
	_message.text = "Хрю-хрю! Отлично! Мы их всех победим и защитим твою кровать! Ура-а-а!"
	_btn_accept.hide()
	_btn_refuse.hide()
	_btn_continue.show()
	_hero_accepted = true


func _on_continue() -> void:
	hide()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if _hero_accepted:
		accepted.emit()
	_hero_accepted = false


func _on_refuse() -> void:
	hide()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	refused.emit()


func _show() -> void:
	show()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
