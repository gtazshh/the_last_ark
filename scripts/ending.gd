extends Control

# The ending follows the same dialogue flow as Intro:
# - Ship AI uses DialogueUI with dialogue_large.png.
# - Prof. Dylan uses BriefingDialogueUI with dialogue_dylan.png.
# - First click during typewriter reveals the whole line; the next click advances.
# - Typing ticks use AudioManager.play_typing_tick(), exactly like Intro.

const MAIN_MENU_SCENE_PATH: String = "res://scenes/MainMenu.tscn"
const SLIDES: Array[Dictionary] = [
	{
		"image": preload("res://assets/ending/ending_01_systems_restored.jpg"),
		"speaker": "PROF. DYLAN",
		"text": "The reactor is stable. Power is flowing through the Ark again, and every critical system is responding. We brought this ship back from the edge."
	},
	{
		"image": preload("res://assets/ending/ending_02_survivors_safe.jpg"),
		"speaker": "SHIP AI",
		"text": "Life support and habitation systems are fully restored. All remaining survivors have gathered in the observation lounge. Medical and environmental readings are stable. The crew is safe."
	},
	{
		"image": preload("res://assets/ending/ending_03_new_horizon.jpg"),
		"speaker": "PROF. DYLAN",
		"text": "Take a look outside. Earth is still behind us, but the Ark is ready to carry everyone toward a new home. You gave this crew another chance. Thank you."
	}
]

@export_group("Ending Dialogue")
@export_range(0.008, 0.12, 0.002) var dialogue_typewriter_speed: float = 0.025
@export_range(0.1, 2.0, 0.05) var screen_fade_duration: float = 0.5

@onready var backdrop: TextureRect = $Backdrop
@onready var dialogue_ui: Control = $DialogueUI
@onready var speaker_label: Label = $DialogueUI/SpeakerLabel
@onready var dialogue_label: Label = $DialogueUI/DialogueLabel
@onready var next_button: Button = $DialogueUI/NextButton
@onready var dylan_dialogue_ui: Control = $BriefingDialogueUI
@onready var dylan_speaker_label: Label = $BriefingDialogueUI/BriefingSpeakerLabel
@onready var dylan_text_label: Label = $BriefingDialogueUI/BriefingTextLabel
@onready var dylan_next_button: Button = $BriefingDialogueUI/BriefingNextButton
@onready var fade_overlay: ColorRect = $FadeOverlay

var current_slide_index: int = 0
var is_transitioning: bool = false
var dialogue_is_typing: bool = false
var active_dialogue_label: Label = null
var active_dialogue_token: int = 0


func _ready() -> void:
	AudioManager.play_music("ending")
	_apply_space_mono_font()

	dialogue_ui.hide()
	dylan_dialogue_ui.hide()
	next_button.hide()
	next_button.disabled = true
	next_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dylan_next_button.hide()
	dylan_next_button.disabled = true
	dylan_next_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for control in [speaker_label, dialogue_label, dylan_speaker_label, dylan_text_label]:
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE

	fade_overlay.show()
	fade_overlay.modulate.a = 1.0
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_overlay.z_index = 100
	dialogue_ui.z_index = 20
	dylan_dialogue_ui.z_index = 30

	_prepare_slide(0)
	await _fade_screen(0.0)
	_start_typewriter(active_dialogue_label)


func _apply_space_mono_font() -> void:
	var font_path := "res://assets/fonts/SpaceMono-Regular.ttf"
	if not ResourceLoader.exists(font_path):
		push_warning("Space Mono font missing. Add assets/fonts/SpaceMono-Regular.ttf.")
		return
	var font := load(font_path) as Font
	if font == null:
		return
	for control in [speaker_label, dialogue_label, next_button, dylan_speaker_label, dylan_text_label, dylan_next_button]:
		control.add_theme_font_override("font", font)


func _prepare_slide(index: int) -> void:
	if index < 0 or index >= SLIDES.size():
		return
	current_slide_index = index
	var slide: Dictionary = SLIDES[index]
	var texture := slide["image"] as Texture2D
	if texture == null:
		push_error("Ending image could not be loaded for slide %d." % (index + 1))
		return
	backdrop.texture = texture

	var speaker := str(slide["speaker"])
	var text_value := str(slide["text"])
	if speaker.to_upper().contains("DYLAN"):
		dialogue_ui.hide()
		dylan_speaker_label.text = "PROF. DYLAN"
		dylan_text_label.text = text_value
		dylan_text_label.visible_characters = 0
		dylan_dialogue_ui.modulate.a = 1.0
		dylan_dialogue_ui.show()
		active_dialogue_label = dylan_text_label
	else:
		dylan_dialogue_ui.hide()
		speaker_label.text = speaker
		dialogue_label.text = text_value
		dialogue_label.visible_characters = 0
		dialogue_ui.modulate.a = 1.0
		dialogue_ui.show()
		active_dialogue_label = dialogue_label


func _start_typewriter(target_label: Label) -> void:
	active_dialogue_token += 1
	var token := active_dialogue_token
	active_dialogue_label = target_label
	dialogue_is_typing = true
	target_label.visible_characters = 0
	_run_typewriter(target_label, token)


func _run_typewriter(target_label: Label, token: int) -> void:
	for index in range(target_label.text.length()):
		if token != active_dialogue_token or not is_inside_tree() or not target_label.visible:
			return
		target_label.visible_characters = index + 1
		if index % 3 == 0 and not target_label.text.substr(index, 1).strip_edges().is_empty():
			AudioManager.play_typing_tick()
		await get_tree().create_timer(dialogue_typewriter_speed).timeout

	if token == active_dialogue_token and is_inside_tree():
		target_label.visible_characters = -1
		dialogue_is_typing = false


func _input(event: InputEvent) -> void:
	if is_transitioning:
		return
	var advance := false
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		advance = true
	elif event is InputEventScreenTouch and event.pressed:
		advance = true
	elif event is InputEventKey and event.pressed and not event.echo:
		advance = event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER or event.keycode == KEY_SPACE
	if not advance:
		return
	get_viewport().set_input_as_handled()
	await _advance_story()


func _advance_story() -> void:
	if is_transitioning:
		return
	AudioManager.play_sfx("ui_click")
	if dialogue_is_typing and is_instance_valid(active_dialogue_label):
		active_dialogue_token += 1
		active_dialogue_label.visible_characters = -1
		dialogue_is_typing = false
		return

	if current_slide_index < SLIDES.size() - 1:
		is_transitioning = true
		active_dialogue_token += 1
		dialogue_ui.hide()
		dylan_dialogue_ui.hide()
		await _fade_screen(1.0)
		_prepare_slide(current_slide_index + 1)
		await _fade_screen(0.0)
		_start_typewriter(active_dialogue_label)
		is_transitioning = false
	else:
		await _return_to_menu()


func _return_to_menu() -> void:
	if is_transitioning:
		return
	is_transitioning = true
	active_dialogue_token += 1
	await _fade_screen(1.0)
	# Preserve unlocked stages and campaign progress on return to the menu.
	var result := get_tree().change_scene_to_file(MAIN_MENU_SCENE_PATH)
	if result != OK:
		push_error("Could not return to MainMenu.tscn. Error: " + str(result))
		is_transitioning = false
		await _fade_screen(0.0)


func _fade_screen(target_alpha: float) -> void:
	fade_overlay.show()
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_property(fade_overlay, "modulate:a", target_alpha, screen_fade_duration)
	await tween.finished
	if target_alpha <= 0.0:
		fade_overlay.hide()
