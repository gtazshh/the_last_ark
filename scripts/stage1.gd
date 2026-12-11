extends Node2D

const DOOR_CODE: String = "0427"
const STAGE2_PATH: String = "res://scenes/Stage2.tscn"
const OPEN_DOOR_BACKGROUND_PATH: String = "res://assets/backgrounds/stage1_control_deck_open_placeholder.png"
const TOTAL_PICKUPS: int = 11

@export_group("Stage Dialogue")
@export_range(0.005, 0.12, 0.005) var dialogue_typewriter_speed: float = 0.018
@export_range(0.5, 8.0, 0.25) var dialogue_hold_after_typing: float = 2.0
@export_range(0.1, 1.0, 0.05) var dialogue_fade_duration: float = 0.22

@onready var player: Variant = $Player
@onready var world_objects: Node2D = $WorldObjects
@onready var background_sprite: Sprite2D = $Background
@onready var access_card: Area2D = $WorldObjects/AccessCard
@onready var code_panel: PanelContainer = $CanvasLayer/HUD/CodePanel
@onready var code_input: LineEdit = $CanvasLayer/HUD/CodePanel/CodeVBox/CodeInput
@onready var code_hint: Label = $CanvasLayer/HUD/CodePanel/CodeVBox/CodeHint
@onready var submit_code_button: Button = $CanvasLayer/HUD/CodePanel/CodeVBox/CodeButtons/SubmitCodeButton
@onready var cancel_code_button: Button = $CanvasLayer/HUD/CodePanel/CodeVBox/CodeButtons/CancelCodeButton
@onready var code_door_collision: CollisionShape2D = $WorldBounds/CodeDoorBlocker/CollisionShape2D
@onready var exit_door_collision: CollisionShape2D = $WorldBounds/ExitDoorBlocker/CollisionShape2D
@onready var lives_label: Label = $CanvasLayer/HUD/LivesPanel/LivesLabel
@onready var objective_button: Button = $CanvasLayer/HUD/ObjectiveButton
@onready var objective_panel: Control = $CanvasLayer/HUD/ObjectivePanel
@onready var objective_text: Label = $CanvasLayer/HUD/ObjectivePanel/ObjectiveFrame/ObjectiveText
@onready var objective_close_button: Button = $CanvasLayer/HUD/ObjectivePanel/ObjectiveFrame/ObjectiveCloseButton
@onready var card_icon: Label = $CanvasLayer/HUD/AccessCardPanel/CardHBox/CardIcon
@onready var card_title: Label = $CanvasLayer/HUD/AccessCardPanel/CardHBox/CardInfo/CardTitle
@onready var item_label: Label = $CanvasLayer/HUD/AccessCardPanel/CardHBox/CardInfo/ItemLabel
@onready var prompt_panel: PanelContainer = $CanvasLayer/HUD/PromptPanel
@onready var prompt_label: Label = $CanvasLayer/HUD/PromptPanel/PromptLabel
@onready var dialogue_frame: TextureRect = $CanvasLayer/HUD/DialogueFrame
@onready var speaker_label: Label = $CanvasLayer/HUD/DialogueFrame/SpeakerLabel
@onready var dialogue_label: Label = $CanvasLayer/HUD/DialogueFrame/DialogueLabel
@onready var game_over_panel: PanelContainer = $CanvasLayer/HUD/GameOverPanel
@onready var restart_button: Button = $CanvasLayer/HUD/GameOverPanel/GameOverVBox/RestartButton

var code_door_unlocked: bool = false
var code_panel_open: bool = false
var stage_completed: bool = false
var current_objective: String = "Find the Maintenance Note, enter its four-digit code at the lower-right service hatch, collect the Access Card, gather supplies, and unlock the upper security door."
var dialogue_token: int = 0
var dialogue_skip_requested: bool = false
var pickups_collected: int = 0
var ui_font: Font

var score_label: Label
var energy_label: Label
var energy_bar: ProgressBar
var inventory_button: Button
var inventory_panel: PanelContainer
var inventory_summary_label: Label
var inventory_grid: GridContainer
var energy_cell_button: Button
var medkit_use_button: Button
var result_overlay: Control

var inventory_open: bool = false
var prompt_key_panel: PanelContainer


