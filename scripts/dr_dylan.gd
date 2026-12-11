extends CharacterBody2D

signal interaction_requested(target: Area2D)
signal prompt_changed(text: String)
signal lives_changed(current_lives: int)
signal died

@export var move_speed: float = 190.0
@export var damage_cooldown: float = 1.25
@export_range(0.12, 0.8, 0.02) var footstep_interval: float = 0.34

@onready var sprite: AnimatedSprite2D = $AnimatedSprite2D
@onready var interaction_area: Area2D = $InteractionArea
@onready var damage_timer: Timer = $DamageCooldown

var lives: int = 3
var has_access_card: bool = false
var knows_door_code: bool = false
var controls_enabled: bool = true
var last_direction: String = "down"
var current_target: Area2D = null
var footstep_elapsed: float = 0.0
var last_prompt_text: String = ""


func _ready() -> void:
	add_to_group("player")
	lives = GameState.lives
	lives_changed.emit(lives)
	_play_animation("idle_down")


func _physics_process(_delta: float) -> void:
	if not controls_enabled:
		velocity = Vector2.ZERO
		move_and_slide()
		return

	var direction := Input.get_vector("move_left", "move_right", "move_up", "move_down")
	velocity = direction * move_speed
	move_and_slide()
	_update_footsteps(_delta)
	_update_animation(direction)
	_update_interactable_target()


func _process(_delta: float) -> void:
	if controls_enabled and Input.is_action_just_pressed("interact"):
		if is_instance_valid(current_target):
			interaction_requested.emit(current_target)


func _update_footsteps(delta: float) -> void:
	if get_real_velocity().length() > 8.0 and controls_enabled and not is_zero_approx(move_speed):
		footstep_elapsed += delta
		if footstep_elapsed >= footstep_interval:
			footstep_elapsed = 0.0
			AudioManager.play_sfx("footstep", -5.0)
	else:
		footstep_elapsed = 0.0


func _update_animation(direction: Vector2) -> void:
	var animation_name: String
	if direction.length() > 0.01:
		if absf(direction.x) > absf(direction.y):
			last_direction = "left" if direction.x < 0.0 else "right"
		else:
			last_direction = "up" if direction.y < 0.0 else "down"
		animation_name = "walk_" + last_direction
	else:
		animation_name = "idle_" + last_direction
	_play_animation(animation_name)


func _play_animation(animation_name: String) -> void:
	if sprite.sprite_frames == null:
		return
	if sprite.sprite_frames.has_animation(animation_name):
		if sprite.animation != animation_name:
			sprite.play(animation_name)
	else:
		push_warning("Prof. Dylan animation is missing: " + animation_name)


func _update_interactable_target() -> void:
	var nearest: Area2D = null
	var nearest_distance: float = INF
	for area in interaction_area.get_overlapping_areas():
		if area.is_in_group("interactable"):
			var distance := global_position.distance_to(area.global_position)
			if distance < nearest_distance:
				nearest_distance = distance
				nearest = area
	current_target = nearest
	var action_text := ""
	if is_instance_valid(current_target):
		action_text = str(current_target.get("prompt_text")).strip_edges()
		while action_text.begins_with("[E]"):
			action_text = action_text.trim_prefix("[E]").strip_edges()
	if action_text != last_prompt_text:
		last_prompt_text = action_text
		prompt_changed.emit(action_text)


func set_controls_enabled(enabled: bool) -> void:
	controls_enabled = enabled
	if not enabled:
		velocity = Vector2.ZERO
		footstep_elapsed = 0.0


func take_damage() -> void:
	if not damage_timer.is_stopped() or lives <= 0:
		return
	lives = maxi(lives - 1, 0)
	GameState.set_lives(lives)
	lives_changed.emit(lives)
	damage_timer.start(damage_cooldown)
	var tween := create_tween()
	tween.tween_property(sprite, "modulate", Color(1.0, 0.35, 0.35, 0.45), 0.08)
	tween.tween_property(sprite, "modulate", Color.WHITE, 0.22)
	if lives == 0:
		set_controls_enabled(false)
		died.emit()
