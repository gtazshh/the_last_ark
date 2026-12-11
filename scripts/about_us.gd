extends Control

const MAIN_MENU_SCENE_PATH := "res://scenes/MainMenu.tscn"
var is_closing: bool = false

@onready var close_button: Button = $CloseButton
@onready var card_nodes: Array = [
	$DeveloperCardAzam, $DeveloperCardAde, $AssistantCard, $InstructorCard
]
@onready var photo_frames: Array = [$AzamPhotoFrame, $AdePhotoFrame]
@onready var text_labels: Array = [
	$Title, $DeveloperHeading,
	$AzamName, $AzamNIM, $AzamProgram,
	$AdeName, $AdeNIM, $AdeProgram,
	$PracticumHeading, $AssistantOneName, $AssistantOneNIM,
	$AssistantTwoName, $AssistantTwoNIM,
	$InstructorHeading, $InstructorName, $InstructorNIP,
	$InstitutionHeading, $InstitutionName
]


func _ready() -> void:
	_apply_fonts()
	_style_cards()
	_style_close_button()
	close_button.pressed.connect(_return_to_menu)
	modulate.a = 0.0
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 1.0, 0.24)


func _apply_fonts() -> void:
	var regular_path := "res://assets/fonts/SpaceMono-Regular.ttf"
	var bold_path := "res://assets/fonts/SpaceMono-Bold.ttf"
	if ResourceLoader.exists(regular_path):
		var regular_font := load(regular_path) as Font
		for label in text_labels:
			label.add_theme_font_override("font", regular_font)
	if ResourceLoader.exists(bold_path):
		var bold_font := load(bold_path) as Font
		for label in [$Title, $DeveloperHeading, $PracticumHeading, $InstructorHeading, $InstitutionHeading]:
			label.add_theme_font_override("font", bold_font)
	close_button.add_theme_font_override("font", load(bold_path) as Font)


func _card_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(1.0, 1.0, 1.0, 0.70)
	style.border_color = Color(0.43, 0.64, 0.88, 0.48)
	style.set_border_width_all(1)
	style.set_corner_radius_all(17)
	style.shadow_color = Color(0.18, 0.36, 0.68, 0.12)
	style.shadow_size = 7
	style.shadow_offset = Vector2(0, 3)
	return style


func _style_cards() -> void:
	for card in card_nodes:
		card.add_theme_stylebox_override("panel", _card_style())
	for frame in photo_frames:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(1.0, 1.0, 1.0, 0.98)
		style.border_color = Color(0.62, 0.74, 0.91, 0.72)
		style.set_border_width_all(3)
		style.set_corner_radius_all(4)
		style.shadow_color = Color(0.1, 0.23, 0.45, 0.22)
		style.shadow_size = 8
		style.shadow_offset = Vector2(2, 3)
		frame.add_theme_stylebox_override("panel", style)


func _style_close_button() -> void:
	close_button.add_theme_color_override("font_color", Color(0.12, 0.31, 0.62, 1.0))
	close_button.add_theme_color_override("font_hover_color", Color(0.07, 0.19, 0.42, 1.0))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(1.0, 1.0, 1.0, 0.84)
	normal.border_color = Color(0.35, 0.58, 0.85, 0.72)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(26)
	normal.shadow_color = Color(0.14, 0.32, 0.62, 0.16)
	normal.shadow_size = 7
	close_button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.84, 0.93, 1.0, 1.0)
	hover.border_color = Color(0.17, 0.44, 0.79, 0.95)
	close_button.add_theme_stylebox_override("hover", hover)
	close_button.add_theme_stylebox_override("focus", hover)
	close_button.add_theme_stylebox_override("pressed", hover)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_return_to_menu()
		get_viewport().set_input_as_handled()


func _return_to_menu() -> void:
	if is_closing:
		return
	is_closing = true
	close_button.disabled = true
	AudioManager.play_sfx("ui_click")
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 0.0, 0.16)
	await tween.finished
	var result := get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)
	if result != OK:
		is_closing = false
		close_button.disabled = false
		modulate.a = 1.0
		push_error("Could not return to Main Menu: " + str(result))