func _ready() -> void:
	GameState.start_stage("stage1")
	player.lives = GameState.lives
	player.interaction_requested.connect(_on_player_interaction)
	player.prompt_changed.connect(_on_prompt_changed)
	player.lives_changed.connect(_on_lives_changed)
	player.died.connect(_on_player_died)

	submit_code_button.pressed.connect(_on_submit_code_pressed)
	submit_code_button.pressed.connect(_play_ui_click)
	code_input.text_submitted.connect(_on_code_text_submitted)
	cancel_code_button.pressed.connect(_close_code_panel)
	cancel_code_button.pressed.connect(_play_ui_click)
	restart_button.pressed.connect(_on_restart_pressed)
	restart_button.pressed.connect(_play_ui_click)
	objective_button.text = "MISSION: FIND NOTE  →  ENTER CODE  →  ACCESS CARD  →  EXIT"
	objective_button.add_theme_font_size_override("font_size", 10)
	objective_button.focus_mode = Control.FOCUS_NONE
	objective_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_button.mouse_default_cursor_shape = Control.CURSOR_ARROW
	objective_close_button.pressed.connect(_close_objective_panel)
	objective_close_button.pressed.connect(_play_ui_click)

	code_panel.hide()
	objective_panel.hide()
	game_over_panel.hide()
	dialogue_frame.hide()
	prompt_panel.hide()
	access_card.hide()
	access_card.monitoring = false
	code_hint.text = "READ THE MAINTENANCE NOTE FIRST  •  FIND THE FOUR-DIGIT CODE"
	code_door_collision.disabled = false
	exit_door_collision.disabled = false
	$WorldObjects/CodeDoor.set("prompt_text", "Enter the 4-digit maintenance override code (read the note first)")
	$WorldObjects/AccessCard.set("prompt_text", "Take the Access Card from the workstation")
	$WorldObjects/ExitDoor.set("prompt_text", "Unlock the upper security door with the Access Card")
	_refresh_stage1_interaction_prompts()

	var font_path := "res://assets/fonts/SpaceMono-Regular.ttf"
	if ResourceLoader.exists(font_path):
		ui_font = load(font_path) as Font
	_build_runtime_hud()
	_style_interaction_prompt()
	_build_inventory_panel()
	GameState.state_changed.connect(_on_game_state_changed)
	_apply_space_mono()
	update_lives(GameState.lives)
	update_items()
	update_hud()
	set_objective(current_objective)
	prompt_label.text = ""
	prompt_label.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0, 1.0))
	prompt_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.015, 0.035, 1.0))
	prompt_label.add_theme_constant_override("shadow_offset_x", 2)
	prompt_label.add_theme_constant_override("shadow_offset_y", 2)

	AudioManager.play_music("stage1")
	show_dialogue("SHIP AI", "Systems are offline. Find the Maintenance Note in the lower-left storage area. Use its code at the lower-right hatch, take the Access Card from the central workstation, and unlock the upper door.")


func _play_ui_click() -> void:
	AudioManager.play_sfx("ui_click")


func _apply_space_mono() -> void:
	var font_path := "res://assets/fonts/SpaceMono-Regular.ttf"
	if ResourceLoader.exists(font_path):
		ui_font = load(font_path) as Font
	var controls: Array[Control] = [
		lives_label, objective_button, objective_text, objective_close_button,
		item_label, card_icon, card_title, prompt_label, speaker_label, dialogue_label,
		code_input, code_hint, submit_code_button, cancel_code_button
	]
	if ui_font != null:
		for control in controls:
			control.add_theme_font_override("font", ui_font)
	code_hint.add_theme_color_override("font_color", Color(0.82, 0.91, 1.0, 1.0))
	code_input.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0, 1.0))
	code_input.add_theme_color_override("font_placeholder_color", Color(0.48, 0.64, 0.76, 1.0))
	code_input.add_theme_color_override("caret_color", Color(0.25, 0.85, 1.0, 1.0))
	code_hint.add_theme_font_size_override("font_size", 12)
	var code_title := $CanvasLayer/HUD/CodePanel/CodeVBox/CodeTitle as Label
	code_title.add_theme_color_override("font_color", Color(0.35, 0.9, 1.0, 1.0))
	var input_style := StyleBoxFlat.new()
	input_style.bg_color = Color(0.008, 0.025, 0.05, 1.0)
	input_style.border_color = Color(0.12, 0.72, 0.92, 1.0)
	input_style.set_border_width_all(1)
	input_style.set_corner_radius_all(7)
	input_style.content_margin_left = 12.0
	input_style.content_margin_right = 12.0
	code_input.add_theme_stylebox_override("normal", input_style)
	code_input.add_theme_stylebox_override("focus", input_style.duplicate())
	if ui_font != null:
		for node_path in [
			"CanvasLayer/HUD/CodePanel/CodeVBox/CodeTitle",
			"CanvasLayer/HUD/GameOverPanel/GameOverVBox/GameOverTitle",
			"CanvasLayer/HUD/GameOverPanel/GameOverVBox/GameOverText",
			"CanvasLayer/HUD/GameOverPanel/GameOverVBox/RestartButton"
		]:
			var control := get_node_or_null(node_path) as Control
			if control != null:
				control.add_theme_font_override("font", ui_font)


func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.012, 0.035, 0.075, 0.97)
	style.border_color = Color(0.12, 0.72, 0.92, 0.96)
	style.set_border_width_all(2)
	style.set_corner_radius_all(14)
	style.content_margin_left = 18.0
	style.content_margin_right = 18.0
	style.content_margin_top = 14.0
	style.content_margin_bottom = 14.0
	return style


func _make_label(text_value: String, size: int = 16, color: Color = Color(0.9, 0.96, 1.0, 1.0)) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if ui_font != null:
		label.add_theme_font_override("font", ui_font)
	return label


func _style_button(button: Button, size: int = 13) -> void:
	if not button.pressed.is_connected(_play_ui_click):
		button.pressed.connect(_play_ui_click)
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", Color(0.92, 0.98, 1.0, 1.0))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
	button.add_theme_color_override("font_disabled_color", Color(0.44, 0.57, 0.68, 1.0))
	if ui_font != null:
		button.add_theme_font_override("font", ui_font)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.025, 0.16, 0.25, 1.0)
	normal.border_color = Color(0.1, 0.65, 0.84, 1.0)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(8)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(0.04, 0.25, 0.36, 1.0)
	hover.border_color = Color(0.45, 0.9, 1.0, 1.0)
	button.add_theme_stylebox_override("hover", hover)
	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(0.02, 0.1, 0.17, 1.0)
	button.add_theme_stylebox_override("pressed", pressed)


