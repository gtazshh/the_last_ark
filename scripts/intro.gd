extends Control

# THE LAST ARK - INTRO FLOW
# Slides 1-4 use the slim dialogue frame. Slide 5 uses the standard frame
# with Professor Dylan's portrait on the left. The final briefing is image-only
# and uses the existing transparent Start Mission button hit area.

const STAGE1_SCENE_PATH: String = "res://scenes/Stage1.tscn"
# Prefer the replaceable JPG artwork shown in the user's file manager screenshot.
# PNG versions remain as backward-compatible fallbacks.
const BRIEFING_IMAGE_CANDIDATES: Array[String] = [
	"res://assets/intro/intro_06_stage01_briefing_en.jpg",
	"res://assets/intro/intro_06_stage01_briefing_en.png",
	"res://assets/intro/intro_06_stage01_briefing.jpg",
	"res://assets/intro/intro_06_stage01_briefing.png"
]

const INTRO_03_SEQUENCE: Array[String] = [
	"res://assets/intro/Intro_03-01.jpg",
	"res://assets/intro/Intro_03-02.jpg",
    "res://assets/intro/intro_03-03.png"
]

const SLIDES: Array[Dictionary] = [
	{
		"image": "res://assets/intro/intro_01.png",
		"speaker": "SHIP LOG",
		"text": "Year 2189. Earth's surface has become increasingly hostile, and the last evacuation fleet has already left the planet behind. The Last Ark carries the remaining survivors toward a distant colony world. For months, the journey has been stable. Tonight, that silence is broken."
	},
	{
		"image": "res://assets/intro/intro_02.png",
		"speaker": "SHIP AI",
		"text": "EMERGENCY ALERT. A violent impact has damaged the port-side service hull. Auxiliary power is fluctuating, navigation has stopped responding, and several automatic repair systems are offline. Life-support reserves remain stable, but the ship can no longer protect itself without manual intervention."
	},
	{
		"image": "res://assets/intro/intro_03-03.png",
		"speaker": "SHIP AI",
		"text": "DIAGNOSTIC REPORT: three critical networks have failed — Security Access, Generator Control, and Core Command. Corrupted access protocols are preventing the ship AI from repairing these systems remotely. The reactor is still running, but its output is unstable and its temperature continues to rise."
	},
	{
		"image": "res://assets/intro/intro_04.png",
		"speaker": "SHIP AI",
		"text": "Emergency bulkheads are sealed. Electrical surges are spreading across the control deck, and the manual override can only be restored from inside the ship. If the Core Reactor reaches critical overload, every remaining system will shut down. An authorized engineer must act before that happens."
	},
	{
		"image": "res://assets/intro/intro_05_prof_dylan.png",
		"speaker": "PROF. DYLAN",
		"text": "Professor Dylan speaking. I will guide you through the Ark's manual repair systems."
	}
]

# These pages appear on slide 5 in the standard portrait dialogue box.
const DYLAN_INTRO_PAGES: Array[String] = [
	"I designed the Ark's repair network. The ship AI can monitor the damage, but only manual repairs can restore the locked systems. I will guide you.",
	"First, find the Maintenance Note in the lower-left storage crates. It contains the override needed for the service hatch.",
	"Use the code from the note at the lower-right hatch, collect the Access Card, and unlock the upper door. Gather Copper Wire, Alloy Parts, Static Patches, and Energy Cells. Avoid live electrical panels; you have three lives."
]

@export_group("Story Dialogue")
@export_range(0.008, 0.12, 0.002) var dialogue_typewriter_speed: float = 0.025

@export_group("Screen Transition")
@export_range(0.1, 2.0, 0.05) var screen_fade_duration: float = 0.5

@export_group("Intro 03 Reveal")
@export_range(0.1, 3.0, 0.05) var intro03_image_hold: float = 1.0
@export_range(0.1, 2.0, 0.05) var intro03_fade_duration: float = 0.4
@export_range(0.0, 2.0, 0.05) var intro03_final_hold: float = 0.8

@onready var backdrop: TextureRect = $Backdrop
@onready var dialogue_ui: Control = $DialogueUI
@onready var speaker_label: Label = $DialogueUI/SpeakerLabel
@onready var dialogue_label: Label = $DialogueUI/DialogueLabel
@onready var next_button: Button = $DialogueUI/NextButton
@onready var skip_button: Button = $SkipButton
@onready var start_button: Button = $StartMissionButton
@onready var fade_overlay: ColorRect = $FadeOverlay
@onready var briefing_dialogue_ui: Control = $BriefingDialogueUI
@onready var briefing_speaker_label: Label = $BriefingDialogueUI/BriefingSpeakerLabel
@onready var briefing_text_label: Label = $BriefingDialogueUI/BriefingTextLabel
@onready var briefing_next_button: Button = $BriefingDialogueUI/BriefingNextButton

