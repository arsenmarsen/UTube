extends Control
## Меню выбора уровня. Новый уровень = добавить путь в LEVELS.

const LEVELS := [
	"res://scenes/level_1.tscn",
]

@onready var grid: GridContainer = $Center/Grid


func _ready() -> void:
	for index in LEVELS.size():
		var button: LevelButton = LevelButton.new()
		button.level = index + 1
		button.pressed.connect(_on_level_selected.bind(index))
		grid.add_child(button)


func _on_level_selected(index: int) -> void:
	get_tree().change_scene_to_file(LEVELS[index])