func _build_runtime_hud() -> void:
	var hud: Control = $CanvasLayer/HUD
	var stats_panel := PanelContainer.new()
	stats_panel.name = "MissionStatsPanel"
	stats_panel.anchor_left = 1.0
	stats_panel.anchor_right = 1.0
	stats_panel.offset_left = -390.0
	stats_panel.offset_right = -16.0
	stats_panel.offset_top = 14.0
	stats_panel.offset_bottom = 88.0
	stats_panel.add_theme_stylebox_override("panel", _make_panel_style())
	hud.add_child(stats_panel)

	var stats_box := VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 3)
	stats_panel.add_child(stats_box)
	score_label = _make_label("SCORE  0000", 14, Color(1.0, 0.83, 0.37, 1.0))
	stats_box.add_child(score_label)
	var energy_row := HBoxContainer.new()
	energy_row.add_theme_constant_override("separation", 8)
	stats_box.add_child(energy_row)
	energy_label = _make_label("ENERGY  100/100", 12, Color(0.45, 0.86, 1.0, 1.0))
	energy_label.custom_minimum_size = Vector2(132, 0)
	energy_row.add_child(energy_label)
	energy_bar = ProgressBar.new()
	energy_bar.min_value = 0
	energy_bar.max_value = GameState.MAX_ENERGY
	energy_bar.value = GameState.energy
	energy_bar.show_percentage = false
	energy_bar.custom_minimum_size = Vector2(150, 13)
	energy_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	energy_bar.add_theme_stylebox_override("background", _progress_style(Color(0.02, 0.07, 0.12, 1.0)))
	energy_bar.add_theme_stylebox_override("fill", _progress_style(Color(0.05, 0.72, 0.95, 1.0)))
	energy_row.add_child(energy_bar)

	inventory_button = Button.new()
	inventory_button.text = "INVENTORY  [I]"
	inventory_button.anchor_left = 1.0
	inventory_button.anchor_right = 1.0
	inventory_button.offset_left = -174.0
	inventory_button.offset_right = -16.0
	inventory_button.offset_top = 96.0
	inventory_button.offset_bottom = 137.0
	_style_button(inventory_button, 12)
	inventory_button.pressed.connect(_toggle_inventory_panel)
	hud.add_child(inventory_button)


func _style_interaction_prompt() -> void:
	# The scene previously stored this panel at alpha 0 and z-index -100,
	# so the interaction text existed but was invisible. Rebuild it as a clear
	# bottom-center key prompt with a separate E keycap.
	prompt_panel.z_index = 60
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_panel.modulate = Color.WHITE
	prompt_panel.self_modulate = Color.WHITE
	prompt_panel.offset_left = -370.0
	prompt_panel.offset_right = 370.0
	prompt_panel.offset_top = -94.0
	prompt_panel.offset_bottom = -22.0
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color(0.006, 0.025, 0.055, 0.96)
	panel_style.border_color = Color(0.12, 0.78, 0.98, 0.98)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(12)
	panel_style.shadow_color = Color(0.0, 0.55, 0.95, 0.30)
	panel_style.shadow_size = 12
	panel_style.shadow_offset = Vector2(0, 3)
	panel_style.content_margin_left = 14.0
	panel_style.content_margin_right = 14.0
	panel_style.content_margin_top = 8.0
	panel_style.content_margin_bottom = 8.0
	prompt_panel.add_theme_stylebox_override("panel", panel_style)
	prompt_panel.remove_child(prompt_label)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_panel.add_child(row)
	prompt_key_panel = PanelContainer.new()
	prompt_key_panel.custom_minimum_size = Vector2(46, 44)
	var key_panel := prompt_key_panel
	var key_style := StyleBoxFlat.new()
	key_style.bg_color = Color(0.025, 0.30, 0.45, 1.0)
	key_style.border_color = Color(0.40, 0.91, 1.0, 1.0)
	key_style.set_border_width_all(1)
	key_style.set_corner_radius_all(7)
	key_panel.add_theme_stylebox_override("panel", key_style)
	row.add_child(key_panel)
	var key_label := _make_label("E", 17, Color(0.96, 1.0, 1.0, 1.0))
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	key_panel.add_child(key_label)
	prompt_label.add_theme_font_size_override("font_size", 14)
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prompt_label.custom_minimum_size = Vector2(0, 46)
	prompt_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(prompt_label)
	prompt_panel.hide()


func _set_prompt_visible(should_show: bool) -> void:
	if should_show:
		if not prompt_panel.visible:
			prompt_panel.show()
			prompt_panel.modulate.a = 0.0
			var tween := create_tween()
			tween.tween_property(prompt_panel, "modulate:a", 1.0, 0.14)
	else:
		prompt_panel.hide()


func _progress_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(5)
	return style