var slide_index: int = 0
var dylan_page_index: int = 0
var is_transitioning: bool = false
var intro03_sequence_available: bool = false
var intro_flow_token: int = 0
var dialogue_is_typing: bool = false
var active_dialogue_label: Label = null
var active_dialogue_token: int = 0


func _ready() -> void:
	AudioManager.play_music("intro")
	skip_button.pressed.connect(_on_skip_pressed)
	start_button.pressed.connect(_on_start_pressed)

	_apply_space_mono_font()

	dialogue_ui.hide()
	briefing_dialogue_ui.hide()
	next_button.hide()
	next_button.disabled = true
	next_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	briefing_next_button.hide()
	briefing_next_button.disabled = true
	briefing_next_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for control in [speaker_label, dialogue_label, briefing_speaker_label, briefing_text_label]:
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skip_button.show()
	start_button.hide()
	start_button.disabled = true
	start_button.text = ""
	start_button.flat = true
	start_button.mouse_filter = Control.MOUSE_FILTER_STOP

	fade_overlay.show()
	fade_overlay.modulate.a = 1.0
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fade_overlay.z_index = 100
	dialogue_ui.z_index = 20
	briefing_dialogue_ui.z_index = 30
	skip_button.z_index = 110
	start_button.z_index = 111

	intro03_sequence_available = _has_intro03_sequence()
	if not intro03_sequence_available:
		push_warning("Intro 03 image sequence is incomplete. The project will use the full composition instead.")

	await _fade_screen(0.0)
	await _show_story_slide(0)


func _apply_space_mono_font() -> void:
	var font_path := "res://assets/fonts/SpaceMono-Regular.ttf"
	if not ResourceLoader.exists(font_path):
		push_warning("Space Mono font missing. Add assets/fonts/SpaceMono-Regular.ttf.")
		return
	var font := load(font_path) as Font
	if font == null:
		return
	for control in [speaker_label, dialogue_label, next_button, skip_button, briefing_speaker_label, briefing_text_label, briefing_next_button, start_button]:
		control.add_theme_font_override("font", font)


func _has_intro03_sequence() -> bool:
	for image_path in INTRO_03_SEQUENCE:
		if not ResourceLoader.exists(image_path):
			return false
	return true


func _show_story_slide(index: int) -> void:
	if index < 0 or index >= SLIDES.size():
		return

	intro_flow_token += 1
	var local_flow_token := intro_flow_token
	slide_index = index
	var image_path := str(SLIDES[index]["image"])
	if index == 2 and intro03_sequence_available:
		image_path = INTRO_03_SEQUENCE[0]

	var texture := load(image_path) as Texture2D
	if texture == null:
		push_error("Could not load intro artwork: " + image_path)
		return

	backdrop.texture = texture
	backdrop.show()
	briefing_dialogue_ui.hide()
	briefing_next_button.hide()
	dialogue_ui.hide()
	next_button.hide()
	skip_button.show()
	start_button.hide()

	await _fade_screen(0.0)
	if local_flow_token != intro_flow_token:
		return

	if index == 2 and intro03_sequence_available:
		await _play_intro03_sequence(local_flow_token)
		if local_flow_token != intro_flow_token:
			return

	_present_dialogue(index)


func _play_intro03_sequence(local_flow_token: int) -> void:
	await get_tree().create_timer(intro03_image_hold).timeout
	if local_flow_token != intro_flow_token:
		return

	for image_index in range(1, INTRO_03_SEQUENCE.size()):
		if not is_inside_tree() or local_flow_token != intro_flow_token:
			return
		await _fade_screen(1.0, intro03_fade_duration)
		if local_flow_token != intro_flow_token:
			return
		var next_path := INTRO_03_SEQUENCE[image_index]
		var next_texture := load(next_path) as Texture2D
		if next_texture == null:
			push_error("Intro 03 artwork failed to load: " + next_path)
			return
		backdrop.texture = next_texture
		await _fade_screen(0.0, intro03_fade_duration)
		if local_flow_token != intro_flow_token:
			return
		if image_index < INTRO_03_SEQUENCE.size() - 1:
			await get_tree().create_timer(intro03_image_hold).timeout
			if local_flow_token != intro_flow_token:
				return

	await get_tree().create_timer(intro03_final_hold).timeout


func _present_dialogue(index: int) -> void:
	if index == 4:
		_present_dylan_intro_page(0)
		return

	var slide: Dictionary = SLIDES[index]
	speaker_label.text = str(slide["speaker"])
	dialogue_label.text = str(slide["text"])
	dialogue_label.visible_characters = 0
	
	briefing_dialogue_ui.hide()
	dialogue_ui.modulate.a = 1.0
	dialogue_ui.show()
	_start_intro_typewriter(dialogue_label)


