extends Control

@export var stage_title: String = "STAGE UNDER CONSTRUCTION"
@onready var title_label: Label = $TitleLabel
@onready var back_button: Button = $BackButton

func _ready() -> void:
    title_label.text = stage_title
    back_button.pressed.connect(func(): get_tree().change_scene_to_file("res://scenes/MainMenu.tscn"))