func _build_inventory_panel() -> void:
	var hud: Control = $CanvasLayer/HUD
	inventory_panel = PanelContainer.new()
	inventory_panel.name = "InventoryPanel"
	inventory_panel.set_anchors_preset(Control.PRESET_CENTER)
	inventory_panel.offset_left = -350.0
	inventory_panel.offset_top = -260.0
	inventory_panel.offset_right = 350.0
	inventory_panel.offset_bottom = 260.0
	inventory_panel.add_theme_stylebox_override("panel", _make_panel_style())
	inventory_panel.z_index = 100
	inventory_panel.hide()
	hud.add_child(inventory_panel)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 9)
	inventory_panel.add_child(box)
	box.add_child(_make_label("INVENTORY / SHIP SUPPLIES", 19, Color(0.35, 0.9, 1.0, 1.0)))
	box.add_child(_make_label("Collected supplies and mission equipment. Press I to close.", 10, Color(0.62, 0.78, 0.9, 1.0)))
	inventory_grid = GridContainer.new()
	inventory_grid.columns = 3
	inventory_grid.add_theme_constant_override("h_separation", 7)
	inventory_grid.add_theme_constant_override("v_separation", 7)
	box.add_child(inventory_grid)
	inventory_summary_label = _make_label("", 10, Color(0.76, 0.9, 0.98, 1.0))
	inventory_summary_label.custom_minimum_size = Vector2(0, 22)
	box.add_child(inventory_summary_label)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	box.add_child(action_row)
	energy_cell_button = Button.new()
	energy_cell_button.text = "USE ENERGY CELL  (+50 ENERGY)"
	_style_button(energy_cell_button, 11)
	energy_cell_button.pressed.connect(_on_use_energy_cell_pressed)
	energy_cell_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(energy_cell_button)
	medkit_use_button = Button.new()
	medkit_use_button.text = "USE MEDKIT  (+1 LIFE)"
	_style_button(medkit_use_button, 11)
	medkit_use_button.pressed.connect(_on_use_medkit_pressed)
	medkit_use_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(medkit_use_button)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	_style_button(close_button, 11)
	close_button.pressed.connect(_close_inventory_panel)
	box.add_child(close_button)


func _add_icon_button_row(parent: VBoxContainer, button: Button, texture_path: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(52, 52)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(texture_path):
		icon.texture = load(texture_path) as Texture2D
	row.add_child(icon)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(button)
	parent.add_child(row)


func _add_inventory_slot(grid: GridContainer, title: String, value: String, texture_path: String, active: bool = false) -> void:
	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(198, 68)
	var card_style := StyleBoxFlat.new()
	card_style.bg_color = Color(0.018, 0.065, 0.11, 0.98)
	card_style.border_color = Color(0.10, 0.48, 0.67, 0.9) if active else Color(0.12, 0.25, 0.36, 0.95)
	card_style.set_border_width_all(1)
	card_style.set_corner_radius_all(8)
	card_style.content_margin_left = 7.0
	card_style.content_margin_right = 7.0
	card_style.content_margin_top = 5.0
	card_style.content_margin_bottom = 5.0
	card.add_theme_stylebox_override("panel", card_style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	card.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(48, 48)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(texture_path):
		icon.texture = load(texture_path) as Texture2D
	row.add_child(icon)
	var labels := VBoxContainer.new()
	labels.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	labels.add_theme_constant_override("separation", 2)
	row.add_child(labels)
	var name_label := _make_label(title, 10, Color(0.75, 0.88, 0.97, 1.0))
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	labels.add_child(name_label)
	var value_color := Color(0.40, 1.0, 0.74, 1.0) if active else Color(0.65, 0.76, 0.86, 1.0)
	labels.add_child(_make_label(value, 12, value_color))
	grid.add_child(card)


func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if dialogue_frame.visible and dialogue_label.visible_characters >= 0 and dialogue_label.visible_characters < dialogue_label.text.length():
		dialogue_skip_requested = true
		dialogue_label.visible_characters = -1
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if code_panel_open and event.is_action_pressed("ui_cancel"):
		_close_code_panel()
		get_viewport().set_input_as_handled()
		return
	if event.is_action_pressed("open_inventory") and not (event is InputEventKey and event.echo):
		_toggle_inventory_panel()
		get_viewport().set_input_as_handled()


func _is_modal_open() -> bool:
	return code_panel.visible or dialogue_frame.visible or game_over_panel.visible or inventory_panel.visible or (result_overlay != null and result_overlay.visible)


func _toggle_objective_panel() -> void:
	if code_panel.visible or dialogue_frame.visible or game_over_panel.visible or inventory_panel.visible or (result_overlay != null and result_overlay.visible):
		return
	objective_panel.visible = not objective_panel.visible
	_set_prompt_visible(not objective_panel.visible and not dialogue_frame.visible and not code_panel.visible and not inventory_panel.visible and not prompt_label.text.is_empty())
	_refresh_player_controls()
	if objective_panel.visible:
		objective_close_button.grab_focus()


func _close_objective_panel() -> void:
	objective_panel.hide()
	_set_prompt_visible(not dialogue_frame.visible and not code_panel.visible and not inventory_panel.visible and not prompt_label.text.is_empty())
	_refresh_player_controls()
	objective_button.grab_focus()


func _toggle_inventory_panel() -> void:
	if code_panel.visible or dialogue_frame.visible or game_over_panel.visible or (result_overlay != null and result_overlay.visible):
		return
	inventory_open = not inventory_open
	inventory_panel.visible = inventory_open
	if inventory_open:
		objective_panel.hide()
		prompt_panel.hide()
		_refresh_inventory_panel()
	else:
		_set_prompt_visible(not dialogue_frame.visible and not code_panel.visible and not objective_panel.visible and not prompt_label.text.is_empty())
	_refresh_player_controls()


func _close_inventory_panel() -> void:
	inventory_open = false
	inventory_panel.hide()
	_set_prompt_visible(not dialogue_frame.visible and not code_panel.visible and not objective_panel.visible and not prompt_label.text.is_empty())
	_refresh_player_controls()


func _refresh_player_controls() -> void:
	var modal_visible := code_panel.visible or dialogue_frame.visible or objective_panel.visible or game_over_panel.visible or inventory_panel.visible or (result_overlay != null and result_overlay.visible)
	player.set_controls_enabled(not modal_visible)


func set_objective(message: String) -> void:
	current_objective = message
	objective_text.text = current_objective


func _on_prompt_changed(text: String) -> void:
	if prompt_label.text != text:
		prompt_label.text = text
	_set_prompt_visible(not dialogue_frame.visible and not code_panel.visible and not inventory_panel.visible and not objective_panel.visible and not text.is_empty())


func update_lives(amount: int) -> void:
	var safe_amount := clampi(amount, 0, 3)
	lives_label.text = "LIVES   " + "♥ ".repeat(safe_amount) + "♡ ".repeat(3 - safe_amount)


func update_items() -> void:
	if player.has_access_card:
		item_label.text = "ACQUIRED"
		item_label.add_theme_color_override("font_color", Color(0.40, 1.0, 0.69, 1.0))
		card_icon.add_theme_color_override("font_color", Color(0.40, 1.0, 0.69, 1.0))
		card_icon.text = "ID"
		$CanvasLayer/HUD/AccessCardPanel.show()
	else:
		item_label.text = "NOT FOUND"
		item_label.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0, 1.0))
		card_icon.add_theme_color_override("font_color", Color(0.25, 0.91, 1.0, 1.0))
		card_icon.text = "ID"
		$CanvasLayer/HUD/AccessCardPanel.hide()