func _present_dylan_intro_page(page_index: int) -> void:
	dylan_page_index = clampi(page_index, 0, DYLAN_INTRO_PAGES.size() - 1)
	dialogue_ui.hide()
	briefing_speaker_label.text = "PROF. DYLAN"
	briefing_text_label.text = DYLAN_INTRO_PAGES[dylan_page_index]
	briefing_text_label.visible_characters = -1
	briefing_dialogue_ui.modulate.a = 1.0
	briefing_dialogue_ui.show()
	_start_intro_typewriter(briefing_text_label)


func _start_intro_typewriter(target_label: Label) -> void:
	active_dialogue_token += 1
	var token := active_dialogue_token
	active_dialogue_label = target_label
	dialogue_is_typing = true
	target_label.visible_characters = 0
	_run_intro_typewriter(target_label, token)


func _run_intro_typewriter(target_label: Label, token: int) -> void:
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


func _on_next_pressed() -> void:
	if is_transitioning:
		return
	AudioManager.play_sfx("ui_click")
	is_transitioning = true
	dialogue_ui.hide()
	skip_button.hide()
	await _fade_screen(1.0)

	if slide_index < SLIDES.size() - 1:
		var next_index := slide_index + 1
		is_transitioning = false
		await _show_story_slide(next_index)
	else:
		await _show_briefing()


func _on_dylan_next_pressed() -> void:
	if is_transitioning:
		return
	AudioManager.play_sfx("ui_click")
	is_transitioning = true
	briefing_dialogue_ui.hide()

	if dylan_page_index < DYLAN_INTRO_PAGES.size() - 1:
		is_transitioning = false
		_present_dylan_intro_page(dylan_page_index + 1)
	else:
		await _show_briefing()


func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if is_transitioning:
		return
	if not dialogue_ui.visible and not briefing_dialogue_ui.visible:
		return
	if dialogue_is_typing and is_instance_valid(active_dialogue_label):
		active_dialogue_token += 1
		active_dialogue_label.visible_characters = -1
		dialogue_is_typing = false
		get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if dialogue_ui.visible:
		await _on_next_pressed()
	elif briefing_dialogue_ui.visible:
		await _on_dylan_next_pressed()


func _on_skip_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	if is_transitioning:
		return
	await _show_briefing()


func _resolve_briefing_image_path() -> String:
	for image_path in BRIEFING_IMAGE_CANDIDATES:
		if ResourceLoader.exists(image_path) or FileAccess.file_exists(image_path):
			return image_path
	return ""


func _show_briefing() -> void:
	# Stop the dialogue flow and show only the briefing artwork.
	intro_flow_token += 1
	is_transitioning = true
	next_button.hide()
	briefing_next_button.hide()
	skip_button.hide()
	dialogue_ui.hide()
	briefing_dialogue_ui.hide()

	start_button.hide()
	start_button.disabled = true

	# Fade to black before replacing the intro image.
	await _fade_screen(1.0)

	var briefing_path := _resolve_briefing_image_path()
	if briefing_path.is_empty():
		push_error("No Stage 01 briefing artwork found. Expected intro_06_stage01_briefing_en.jpg (preferred) or a PNG fallback in res://assets/intro/.")
		is_transitioning = false
		return

	print("[INTRO] Loading final briefing artwork: ", briefing_path)
	var briefing_texture := load(briefing_path) as Texture2D
	if briefing_texture == null:
		push_error("Could not load briefing image: " + briefing_path)
		is_transitioning = false
		return

	backdrop.texture = briefing_texture
	backdrop.show()

	# Keep the existing transparent click area over START MISSION.
	# The text/button artwork is already part of the briefing image.
	start_button.text = ""
	start_button.flat = true
	start_button.mouse_filter = Control.MOUSE_FILTER_STOP
	start_button.disabled = true
	start_button.show()

	# No Prof. Dylan dialogue panel on this final briefing image.
	dialogue_ui.hide()
	briefing_dialogue_ui.hide()

	await _fade_screen(0.0)

	# Enable the invisible Start Mission hit area after the fade-in.
	start_button.disabled = false
	start_button.grab_focus()
	is_transitioning = false

func _on_start_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	if is_transitioning or start_button.disabled:
		return
	is_transitioning = true
	start_button.disabled = true
	await _fade_screen(1.0)
	if not ResourceLoader.exists(STAGE1_SCENE_PATH):
		push_error("Stage 1 scene not found: " + STAGE1_SCENE_PATH)
		is_transitioning = false
		start_button.disabled = false
		await _fade_screen(0.0)
		return
	var result := get_tree().change_scene_to_file(STAGE1_SCENE_PATH)
	if result != OK:
		push_error("Could not change to Stage1.tscn. Error: " + str(result))
		is_transitioning = false
		start_button.disabled = false
		await _fade_screen(0.0)


func _fade_screen(target_alpha: float, duration: float = -1.0) -> void:
	var fade_time := screen_fade_duration if duration < 0.0 else duration
	fade_overlay.show()
	fade_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := create_tween()
	tween.tween_property(fade_overlay, "modulate:a", target_alpha, fade_time)
	await tween.finished
	if target_alpha <= 0.0:
		fade_overlay.hide()
