extends Area2D

@export var hazard_size: Vector2 = Vector2(150.0, 52.0)
@export var pulse_speed: float = 12.0
@export var sprite_sheet_path: String = "res://assets/animations/electric_arc_spritesheet.png"
@export var hazard_tint: Color = Color(0.78, 0.95, 1.0, 1.0)

const FRAME_SIZE: Vector2i = Vector2i(256, 160)
var electric_sprite: AnimatedSprite2D


func _ready() -> void:
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)
	_create_electric_animation()


func _create_electric_animation() -> void:
	if not ResourceLoader.exists(sprite_sheet_path):
		push_warning("Electric sprite sheet missing: " + sprite_sheet_path)
		return
	var atlas_texture := load(sprite_sheet_path) as Texture2D
	if atlas_texture == null:
		return
	var frames := SpriteFrames.new()
	frames.add_animation("electric")
	frames.set_animation_speed("electric", pulse_speed)
	frames.set_animation_loop("electric", true)
	for frame_index in range(8):
		var atlas := AtlasTexture.new()
		atlas.atlas = atlas_texture
		var x: int = frame_index % 4
		var y: int = int(frame_index / 4)
		atlas.region = Rect2(Vector2(x * FRAME_SIZE.x, y * FRAME_SIZE.y), Vector2(FRAME_SIZE.x, FRAME_SIZE.y))
		frames.add_frame("electric", atlas)
	electric_sprite = AnimatedSprite2D.new()
	electric_sprite.name = "ElectricArcAnimation"
	electric_sprite.sprite_frames = frames
	electric_sprite.animation = "electric"
	electric_sprite.centered = true
	electric_sprite.modulate = hazard_tint
	electric_sprite.z_index = 6
	var hitbox := get_node_or_null("CollisionShape2D") as CollisionShape2D
	if hitbox != null:
		electric_sprite.position = hitbox.position
	if hazard_size.y > hazard_size.x:
		electric_sprite.rotation = PI / 2.0
		electric_sprite.scale = Vector2(hazard_size.y / float(FRAME_SIZE.x), hazard_size.x / float(FRAME_SIZE.y))
	else:
		electric_sprite.scale = Vector2(hazard_size.x / float(FRAME_SIZE.x), hazard_size.y / float(FRAME_SIZE.y))
	add_child(electric_sprite)
	electric_sprite.play("electric")


func _on_body_entered(body: Node2D) -> void:
	if body.is_in_group("player") and body.has_method("take_damage"):
		body.take_damage()
		AudioManager.play_sfx("hazard")