func _on_game_state_changed() -> void:
	update_hud()
	_refresh_stage1_interaction_prompts()


func _refresh_stage1_interaction_prompts() -> void:
	if not is_instance_valid(player) or not is_instance_valid(world_objects):
		return
	var code_door := world_objects.get_node_or_null("CodeDoor") as Area2D
	if code_door != null:
		if code_door_unlocked:
			code_door.set("prompt_text", "Service hatch is already unlocked")
		elif player.knows_door_code:
			code_door.set("prompt_text", "Enter the 4-digit code from the Maintenance Note")
		else:
			code_door.set("prompt_text", "Read the Maintenance Note first to find the 4-digit code")
	var exit_door := world_objects.get_node_or_null("ExitDoor") as Area2D
	if exit_door != null:
		if not player.has_access_card:
			exit_door.set("prompt_text", "Access Card required — take it from the central workstation")
		elif not code_door_unlocked:
			exit_door.set("prompt_text", "Unlock the lower-right service hatch before leaving")
		elif not GameState.has_item("copper_wire", 2) or not GameState.has_item("alloy_parts", 2):
			exit_door.set("prompt_text", "Collect at least 2 Copper Wire and 2 Alloy Parts before leaving")
		else:
			exit_door.set("prompt_text", "Open the upper security door and enter the Generator Complex")


func update_hud() -> void:
	if is_instance_valid(score_label):
		score_label.text = "SCORE  %04d" % GameState.score
	if is_instance_valid(energy_label):
		energy_label.text = "ENERGY  %d/%d" % [GameState.energy, GameState.MAX_ENERGY]
	if is_instance_valid(energy_bar):
		energy_bar.value = GameState.energy
	if is_instance_valid(inventory_panel) and inventory_panel.visible:
		_refresh_inventory_panel()


