extends CanvasLayer
## Диалог: два режима — найм героя и торговля.

signal accepted
signal refused
signal trade_accepted
signal trade_refused

@onready var _dim: ColorRect = $Dim
@onready var _panel: Panel = $Panel
@onready var _name: Label = $Panel/Center/Name
@onready var _portrait: TextureRect = $Panel/Center/Portrait
@onready var _message: Label = $Panel/Center/Message
@onready var _btn_accept: Button = $Panel/Center/Buttons/Accept
@onready var _btn_refuse: Button = $Panel/Center/Buttons/Refuse
@onready var _btn_continue: Button = $Panel/Center/Continue

var _hero_accepted := false
var _trade_mode := false
var _type_tween: Tween

const CHARS_PER_SEC := 60.0
var _tex_chicken: Texture2D
var _tex_bow: Texture2D
var _tex_arrow: Texture2D


func _ready() -> void:
	_hide()
	_tex_chicken = load("res://Assets/CHIENCOOK.png")
	_tex_bow = load("res://Assets/Bow.png")
	_tex_arrow = load("res://Assets/arrow.png")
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
	_trade_mode = false
	_portrait.texture = _tex_chicken
	_name.text = "Свинья-герой"
	_btn_accept.show()
	_btn_accept.text = "Согласен (5 кур)"
	_btn_accept.disabled = not has_enough
	_btn_refuse.show()
	_btn_refuse.text = "Отказать"
	_btn_continue.hide()
	_typewriter("Хрю! Здравствуй, путник. Я — свинья-герой. За 5 жареных кур я пойду с тобой и буду жечь врагов лазерами из глаз. Согласен?")
	_show()


func show_post7_offer(has_gold: bool, is_hero: bool) -> void:
	_trade_mode = false
	_portrait.texture = _tex_chicken
	_name.text = "Свинья-герой" if is_hero else "Свинья-кусака"
	_btn_accept.show()
	_btn_accept.text = "Купить (5 золота)"
	_btn_accept.disabled = not has_gold
	_btn_refuse.show()
	_btn_refuse.text = "Отказать"
	_btn_continue.hide()
	var who := "жгу врагов лазерами из глаз" if is_hero else "кусаю врагов ночью"
	_typewriter("Хрю! Я — " + ("свинья-герой" if is_hero else "свинья-кусака") + ". За 5 золота пойду с тобой и буду " + who + ". Берёшь?")
	_show()


func show_sword_offer(has_gold: bool) -> void:
	_trade_mode = false
	_portrait.texture = load("res://Assets/SWORD.png")
	_name.text = "Свинья-торговец"
	_btn_accept.show()
	_btn_accept.text = "Купить (5 золота)"
	_btn_accept.disabled = not has_gold
	_btn_refuse.show()
	_btn_refuse.text = "Отказать"
	_btn_continue.hide()
	_typewriter("Хрю! Каменный меч удваивает урон по врагам. Всего 5 золота. Берёшь?")
	_show()


func show_trade(item_name: String, price_text: String, has_enough: bool) -> void:
	_trade_mode = true
	_portrait.texture = _tex_bow
	_name.text = "Свинья-торговец"
	_btn_accept.show()
	_btn_accept.text = "Купить"
	_btn_accept.disabled = not has_enough
	_btn_refuse.show()
	_btn_refuse.text = "Отказаться"
	_btn_continue.hide()
	_typewriter("Хрю! Я продаю " + item_name + " за " + price_text + ". Берёшь?")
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
	if _trade_mode:
		_hide()
		Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
		trade_accepted.emit()
	else:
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


func show_biter_offer(has_gold: bool, has_chicken: bool) -> void:
	_trade_mode = false
	_portrait.texture = _tex_chicken
	_name.text = "Свинья-кусака"
	_btn_accept.show()
	_btn_accept.text = "Да (3 золота + 1 курица)"
	_btn_accept.disabled = not (has_gold and has_chicken)
	_btn_refuse.show()
	_btn_refuse.text = "Отказать"
	_btn_continue.hide()
	_typewriter("Хрю! Я — свинья-кусака. За 3 золота и 1 курицу пойду с тобой и буду кусать твоих врагов ночью! Согласен?")
	_show()


func _on_refuse() -> void:
	_hide()
	Input.set_mouse_mode(Input.MOUSE_MODE_CAPTURED)
	if _trade_mode:
		trade_refused.emit()
	else:
		refused.emit()
