extends Area2D

@export var item_id: String = "copper_wire"
@export var display_name: String = "Copper Wire"
@export var quantity: int = 1
@export var texture_path: String = ""
@export var prompt_text: String = "Pick up item"

@onready var icon_sprite: Sprite2D = $Sprite2D


func _ready() -> void:
	add_to_group("interactable")
	collision_layer = 2
	collision_mask = 0
	monitoring = true
	monitorable = true
	if texture_path != "" and ResourceLoader.exists(texture_path):
		icon_sprite.texture = load(texture_path) as Texture2D
	prompt_text = "Pick up " + display_name


func collect_item() -> String:
	GameState.add_item(item_id, quantity)
	var collected_name := display_name
	queue_free()
	return collected_name