func _refresh_inventory_panel() -> void:
	if not is_instance_valid(inventory_summary_label) or not is_instance_valid(inventory_grid):
		return
	for child in inventory_grid.get_children():
		inventory_grid.remove_child(child)
		child.queue_free()
	_add_inventory_slot(inventory_grid, "COPPER WIRE", "x %d" % int(GameState.inventory.get("copper_wire", 0)), "res://assets/items/copper_wire.png", GameState.has_item("copper_wire"))
	_add_inventory_slot(inventory_grid, "ALLOY PARTS", "x %d" % int(GameState.inventory.get("alloy_parts", 0)), "res://assets/items/alloy_parts.png", GameState.has_item("alloy_parts"))
	_add_inventory_slot(inventory_grid, "STATIC PATCH", "x %d" % int(GameState.inventory.get("static_patch", 0)), "res://assets/items/static_patch.png", GameState.has_item("static_patch"))
	_add_inventory_slot(inventory_grid, "ENERGY CELL", "x %d" % int(GameState.inventory.get("energy_cell", 0)), "res://assets/items/energy_cell.png", GameState.has_item("energy_cell"))
	_add_inventory_slot(inventory_grid, "MEDKIT", "x %d" % int(GameState.inventory.get("medkit", 0)), "res://assets/items/medkit.png", GameState.has_item("medkit"))
	_add_inventory_slot(inventory_grid, "ACCESS CARD", "ACQUIRED" if player.has_access_card else "NOT FOUND", "res://assets/objects/access_card.png", player.has_access_card)
	_add_inventory_slot(inventory_grid, "COMPATIBLE FUSE", "x %d" % int(GameState.inventory.get("compatible_fuse", 0)), "res://assets/items/fuse_compatible.png", GameState.has_item("compatible_fuse"))
	_add_inventory_slot(inventory_grid, "INSULATION GLOVES", "READY" if GameState.has_tool("insulation_gloves") else "NOT CRAFTED", "res://assets/items/insulation_gloves.png", GameState.has_tool("insulation_gloves"))
	_add_inventory_slot(inventory_grid, "DIAGNOSTIC SCANNER", "READY" if GameState.has_tool("diagnostic_scanner") else "NOT CRAFTED", "res://assets/items/diagnostic_scanner.png", GameState.has_tool("diagnostic_scanner"))
	inventory_summary_label.text = "LIVES: %d/3    ENERGY: %d/%d    ACCESS CARD: %s" % [GameState.lives, GameState.energy, GameState.MAX_ENERGY, "READY" if player.has_access_card else "REQUIRED"]
	energy_cell_button.disabled = not GameState.has_item("energy_cell") or GameState.energy >= GameState.MAX_ENERGY
	medkit_use_button.disabled = not GameState.has_item("medkit") or GameState.lives >= GameState.MAX_LIVES


func _on_use_energy_cell_pressed() -> void:
	if GameState.use_energy_cell():
		AudioManager.play_sfx("pickup")
		_show_toast("ENERGY CELL USED  |  +50 ENERGY")
	update_hud()


func _on_use_medkit_pressed() -> void:
	if GameState.use_medkit():
		AudioManager.play_sfx("craft")
		player.lives = GameState.lives
		update_lives(GameState.lives)
		_show_toast("MEDKIT USED  |  +1 LIFE")
	else:
		_show_toast("MEDKIT UNAVAILABLE")
	update_hud()


func _show_toast(message: String) -> void:
	prompt_label.text = message
	prompt_key_panel.hide()
	_set_prompt_visible(true)
	var token := dialogue_token
	await get_tree().create_timer(1.65).timeout
	if token != dialogue_token or dialogue_frame.visible:
		return
	if is_instance_valid(player.current_target):
		var action_text := str(player.current_target.get("prompt_text")).strip_edges()
		while action_text.begins_with("[E]"):
			action_text = action_text.trim_prefix("[E]").strip_edges()
		prompt_label.text = action_text
		prompt_key_panel.show()
		_set_prompt_visible(not action_text.is_empty())
	else:
		prompt_label.text = ""
		_set_prompt_visible(false)


# Dialogue box uses the existing slim frame and typewriter effect.


func _apply_dialogue_speaker_style(speaker: String) -> void:
	var is_dylan := speaker.to_upper().contains("DYLAN")
	if is_dylan:
		dialogue_frame.texture = load("res://assets/ui/dialogue_dylan.png") as Texture2D
		dialogue_frame.offset_left = -560.0
		dialogue_frame.offset_top = -291.0
		dialogue_frame.offset_right = 560.0
		dialogue_frame.offset_bottom = -12.0
		speaker_label.offset_left = 310.0
		speaker_label.offset_top = 32.0
		speaker_label.offset_right = 760.0
		speaker_label.offset_bottom = 68.0
		dialogue_label.offset_left = 300.0
		dialogue_label.offset_top = 91.0
		dialogue_label.offset_right = 1030.0
		dialogue_label.offset_bottom = 250.0
		dialogue_label.add_theme_font_size_override("font_size", 15)
	else:
		dialogue_frame.texture = load("res://assets/ui/dialogue_slim.png") as Texture2D
		dialogue_frame.offset_left = -510.0
		dialogue_frame.offset_top = -220.0
		dialogue_frame.offset_right = 510.0
		dialogue_frame.offset_bottom = 21.0
		speaker_label.offset_left = 146.0
		speaker_label.offset_top = 46.0
		speaker_label.offset_right = 590.0
		speaker_label.offset_bottom = 78.0
		dialogue_label.offset_left = 93.0
		dialogue_label.offset_top = 97.0
		dialogue_label.offset_right = 909.0
		dialogue_label.offset_bottom = 181.0
		dialogue_label.add_theme_font_size_override("font_size", 16)


func show_dialogue(speaker: String, message: String) -> void:
	dialogue_token += 1
	dialogue_skip_requested = false
	var this_token := dialogue_token
	speaker_label.text = speaker
	_apply_dialogue_speaker_style(speaker)
	dialogue_label.text = message
	dialogue_label.visible_characters = 0
	dialogue_frame.modulate.a = 0.0
	dialogue_frame.show()
	prompt_panel.hide()
	_refresh_player_controls()
	_run_dialogue(this_token)


