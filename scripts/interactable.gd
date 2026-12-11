extends Area2D

@export_enum(
	"Terminal",
	"Code Door",
	"Access Card",
	"Exit Door",
	"Storage Locker",
	"Maintenance Note",
	"Fabrication Terminal",
	"Insulation Gloves Hazard",
	"Fuse Candidate",
	"Generator",
	"Fuse Socket",
	"Supply Terminal",
	"Core Diagnostics",
	"Core Lever",
	"Core Activation",
	"Terminal Electric Hazard"
) var kind: int = 0
@export var prompt_text: String = "Inspect"
@export var data_id: String = ""
@export var data_value: String = ""


func _ready() -> void:
	add_to_group("interactable")