func _run_dialogue(this_token: int) -> void:
	var fade_in := create_tween()
	fade_in.tween_property(dialogue_frame, "modulate:a", 1.0, dialogue_fade_duration)
	await fade_in.finished

	var character_count := dialogue_label.text.length()
	for i in range(character_count):
		if this_token != dialogue_token or not is_inside_tree():
			return
		if dialogue_skip_requested:
			dialogue_label.visible_characters = -1
			break
		dialogue_label.visible_characters = i + 1
		if i % 3 == 0 and not dialogue_label.text.substr(i, 1).strip_edges().is_empty():
			AudioManager.play_typing_tick()
		await get_tree().create_timer(dialogue_typewriter_speed).timeout
		if dialogue_skip_requested:
			dialogue_label.visible_characters = -1
			break

	if this_token != dialogue_token or not is_inside_tree():
		return
	dialogue_label.visible_characters = -1
	await get_tree().create_timer(dialogue_hold_after_typing).timeout
	if this_token != dialogue_token or not is_inside_tree():
		return

	var fade_out := create_tween()
	fade_out.tween_property(dialogue_frame, "modulate:a", 0.0, dialogue_fade_duration)
	await fade_out.finished
	if this_token == dialogue_token and is_inside_tree():
		dialogue_frame.hide()
		_set_prompt_visible(not code_panel.visible and not inventory_panel.visible and not objective_panel.visible and not prompt_label.text.is_empty())
		_refresh_player_controls()


func hide_dialogue() -> void:
	dialogue_token += 1
	dialogue_frame.hide()
	_set_prompt_visible(not code_panel.visible and not inventory_panel.visible and not objective_panel.visible and not prompt_label.text.is_empty())
	_refresh_player_controls()


func _on_player_interaction(area: Area2D) -> void:
	if not is_instance_valid(area) or stage_completed:
		return

	if area.has_method("collect_item"):
		var collected_name: String = str(area.call("collect_item"))
		pickups_collected += 1
		AudioManager.play_sfx("pickup")
		GameState.add_score(10)
		update_hud()
		_show_toast("ITEM COLLECTED  |  " + collected_name.to_upper() + " +1")
		return

	var kind := int(area.get("kind"))
	match kind:
		0:
			show_dialogue("SHIP TERMINAL", "ARCHIVE PARTIALLY RESTORED. The maintenance note is on the lower-left storage crates. Its four-digit override opens the service hatch in the lower-right section. The Access Card is on the central workstation.")
			set_objective("Inspect the note on the lower-left storage crates. Enter the four-digit code at the lower-right service hatch, then take the Access Card from the central workstation.")
		1:
			if not player.knows_door_code:
				show_dialogue("SECURITY PANEL", "ACCESS LOCKED. This lower-right service hatch requires a four-digit maintenance override. Find and read the note on the lower-left storage crates first.")
			elif code_door_unlocked:
				show_dialogue("SECURITY PANEL", "OVERRIDE ACCEPTED. The lower-right service hatch is unlocked.")
			else:
				_open_code_panel()
		2:
			if not code_door_unlocked:
				show_dialogue("ACCESS CARD", "The workstation lock is still active. Enter the maintenance code at the lower-right service hatch first.")
			elif not player.has_access_card:
				player.has_access_card = true
				_refresh_stage1_interaction_prompts()
				AudioManager.play_sfx("pickup")
				GameState.add_score(25)
				area.hide()
				area.set_deferred("monitoring", false)
				update_items()
				set_objective("Access Card acquired. Collect any remaining Copper Wire, Alloy Parts, Static Patches and Energy Cell, then use the card on the upper security door to enter the Generator Complex. The tools will be crafted at the Supply Terminal in Stage 2.")
				show_dialogue("PROF. DYLAN", "Access Card secured. Gather any remaining supplies. We can craft Insulation Gloves and a Diagnostic Scanner at the Supply Terminal in the Generator Complex.")
			else:
				show_dialogue("PROF. DYLAN", "I already have the Access Card. I should check the rest of the Control Deck for supplies before leaving.")
		3:
			if not player.has_access_card:
				show_dialogue("SECURITY DOOR", "ACCESS CARD REQUIRED. Collect the Access Card from the central workstation first.")
			elif not code_door_unlocked:
				show_dialogue("SHIP AI", "The lower-right service hatch is still locked. Complete the maintenance override before leaving the Control Deck.")
			elif not GameState.has_item("copper_wire", 2) or not GameState.has_item("alloy_parts", 2):
				show_dialogue("SUPPLY CHECK", "Before leaving, collect at least 2 Copper Wire and 2 Alloy Parts. You will use them with supplies in the Storage Room to craft the Insulation Gloves and Diagnostic Scanner.")
			else:
				_complete_stage1()
		4:
			show_dialogue("PROF. DYLAN", "This storage locker is empty. Search the marked storage crates and work areas for useful repair materials.")
		5:
			if not player.knows_door_code:
				player.knows_door_code = true
				_refresh_stage1_interaction_prompts()
				GameState.add_score(25)
				area.hide()
				area.set_deferred("monitoring", false)
				set_objective("Maintenance Note found. Enter its four-digit override at the lower-right service hatch, then collect the Access Card and gather repair supplies.")
				show_dialogue("PROF. DYLAN", "The Maintenance Note contains the override. Use the four-digit code at the lower-right service hatch.")
			else:
				show_dialogue("PROF. DYLAN", "The override is written on the Maintenance Note. Use it at the lower-right service hatch.")


func _open_code_panel() -> void:
	code_panel_open = true
	code_hint.text = "TYPE THE 4-DIGIT CODE FROM THE NOTE  •  ENTER = SUBMIT  •  ESC = CANCEL"
	code_input.text = ""
	code_panel.show()
	_refresh_player_controls()
	code_input.grab_focus()
	hide_dialogue()


func _close_code_panel() -> void:
	code_panel_open = false
	code_panel.hide()
	_set_prompt_visible(not dialogue_frame.visible and not inventory_panel.visible and not objective_panel.visible and not prompt_label.text.is_empty())
	_refresh_player_controls()


func _on_code_text_submitted(_submitted_text: String) -> void:
	_on_submit_code_pressed()


func _on_submit_code_pressed() -> void:
	if not player.knows_door_code:
		code_hint.text = "Find and read the maintenance note first."
		return

	if code_input.text.strip_edges() == DOOR_CODE:
		code_door_unlocked = true
		_refresh_stage1_interaction_prompts()
		GameState.add_score(25)
		code_door_collision.set_deferred("disabled", true)
		if ResourceLoader.exists(OPEN_DOOR_BACKGROUND_PATH):
			background_sprite.texture = load(OPEN_DOOR_BACKGROUND_PATH) as Texture2D
		AudioManager.play_sfx("code_correct")
		AudioManager.play_sfx("door_open")
		access_card.show()
		access_card.set_deferred("monitoring", true)
		code_hint.text = "CODE ACCEPTED. The service hatch is unlocked."
		set_objective("Service hatch unlocked. The door visual has changed to the open state. Collect the Access Card from the central workstation, gather supplies, and use the Access Card on the upper security door.")
		_close_code_panel()
		show_dialogue("SECURITY PANEL", "CODE ACCEPTED. The service hatch is open. The Control Deck background has updated to show the open doorway. Collect the Access Card from the central workstation and proceed to the upper security door.")
	else:
		code_input.text = ""
		_close_code_panel()
		AudioManager.play_sfx("code_wrong")
		player.take_damage()
		if player.lives > 0:
			show_dialogue("SECURITY PANEL", "INCORRECT CODE. The keypad rejects the entry and releases a short electrical surge. One life is lost. Recheck the maintenance note before trying again.")


func _on_lives_changed(value: int) -> void:
	update_lives(value)
	update_hud()


func _on_player_died() -> void:
	prompt_panel.hide()
	code_panel.hide()
	objective_panel.hide()
	inventory_panel.hide()
	hide_dialogue()
	game_over_panel.show()
	_refresh_player_controls()


func _on_restart_pressed() -> void:
	GameState.reset_campaign()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _complete_stage1() -> void:
	if stage_completed:
		return
	stage_completed = true
	prompt_panel.hide()
	GameState.unlocked_stages["stage2"] = true
	player.set_controls_enabled(false)
	objective_panel.hide()
	inventory_panel.hide()
	hide_dialogue()
	var elapsed := GameState.get_elapsed_seconds()
	var result := GameState.calculate_stage_result(TOTAL_PICKUPS, pickups_collected, elapsed)
	_build_result_panel(result)


func _build_result_panel(result: Dictionary) -> void:
	var hud: Control = $CanvasLayer/HUD
	result_overlay = Control.new()
	result_overlay.name = "StageResultOverlay"
	result_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	result_overlay.z_index = 130
	hud.add_child(result_overlay)
	var dimmer := ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.002, 0.008, 0.02, 0.82)
	result_overlay.add_child(dimmer)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.offset_left = -270.0
	panel.offset_top = -235.0
	panel.offset_right = 270.0
	panel.offset_bottom = 235.0
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	result_overlay.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	box.add_child(_make_label("STAGE 01 COMPLETE", 21, Color(0.3, 0.9, 1.0, 1.0)))
	box.add_child(_make_label("RANK  " + str(result["rank"]), 30, Color(1.0, 0.82, 0.32, 1.0)))
	box.add_child(_make_label("MISSION COMPLETE                 +%d" % int(result["mission"]), 12))
	box.add_child(_make_label("SURVIVAL BONUS                    +%d" % int(result["survival"]), 12))
	box.add_child(_make_label("TIME BONUS                        +%d" % int(result["time"]), 12))
	box.add_child(_make_label("EXPLORATION BONUS                 +%d" % int(result["exploration"]), 12))
	box.add_child(_make_label("PICKUPS: %d / %d    |    TIME: %02d:%02d" % [int(result["pickups"]), int(result["total_pickups"]), int(float(result["elapsed"]) / 60.0), int(fmod(float(result["elapsed"]), 60.0))], 11, Color(0.65, 0.81, 0.92, 1.0)))
	box.add_child(_make_label("TOTAL SCORE   %04d / 1000" % int(result["total"]), 19, Color(0.4, 1.0, 0.72, 1.0)))
	var continue_button := Button.new()
	continue_button.text = "CONTINUE TO STAGE 02"
	_style_button(continue_button, 13)
	continue_button.pressed.connect(_on_continue_stage2_pressed)
	box.add_child(continue_button)


func _on_continue_stage2_pressed() -> void:
	var change_result := get_tree().change_scene_to_file(STAGE2_PATH)
	if change_result != OK:
		push_error("Could not open Stage2.tscn. Error: " + str(change_result))
