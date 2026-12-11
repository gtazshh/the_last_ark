extends Node2D

const STAGE3_PATH: String = "res://scenes/Stage3.tscn"
const ITEM_PICKUP_PATH: String = "res://scenes/ItemPickup.tscn"
const SCAN_ENERGY_COST: int = 20
const REQUIRED_FUSES: int = 4
const TOTAL_FUSE_CANDIDATES: int = 6
const TOTAL_STAGE2_PICKUPS: int = 7

@onready var player: Variant = $Player
@onready var world_objects: Node2D = $WorldObjects
@onready var blocker_shape: CollisionShape2D = $WorldBounds/ElectricHazardBlocker/CollisionShape2D
@onready var electric_hazard: Area2D = $WorldObjects/ElectricHazard

var ui_font: Font
var hazard_isolated: bool = false
var generator_repaired: bool = false
var scanned_fuses: Dictionary = {}
var compatible_fuses_found: int = 0
var installed_fuses: int = 0
var installed_socket_ids: Dictionary = {}
var pickups_collected: int = 0

var lives_label: Label
var score_label: Label
var energy_label: Label
var energy_bar: ProgressBar
var objective_button: Button
var inventory_button: Button
var prompt_panel: PanelContainer
var prompt_label: Label
var prompt_key_panel: PanelContainer
var pickup_toast_token: int = 0
var objective_panel: PanelContainer
var inventory_panel: PanelContainer
var inventory_summary: Label
var inventory_grid: GridContainer
var scan_result_panel: PanelContainer
var scan_result_icon: TextureRect
var scan_result_label: Label
var scan_result_token: int = 0
var energy_cell_button: Button
var medkit_button: Button
var supply_panel: PanelContainer
var supply_summary: Label
var supply_materials_row: HBoxContainer
var exchange_energy_button: Button
var supply_medkit_button: Button
var craft_power_button: Button
var craft_scanner_button: Button
var supply_feedback: Label
var dialogue_panel: TextureRect
var speaker_label: Label
var dialogue_label: Label
var dialogue_restart_button: Button
var dialogue_token: int = 0
var dialogue_skip_requested: bool = false
var dialogue_persistent: bool = false
@export_range(0.005, 0.12, 0.005) var dialogue_typewriter_speed: float = 0.018
@export_range(0.5, 8.0, 0.25) var dialogue_hold_after_typing: float = 2.0
@export_range(0.1, 1.0, 0.05) var dialogue_fade_duration: float = 0.22
@export_group("Dialogue Layout — Dylan portrait")
@export var dylan_frame_offsets: Vector4 = Vector4(-560.0, -291.0, 560.0, -12.0)
@export var dylan_speaker_offsets: Vector4 = Vector4(310.0, 32.0, 760.0, 68.0)
@export var dylan_text_offsets: Vector4 = Vector4(300.0, 91.0, 1030.0, 250.0)
@export_group("Dialogue Layout — Standard frame")
@export var standard_frame_offsets: Vector4 = Vector4(-510.0, -220.0, 510.0, 21.0)
@export var standard_speaker_offsets: Vector4 = Vector4(146.0, 46.0, 590.0, 78.0)
@export var standard_text_offsets: Vector4 = Vector4(93.0, 97.0, 909.0, 181.0)

var success_panel: PanelContainer
var modal_open: bool = false


func _ready() -> void:
	# Stage 2 opening briefing is delivered by Ship AI, matching the stage dialogue style.
	$CanvasLayer.visible = true
	$CanvasLayer/HUD.visible = true
	GameState.start_stage("stage2")
	AudioManager.play_music("stage2")
	player.lives = GameState.lives
	player.interaction_requested.connect(_on_player_interaction)
	player.prompt_changed.connect(_on_prompt_changed)
	player.lives_changed.connect(_on_lives_changed)
	player.died.connect(_on_player_died)
	_spawn_stage2_pickups()
	_build_ui()
	_add_world_labels()
	GameState.state_changed.connect(_update_hud)
	_update_hud()
	_update_status()
	show_dialogue(
		"SHIP AI",
		"Generator offline. Use the upper passage to reach the Storage Room. Craft Insulation Gloves and a Scanner. Disable the west-wing hazard, scan all six Fuses, and install the four compatible ones."
	)


func _add_world_labels() -> void:
	_add_world_label("STORAGE ROOM", Vector2(55, 65), 18)
	_add_world_label("CONTROL ROOM", Vector2(55, 720), 18)
	_add_world_label("MAIN GENERATOR ROOM", Vector2(1450, 65), 18)
	_add_world_label("SUPPLY TERMINAL", Vector2(305, 250), 13, Color(0.35, 1.0, 0.88, 1.0))


func _add_world_label(text_value: String, label_position: Vector2, font_size: int, color: Color = Color(0.72, 0.9, 1.0, 1.0)) -> void:
	var label := Label.new()
	label.text = text_value
	label.position = label_position
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.01, 0.03, 1.0))
	label.add_theme_constant_override("shadow_offset_x", 2)
	label.add_theme_constant_override("shadow_offset_y", 2)
	if ui_font != null:
		label.add_theme_font_override("font", ui_font)
	world_objects.add_child(label)


func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.012, 0.035, 0.075, 0.98)
	style.border_color = Color(0.12, 0.72, 0.92, 0.96)
	style.set_border_width_all(2)
	style.set_corner_radius_all(13)
	style.content_margin_left = 15.0
	style.content_margin_right = 15.0
	style.content_margin_top = 11.0
	style.content_margin_bottom = 11.0
	return style


func _make_label(text_value: String, size: int = 14, color: Color = Color(0.9, 0.96, 1.0, 1.0)) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.01, 0.025, 1.0))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if ui_font != null:
		label.add_theme_font_override("font", ui_font)
	return label


func _style_button(button: Button, size: int = 12) -> void:
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0, 1.0))
	if not button.pressed.is_connected(_play_ui_click):
		button.pressed.connect(_play_ui_click)
	button.add_theme_color_override("font_hover_color", Color.WHITE)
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
	button.add_theme_stylebox_override("hover", hover)
	var disabled_style := normal.duplicate() as StyleBoxFlat
	disabled_style.bg_color = Color(0.035, 0.055, 0.08, 1.0)
	disabled_style.border_color = Color(0.22, 0.3, 0.38, 1.0)
	button.add_theme_stylebox_override("disabled", disabled_style)


func _build_ui() -> void:
	var font_path := "res://assets/fonts/SpaceMono-Regular.ttf"
	if ResourceLoader.exists(font_path):
		ui_font = load(font_path) as Font
	var hud: Control = $CanvasLayer/HUD

	var top_left := PanelContainer.new()
	top_left.set_anchors_preset(Control.PRESET_TOP_LEFT)
	top_left.offset_left = 16.0
	top_left.offset_top = 14.0
	top_left.offset_right = 230.0
	top_left.offset_bottom = 73.0
	top_left.add_theme_stylebox_override("panel", _make_panel_style())
	hud.add_child(top_left)
	lives_label = _make_label("LIVES  ♥ ♥ ♥", 16, Color(1.0, 0.48, 0.56, 1.0))
	top_left.add_child(lives_label)

	objective_button = Button.new()
	objective_button.text = "MISSION: CRAFT TOOLS  →  DISABLE HAZARD  →  SCAN 6 FUSES  →  INSTALL 4"
	objective_button.add_theme_font_size_override("font_size", 10)
	objective_button.focus_mode = Control.FOCUS_NONE
	objective_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_button.anchor_left = 0.5
	objective_button.anchor_right = 0.5
	objective_button.offset_left = -210.0
	objective_button.offset_right = 210.0
	objective_button.offset_top = 14.0
	objective_button.offset_bottom = 73.0
	_style_button(objective_button, 9)
	hud.add_child(objective_button)

	var stats_panel := PanelContainer.new()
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
	score_label = _make_label("SCORE  0000", 13, Color(1.0, 0.83, 0.37, 1.0))
	stats_box.add_child(score_label)
	var energy_row := HBoxContainer.new()
	stats_box.add_child(energy_row)
	energy_label = _make_label("ENERGY  100/100", 11, Color(0.45, 0.86, 1.0, 1.0))
	energy_label.custom_minimum_size = Vector2(128, 0)
	energy_row.add_child(energy_label)
	energy_bar = ProgressBar.new()
	energy_bar.min_value = 0
	energy_bar.max_value = GameState.MAX_ENERGY
	energy_bar.show_percentage = false
	energy_bar.custom_minimum_size = Vector2(145, 12)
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
	inventory_button.offset_bottom = 136.0
	_style_button(inventory_button, 12)
	inventory_button.pressed.connect(_toggle_inventory)
	hud.add_child(inventory_button)

	prompt_panel = PanelContainer.new()
	prompt_panel.anchor_left = 0.5
	prompt_panel.anchor_right = 0.5
	prompt_panel.anchor_top = 1.0
	prompt_panel.anchor_bottom = 1.0
	prompt_panel.offset_left = -370.0
	prompt_panel.offset_right = 370.0
	prompt_panel.offset_top = -94.0
	prompt_panel.offset_bottom = -22.0
	prompt_panel.z_index = 60
	prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_panel.add_theme_stylebox_override("panel", _interaction_prompt_style())
	prompt_panel.hide()
	hud.add_child(prompt_panel)
	var prompt_row := HBoxContainer.new()
	prompt_row.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_row.add_theme_constant_override("separation", 12)
	prompt_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_panel.add_child(prompt_row)
	prompt_key_panel = PanelContainer.new()
	prompt_key_panel.custom_minimum_size = Vector2(46, 44)
	var key_style := StyleBoxFlat.new()
	key_style.bg_color = Color(0.025, 0.30, 0.45, 1.0)
	key_style.border_color = Color(0.40, 0.91, 1.0, 1.0)
	key_style.set_border_width_all(1)
	key_style.set_corner_radius_all(7)
	prompt_key_panel.add_theme_stylebox_override("panel", key_style)
	prompt_row.add_child(prompt_key_panel)
	var key_label := _make_label("E", 17, Color(0.96, 1.0, 1.0, 1.0))
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_key_panel.add_child(key_label)
	prompt_label = _make_label("", 14, Color(0.96, 0.99, 1.0, 1.0))
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prompt_label.custom_minimum_size = Vector2(0, 46)
	prompt_row.add_child(prompt_label)

	_build_dialogue_panel(hud)
	_build_inventory_panel(hud)
	_build_objective_panel(hud)
	_build_supply_panel(hud)
	_build_scan_result_panel(hud)


func _interaction_prompt_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.006, 0.025, 0.055, 0.96)
	style.border_color = Color(0.12, 0.78, 0.98, 0.98)
	style.set_border_width_all(2)
	style.set_corner_radius_all(12)
	style.shadow_color = Color(0.0, 0.55, 0.95, 0.30)
	style.shadow_size = 12
	style.shadow_offset = Vector2(0, 3)
	style.content_margin_left = 14.0
	style.content_margin_right = 14.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func _set_prompt_visible(should_show: bool) -> void:
	if should_show:
		if not prompt_panel.visible:
			prompt_panel.show()
			prompt_panel.modulate.a = 0.0
			var tween := create_tween()
			tween.tween_property(prompt_panel, "modulate:a", 1.0, 0.14)
	else:
		prompt_panel.hide()


func _show_pickup_toast(item_name: String) -> void:
	pickup_toast_token += 1
	var token := pickup_toast_token
	prompt_key_panel.hide()
	prompt_label.text = "ITEM COLLECTED  |  %s +1" % item_name.to_upper()
	_set_prompt_visible(true)
	await get_tree().create_timer(1.65).timeout
	if token != pickup_toast_token or not is_inside_tree():
		return
	var current_area := player.current_target as Area2D
	if is_instance_valid(current_area):
		var action_text := str(current_area.get("prompt_text")).strip_edges()
		while action_text.begins_with("[E]"):
			action_text = action_text.trim_prefix("[E]").strip_edges()
		prompt_label.text = action_text
		prompt_key_panel.show()
		_set_prompt_visible(not dialogue_panel.visible and not inventory_panel.visible and not supply_panel.visible and not objective_panel.visible and not action_text.is_empty())
	else:
		prompt_label.text = ""
		_set_prompt_visible(false)


func _play_ui_click() -> void:
	AudioManager.play_sfx("ui_click")


func _progress_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.set_corner_radius_all(5)
	return style


func _build_dialogue_panel(hud: Control) -> void:
	dialogue_panel = TextureRect.new()
	dialogue_panel.name = "DialogueFrame"
	dialogue_panel.anchor_left = 0.5
	dialogue_panel.anchor_right = 0.5
	dialogue_panel.anchor_top = 1.0
	dialogue_panel.anchor_bottom = 1.0
	dialogue_panel.offset_left = -510.0
	dialogue_panel.offset_top = -220.0
	dialogue_panel.offset_right = 510.0
	dialogue_panel.offset_bottom = 21.0
	dialogue_panel.z_index = 20
	dialogue_panel.mouse_filter = Control.MOUSE_FILTER_PASS
	dialogue_panel.texture = load("res://assets/ui/dialogue_slim.png") as Texture2D
	dialogue_panel.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	dialogue_panel.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dialogue_panel.hide()
	hud.add_child(dialogue_panel)

	speaker_label = Label.new()
	speaker_label.name = "SpeakerLabel"
	speaker_label.offset_left = 146.0
	speaker_label.offset_top = 46.0
	speaker_label.offset_right = 590.0
	speaker_label.offset_bottom = 78.0
	speaker_label.add_theme_color_override("font_color", Color(0.3, 0.95, 1.0, 1.0))
	speaker_label.add_theme_font_size_override("font_size", 17)
	speaker_label.text = "SHIP AI"
	speaker_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ui_font != null:
		speaker_label.add_theme_font_override("font", ui_font)
	dialogue_panel.add_child(speaker_label)

	dialogue_label = Label.new()
	dialogue_label.name = "DialogueLabel"
	dialogue_label.offset_left = 93.0
	dialogue_label.offset_top = 97.0
	dialogue_label.offset_right = 909.0
	dialogue_label.offset_bottom = 181.0
	dialogue_label.add_theme_color_override("font_color", Color(0.88, 0.94, 1.0, 1.0))
	dialogue_label.add_theme_font_size_override("font_size", 16)
	dialogue_label.text = "Dialogue..."
	dialogue_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dialogue_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ui_font != null:
		dialogue_label.add_theme_font_override("font", ui_font)
	dialogue_panel.add_child(dialogue_label)

	dialogue_restart_button = Button.new()
	dialogue_restart_button.name = "RestartButton"
	dialogue_restart_button.text = "RETURN TO MAIN MENU"
	dialogue_restart_button.anchor_left = 1.0
	dialogue_restart_button.anchor_right = 1.0
	dialogue_restart_button.offset_left = -265.0
	dialogue_restart_button.offset_top = 188.0
	dialogue_restart_button.offset_right = -48.0
	dialogue_restart_button.offset_bottom = 226.0
	_style_button(dialogue_restart_button, 10)
	dialogue_restart_button.pressed.connect(_on_dialogue_restart_pressed)
	dialogue_restart_button.hide()
	dialogue_panel.add_child(dialogue_restart_button)


func _build_inventory_panel(hud: Control) -> void:
	inventory_panel = PanelContainer.new()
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
	box.add_theme_constant_override("separation", 8)
	inventory_panel.add_child(box)
	box.add_child(_make_label("INVENTORY / MISSION SUPPLIES", 18, Color(0.35, 0.9, 1.0, 1.0)))
	box.add_child(_make_label("Items are carried between stages. Tools remain available after crafting.", 10, Color(0.62, 0.78, 0.9, 1.0)))
	inventory_grid = GridContainer.new()
	inventory_grid.columns = 3
	inventory_grid.add_theme_constant_override("h_separation", 7)
	inventory_grid.add_theme_constant_override("v_separation", 7)
	box.add_child(inventory_grid)
	inventory_summary = _make_label("", 10, Color(0.76, 0.9, 0.98, 1.0))
	box.add_child(inventory_summary)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	box.add_child(action_row)
	energy_cell_button = Button.new()
	energy_cell_button.text = "USE ENERGY CELL  (+50 ENERGY)"
	_style_button(energy_cell_button, 10)
	energy_cell_button.pressed.connect(_on_use_energy_cell)
	energy_cell_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(energy_cell_button)
	medkit_button = Button.new()
	medkit_button.text = "USE MEDKIT  (+1 LIFE)"
	_style_button(medkit_button, 10)
	medkit_button.pressed.connect(_on_use_medkit)
	medkit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(medkit_button)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	_style_button(close_button)
	close_button.pressed.connect(_close_inventory)
	box.add_child(close_button)


func _build_objective_panel(hud: Control) -> void:
	objective_panel = PanelContainer.new()
	objective_panel.set_anchors_preset(Control.PRESET_CENTER)
	objective_panel.offset_left = -330.0
	objective_panel.offset_top = -190.0
	objective_panel.offset_right = 330.0
	objective_panel.offset_bottom = 190.0
	objective_panel.add_theme_stylebox_override("panel", _make_panel_style())
	objective_panel.z_index = 100
	objective_panel.hide()
	hud.add_child(objective_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	objective_panel.add_child(box)
	box.add_child(_make_label("STAGE 02 / GENERATOR REPAIR", 18, Color(0.35, 0.9, 1.0, 1.0)))
	var objective_text := "1. Reach the Storage Room through the safe upper passage and use its Supply Terminal to craft both tools.\n2. Use the Insulation Gloves to disable the electric hazard blocking the west service passage, then reach the Control Room and service corridor.\n3. Collect supplies and use the Supply Terminal in the Storage Room.\n4. Scan all 6 Fuse candidates with the Diagnostic Scanner (20 Energy per scan).\n5. Identify 4 Compatible Fuses and avoid the 2 Incompatible Fuses.\n6. Install all 4 Compatible Fuses into the generator sockets."
	box.add_child(_make_label(objective_text, 12))
	var close_button := Button.new()
	close_button.text = "CLOSE"
	_style_button(close_button)
	close_button.pressed.connect(_close_objective)
	box.add_child(close_button)


func _build_supply_panel(hud: Control) -> void:
	supply_panel = PanelContainer.new()
	supply_panel.set_anchors_preset(Control.PRESET_CENTER)
	supply_panel.offset_left = -345.0
	supply_panel.offset_top = -275.0
	supply_panel.offset_right = 345.0
	supply_panel.offset_bottom = 275.0
	supply_panel.add_theme_stylebox_override("panel", _make_panel_style())
	supply_panel.z_index = 110
	supply_panel.hide()
	hud.add_child(supply_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 11)
	supply_panel.add_child(box)
	box.add_child(_make_label("SUPPLY TERMINAL / EXCHANGE", 19, Color(0.35, 0.9, 1.0, 1.0)))
	box.add_child(_make_label("CRAFT the two required mission tools here using the salvage from Stage 1 and this complex. You can also exchange spare materials for emergency supplies.", 11, Color(0.76, 0.88, 0.96, 1.0)))
	supply_summary = _make_label("MATERIALS AVAILABLE", 11, Color(0.76, 0.88, 0.96, 1.0))
	box.add_child(supply_summary)
	supply_materials_row = HBoxContainer.new()
	supply_materials_row.add_theme_constant_override("separation", 8)
	box.add_child(supply_materials_row)
	craft_power_button = Button.new()
	craft_power_button.text = "CRAFT INSULATION GLOVES  |  2 COPPER WIRE + 1 ALLOY PART"
	_style_button(craft_power_button, 11)
	craft_power_button.pressed.connect(_craft_insulation_gloves)
	_add_icon_button_row(box, craft_power_button, "res://assets/items/insulation_gloves.png")
	craft_scanner_button = Button.new()
	craft_scanner_button.text = "CRAFT DIAGNOSTIC SCANNER  |  1 COPPER WIRE + 2 ALLOY PARTS"
	_style_button(craft_scanner_button, 11)
	craft_scanner_button.pressed.connect(_craft_diagnostic_scanner)
	_add_icon_button_row(box, craft_scanner_button, "res://assets/items/diagnostic_scanner.png")

	exchange_energy_button = Button.new()
	exchange_energy_button.text = "EXCHANGE 2 COPPER WIRE + 2 ALLOY PARTS  →  1 ENERGY CELL"
	_style_button(exchange_energy_button, 11)
	exchange_energy_button.pressed.connect(_exchange_for_energy_cell)
	_add_icon_button_row(box, exchange_energy_button, "res://assets/items/energy_cell.png")
	supply_medkit_button = Button.new()
	supply_medkit_button.text = "EXCHANGE 1 STATIC PATCH  →  1 MEDKIT"
	_style_button(supply_medkit_button, 11)
	supply_medkit_button.pressed.connect(_exchange_for_medkit)
	_add_icon_button_row(box, supply_medkit_button, "res://assets/items/medkit.png")
	supply_feedback = _make_label("", 11, Color(0.44, 0.95, 0.76, 1.0))
	box.add_child(supply_feedback)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	_style_button(close_button)
	close_button.pressed.connect(_close_supply_terminal)
	box.add_child(close_button)


func _build_scan_result_panel(hud: Control) -> void:
	scan_result_panel = PanelContainer.new()
	scan_result_panel.anchor_left = 0.5
	scan_result_panel.anchor_right = 0.5
	scan_result_panel.offset_left = -250.0
	scan_result_panel.offset_right = 250.0
	scan_result_panel.offset_top = 88.0
	scan_result_panel.offset_bottom = 158.0
	scan_result_panel.add_theme_stylebox_override("panel", _make_panel_style())
	scan_result_panel.z_index = 115
	scan_result_panel.hide()
	hud.add_child(scan_result_panel)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	scan_result_panel.add_child(row)
	scan_result_icon = TextureRect.new()
	scan_result_icon.custom_minimum_size = Vector2(52, 52)
	scan_result_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	scan_result_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(scan_result_icon)
	scan_result_label = _make_label("FUSE SCAN RESULT", 11, Color(0.35, 0.9, 1.0, 1.0))
	scan_result_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scan_result_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	row.add_child(scan_result_label)


func _spawn_stage2_pickups() -> void:
	var pickup_scene := load(ITEM_PICKUP_PATH) as PackedScene
	if pickup_scene == null:
		push_error("ItemPickup.tscn could not be loaded for Stage 2.")
		return
	var pickups: Array[Dictionary] = [
		{"id": "copper_wire", "name": "Copper Wire", "position": Vector2(350, 530)},
		{"id": "copper_wire", "name": "Copper Wire", "position": Vector2(470, 1245)},
		{"id": "alloy_parts", "name": "Alloy Parts", "position": Vector2(560, 360)},
		{"id": "alloy_parts", "name": "Alloy Parts", "position": Vector2(2210, 755)},
		{"id": "static_patch", "name": "Static Patch", "position": Vector2(180, 880)},
		{"id": "energy_cell", "name": "Energy Cell", "position": Vector2(500, 545)},
		{"id": "energy_cell", "name": "Energy Cell", "position": Vector2(2320, 500)}
	]
	var texture_paths := {
		"copper_wire": "res://assets/items/copper_wire.png",
		"alloy_parts": "res://assets/items/alloy_parts.png",
		"static_patch": "res://assets/items/static_patch.png",
		"energy_cell": "res://assets/items/energy_cell.png"
	}
	for item in pickups:
		var pickup := pickup_scene.instantiate() as Area2D
		pickup.set("item_id", item["id"])
		pickup.set("display_name", item["name"])
		pickup.set("quantity", 1)
		pickup.set("texture_path", texture_paths[item["id"]])
		pickup.position = item["position"]
		world_objects.add_child(pickup)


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


func _refresh_inventory() -> void:
	if not is_instance_valid(inventory_grid):
		return
	for child in inventory_grid.get_children():
		inventory_grid.remove_child(child)
		child.queue_free()
	_add_inventory_slot(inventory_grid, "COPPER WIRE", "x %d" % int(GameState.inventory.get("copper_wire", 0)), "res://assets/items/copper_wire.png", GameState.has_item("copper_wire"))
	_add_inventory_slot(inventory_grid, "ALLOY PARTS", "x %d" % int(GameState.inventory.get("alloy_parts", 0)), "res://assets/items/alloy_parts.png", GameState.has_item("alloy_parts"))
	_add_inventory_slot(inventory_grid, "STATIC PATCH", "x %d" % int(GameState.inventory.get("static_patch", 0)), "res://assets/items/static_patch.png", GameState.has_item("static_patch"))
	_add_inventory_slot(inventory_grid, "ENERGY CELL", "x %d" % int(GameState.inventory.get("energy_cell", 0)), "res://assets/items/energy_cell.png", GameState.has_item("energy_cell"))
	_add_inventory_slot(inventory_grid, "MEDKIT", "x %d" % int(GameState.inventory.get("medkit", 0)), "res://assets/items/medkit.png", GameState.has_item("medkit"))
	_add_inventory_slot(inventory_grid, "COMPATIBLE FUSE", "x %d" % int(GameState.inventory.get("compatible_fuse", 0)), "res://assets/items/fuse_compatible.png", GameState.has_item("compatible_fuse"))
	_add_inventory_slot(inventory_grid, "INSULATION GLOVES", "READY" if GameState.has_tool("insulation_gloves") else "NOT CRAFTED", "res://assets/items/insulation_gloves.png", GameState.has_tool("insulation_gloves"))
	_add_inventory_slot(inventory_grid, "DIAGNOSTIC SCANNER", "READY" if GameState.has_tool("diagnostic_scanner") else "NOT CRAFTED", "res://assets/items/diagnostic_scanner.png", GameState.has_tool("diagnostic_scanner"))
	_add_inventory_slot(inventory_grid, "FUSES INSTALLED", "%d / %d" % [installed_fuses, REQUIRED_FUSES], "res://assets/items/fuse_compatible.png", installed_fuses == REQUIRED_FUSES)
	inventory_summary.text = "LIVES: %d/3    ENERGY: %d/%d    SCANNED: %d/6" % [GameState.lives, GameState.energy, GameState.MAX_ENERGY, scanned_fuses.size()]
	energy_cell_button.disabled = not GameState.has_item("energy_cell") or GameState.energy >= GameState.MAX_ENERGY
	medkit_button.disabled = not GameState.has_item("medkit") or GameState.lives >= GameState.MAX_LIVES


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
	labels.add_child(_make_label(value, 12, Color(0.40, 1.0, 0.74, 1.0) if active else Color(0.65, 0.76, 0.86, 1.0)))
	grid.add_child(card)


func _refresh_supply_panel() -> void:
	if not is_instance_valid(supply_panel):
		return
	supply_summary.text = "Select a recipe below. Required amounts are listed on each Craft / Exchange button."
	_refresh_supply_materials()
	exchange_energy_button.disabled = not GameState.has_item("copper_wire", 2) or not GameState.has_item("alloy_parts", 2)
	supply_medkit_button.disabled = not GameState.has_item("static_patch", 1)
	craft_power_button.disabled = GameState.has_tool("insulation_gloves") or not (GameState.has_item("copper_wire", 2) and GameState.has_item("alloy_parts", 1))
	craft_scanner_button.disabled = GameState.has_tool("diagnostic_scanner") or not (GameState.has_item("copper_wire", 1) and GameState.has_item("alloy_parts", 2))
	if GameState.has_tool("insulation_gloves") and GameState.has_tool("diagnostic_scanner"):
		supply_feedback.text = "Both mission tools are crafted. Use Insulation Gloves to disable the electric hazard, then scan the Fuse candidates."


func _refresh_supply_materials() -> void:
	if not is_instance_valid(supply_materials_row):
		return
	for child in supply_materials_row.get_children():
		supply_materials_row.remove_child(child)
		child.queue_free()
	_add_supply_material_chip("COPPER WIRE", int(GameState.inventory.get("copper_wire", 0)), "res://assets/items/copper_wire.png")
	_add_supply_material_chip("ALLOY PARTS", int(GameState.inventory.get("alloy_parts", 0)), "res://assets/items/alloy_parts.png")
	_add_supply_material_chip("STATIC PATCH", int(GameState.inventory.get("static_patch", 0)), "res://assets/items/static_patch.png")


func _add_supply_material_chip(title: String, amount: int, texture_path: String) -> void:
	var chip := PanelContainer.new()
	chip.custom_minimum_size = Vector2(180, 52)
	var chip_style := StyleBoxFlat.new()
	chip_style.bg_color = Color(0.018, 0.065, 0.11, 0.98)
	chip_style.border_color = Color(0.10, 0.48, 0.67, 0.9) if amount > 0 else Color(0.12, 0.25, 0.36, 0.95)
	chip_style.set_border_width_all(1)
	chip_style.set_corner_radius_all(7)
	chip.add_theme_stylebox_override("panel", chip_style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	chip.add_child(row)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(38, 38)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	if ResourceLoader.exists(texture_path):
		icon.texture = load(texture_path) as Texture2D
	row.add_child(icon)
	var text_box := VBoxContainer.new()
	text_box.add_theme_constant_override("separation", 1)
	text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(text_box)
	text_box.add_child(_make_label(title, 8, Color(0.72, 0.86, 0.95, 1.0)))
	text_box.add_child(_make_label("OWNED  x%d" % amount, 11, Color(0.40, 1.0, 0.74, 1.0) if amount > 0 else Color(0.65, 0.76, 0.86, 1.0)))
	supply_materials_row.add_child(chip)


func _toggle_inventory() -> void:
	if dialogue_panel.visible or supply_panel.visible or objective_panel.visible or (success_panel != null and success_panel.visible):
		return
	inventory_panel.visible = not inventory_panel.visible
	if inventory_panel.visible:
		objective_panel.hide()
		supply_panel.hide()
		prompt_panel.hide()
		_refresh_inventory()
	else:
		_set_prompt_visible(not dialogue_panel.visible and not inventory_panel.visible and not supply_panel.visible and not objective_panel.visible and not prompt_label.text.is_empty())
	_refresh_controls()


func _close_inventory() -> void:
	inventory_panel.hide()
	_set_prompt_visible(not dialogue_panel.visible and not inventory_panel.visible and not supply_panel.visible and not objective_panel.visible and not prompt_label.text.is_empty())
	_refresh_controls()


func _toggle_objective() -> void:
	if dialogue_panel.visible or inventory_panel.visible or supply_panel.visible or (success_panel != null and success_panel.visible):
		return
	objective_panel.visible = not objective_panel.visible
	if objective_panel.visible:
		prompt_panel.hide()
	else:
		_set_prompt_visible(not dialogue_panel.visible and not inventory_panel.visible and not supply_panel.visible and not objective_panel.visible and not prompt_label.text.is_empty())
	_refresh_controls()


func _close_objective() -> void:
	objective_panel.hide()
	_set_prompt_visible(not dialogue_panel.visible and not inventory_panel.visible and not supply_panel.visible and not objective_panel.visible and not prompt_label.text.is_empty())
	_refresh_controls()


func _open_supply_terminal() -> void:
	inventory_panel.hide()
	objective_panel.hide()
	dialogue_panel.hide()
	supply_feedback.text = ""
	prompt_panel.hide()
	supply_panel.show()
	_refresh_supply_panel()
	_refresh_controls()


func _close_supply_terminal() -> void:
	supply_panel.hide()
	_set_prompt_visible(not dialogue_panel.visible and not inventory_panel.visible and not supply_panel.visible and not objective_panel.visible and not prompt_label.text.is_empty())
	_refresh_controls()


func _refresh_controls() -> void:
	modal_open = dialogue_panel.visible or inventory_panel.visible or objective_panel.visible or supply_panel.visible or (success_panel != null and success_panel.visible)
	player.set_controls_enabled(not modal_open)


func _input(event: InputEvent) -> void:
	if not (event is InputEventMouseButton) or event.button_index != MOUSE_BUTTON_LEFT or not event.pressed:
		return
	if dialogue_panel.visible and dialogue_label.visible_characters >= 0 and dialogue_label.visible_characters < dialogue_label.text.length():
		dialogue_skip_requested = true
		dialogue_label.visible_characters = -1
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("open_inventory") and not (event is InputEventKey and event.echo):
		_toggle_inventory()
		get_viewport().set_input_as_handled()


func _update_hud() -> void:
	if is_instance_valid(lives_label):
		lives_label.text = "LIVES   " + "♥ ".repeat(clampi(GameState.lives, 0, 3)) + "♡ ".repeat(3 - clampi(GameState.lives, 0, 3))
	if is_instance_valid(score_label):
		score_label.text = "SCORE  %04d" % GameState.score
	if is_instance_valid(energy_label):
		energy_label.text = "ENERGY  %d/%d" % [GameState.energy, GameState.MAX_ENERGY]
	if is_instance_valid(energy_bar):
		energy_bar.value = GameState.energy
	if is_instance_valid(inventory_panel) and inventory_panel.visible:
		_refresh_inventory()
	if is_instance_valid(supply_panel) and supply_panel.visible:
		_refresh_supply_panel()
	_update_status()


func _update_status() -> void:
	# The old persistent progress panel has been removed. Keep state-aware
	# interaction instructions on the relevant Fuse sockets instead.
	_refresh_socket_prompts()


func _refresh_socket_prompts() -> void:
	for child in world_objects.get_children():
		if child is Area2D and str(child.name).begins_with("FuseSocket"):
			var socket_id := str(child.get("data_id"))
			if installed_socket_ids.has(socket_id):
				child.set("prompt_text", "Socket already installed")
			elif scanned_fuses.size() < TOTAL_FUSE_CANDIDATES:
				child.set("prompt_text", "Fuse socket empty — scan all 6 Fuse candidates first")
			elif not GameState.has_item("compatible_fuse"):
				child.set("prompt_text", "Fuse socket empty — no Compatible Fuse in Inventory")
			else:
				child.set("prompt_text", "Install 1 Compatible Fuse  •  %d available" % int(GameState.inventory.get("compatible_fuse", 0)))


func _show_scan_result(fuse_id: String, fuse_status: String) -> void:
	if not is_instance_valid(scan_result_panel):
		return
	scan_result_token += 1
	var token := scan_result_token
	var is_compatible := fuse_status == "compatible"
	var texture_path := "res://assets/items/fuse_compatible.png" if is_compatible else "res://assets/items/fuse_incompatible.png"
	scan_result_icon.texture = load(texture_path) as Texture2D
	scan_result_label.text = "FUSE %s  —  %s\n%s" % [fuse_id.trim_prefix("fuse_").to_upper(), "COMPATIBLE  |  +1 ADDED TO REPAIR INVENTORY" if is_compatible else "INCOMPATIBLE  |  CANNOT BE INSTALLED", "48V / 20A SPECIFICATION MATCH" if is_compatible else "RATING DOES NOT MATCH GENERATOR"]
	scan_result_label.add_theme_color_override("font_color", Color(0.38, 1.0, 0.72, 1.0) if is_compatible else Color(1.0, 0.48, 0.52, 1.0))
	scan_result_panel.show()
	var tween := create_tween()
	tween.tween_property(scan_result_panel, "scale", Vector2(1.04, 1.04), 0.10)
	tween.tween_property(scan_result_panel, "scale", Vector2.ONE, 0.14)
	await get_tree().create_timer(3.0).timeout
	if token == scan_result_token and is_instance_valid(scan_result_panel):
		scan_result_panel.hide()


func _on_prompt_changed(text_value: String) -> void:
	if prompt_label.text != text_value:
		prompt_label.text = text_value
	_set_prompt_visible(not dialogue_panel.visible and not inventory_panel.visible and not supply_panel.visible and not objective_panel.visible and not text_value.is_empty())




func _apply_dialogue_speaker_style(speaker: String) -> void:
	var is_dylan := speaker.to_upper().contains("DYLAN")
	if is_dylan:
		dialogue_panel.texture = load("res://assets/ui/dialogue_dylan.png") as Texture2D
		dialogue_panel.offset_left = dylan_frame_offsets[0]
		dialogue_panel.offset_top = dylan_frame_offsets[1]
		dialogue_panel.offset_right = dylan_frame_offsets[2]
		dialogue_panel.offset_bottom = dylan_frame_offsets[3]
		speaker_label.offset_left = dylan_speaker_offsets[0]
		speaker_label.offset_top = dylan_speaker_offsets[1]
		speaker_label.offset_right = dylan_speaker_offsets[2]
		speaker_label.offset_bottom = dylan_speaker_offsets[3]
		dialogue_label.offset_left = dylan_text_offsets[0]
		dialogue_label.offset_top = dylan_text_offsets[1]
		dialogue_label.offset_right = dylan_text_offsets[2]
		dialogue_label.offset_bottom = dylan_text_offsets[3]
		dialogue_label.add_theme_font_size_override("font_size", 15)
	else:
		dialogue_panel.texture = load("res://assets/ui/dialogue_slim.png") as Texture2D
		dialogue_panel.offset_left = standard_frame_offsets[0]
		dialogue_panel.offset_top = standard_frame_offsets[1]
		dialogue_panel.offset_right = standard_frame_offsets[2]
		dialogue_panel.offset_bottom = standard_frame_offsets[3]
		speaker_label.offset_left = standard_speaker_offsets[0]
		speaker_label.offset_top = standard_speaker_offsets[1]
		speaker_label.offset_right = standard_speaker_offsets[2]
		speaker_label.offset_bottom = standard_speaker_offsets[3]
		dialogue_label.offset_left = standard_text_offsets[0]
		dialogue_label.offset_top = standard_text_offsets[1]
		dialogue_label.offset_right = standard_text_offsets[2]
		dialogue_label.offset_bottom = standard_text_offsets[3]
		dialogue_label.add_theme_font_size_override("font_size", 16)


func show_dialogue(speaker: String, message: String) -> void:
	dialogue_token += 1
	dialogue_skip_requested = false
	dialogue_persistent = false
	dialogue_restart_button.hide()
	var this_token := dialogue_token
	inventory_panel.hide()
	objective_panel.hide()
	supply_panel.hide()
	_apply_dialogue_speaker_style(speaker)
	speaker_label.text = speaker
	dialogue_label.text = message
	dialogue_label.visible_characters = 0
	dialogue_panel.modulate.a = 0.0
	dialogue_panel.show()
	prompt_panel.hide()
	_refresh_controls()
	_run_dialogue_typewriter(this_token)


func _run_dialogue_typewriter(this_token: int) -> void:
	var fade_in := create_tween()
	fade_in.tween_property(dialogue_panel, "modulate:a", 1.0, dialogue_fade_duration)
	await fade_in.finished
	if this_token != dialogue_token or not is_inside_tree():
		return

	var character_count := dialogue_label.text.length()
	for index in range(character_count):
		if this_token != dialogue_token or not is_inside_tree() or not dialogue_panel.visible:
			return
		if dialogue_skip_requested:
			dialogue_label.visible_characters = -1
			break
		dialogue_label.visible_characters = index + 1
		if index % 3 == 0 and not dialogue_label.text.substr(index, 1).strip_edges().is_empty():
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
	if dialogue_persistent:
		return

	var fade_out := create_tween()
	fade_out.tween_property(dialogue_panel, "modulate:a", 0.0, dialogue_fade_duration)
	await fade_out.finished
	if this_token == dialogue_token and is_inside_tree():
		dialogue_panel.hide()
		_set_prompt_visible(not inventory_panel.visible and not supply_panel.visible and not objective_panel.visible and not prompt_label.text.is_empty())
		_refresh_controls()


func _close_dialogue() -> void:
	dialogue_token += 1
	dialogue_skip_requested = false
	dialogue_persistent = false
	dialogue_label.visible_characters = -1
	dialogue_panel.hide()
	dialogue_restart_button.hide()
	_set_prompt_visible(not inventory_panel.visible and not supply_panel.visible and not objective_panel.visible and not prompt_label.text.is_empty())
	_refresh_controls()


func _on_dialogue_restart_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	GameState.reset_campaign()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _on_player_interaction(area: Area2D) -> void:
	if not is_instance_valid(area) or generator_repaired:
		return
	if area.has_method("collect_item"):
		var collected_name: String = str(area.call("collect_item"))
		pickups_collected += 1
		AudioManager.play_sfx("pickup")
		GameState.add_score(10)
		_show_pickup_toast(collected_name)
		_update_status()
		return

	match int(area.get("kind")):
		0:
			show_dialogue("SHIP AI", "The generator needs four compatible Fuse units. Six Fuse candidates are distributed across the Storage Room, Control Room and Generator Room. Scan every candidate before installing the four correct units.")
		7:
			_use_insulation_gloves()
		8:
			_scan_fuse(area)
		9:
			_inspect_generator()
		10:
			_install_fuse(area)
		11:
			_open_supply_terminal()


func _use_insulation_gloves() -> void:
	if hazard_isolated:
		show_dialogue("SHIP AI", "The electric hazard is already disabled. The west wing is safe to access.")
		return
	if not GameState.has_tool("insulation_gloves"):
		show_dialogue("SHIP AI", "Insulation Gloves are required. Craft them at the Storage Room Supply Terminal, reached through the safe upper passage.")
		return

	# Validate every part of the gate before changing state. The physical blocker
	# and the animated damage Area2D are separate nodes and both must be disabled.
	var hazard_control := world_objects.get_node_or_null("InsulationGlovesPoint") as Area2D
	var hazard_shape: CollisionShape2D = null
	if is_instance_valid(electric_hazard):
		hazard_shape = electric_hazard.get_node_or_null("CollisionShape2D") as CollisionShape2D
	if not is_instance_valid(hazard_control) or not is_instance_valid(blocker_shape) or not is_instance_valid(electric_hazard) or not is_instance_valid(hazard_shape):
		push_error("Stage 2 electric gate is missing its interaction, blocker, hazard, or collision node. Gate was left active.")
		show_dialogue("SHIP AI", "The electric barrier control is unavailable. The hazard remains active; please report this room to the developer.")
		return

	hazard_isolated = true
	hazard_control.set("prompt_text", "Hazard disabled — Control Room route is open")
	hazard_control.set_deferred("monitoring", false)
	hazard_control.set_deferred("monitorable", false)
	blocker_shape.set_deferred("disabled", true)
	electric_hazard.set_deferred("monitoring", false)
	electric_hazard.set_deferred("monitorable", false)
	hazard_shape.set_deferred("disabled", true)
	electric_hazard.hide()
	AudioManager.play_sfx("door_open")
	GameState.add_score(50)
	show_dialogue("SHIP AI", "The live cable barrier is off. Its damage field and physical blocker are disabled. The west-wing Control Room route is now safe.")
	_update_status()


func _scan_fuse(area: Area2D) -> void:
	if not GameState.has_tool("diagnostic_scanner"):
		show_dialogue("SHIP AI", "The Circuit Diagnostic Scanner is required to inspect Fuse ratings. Craft it at the Supply Terminal in the Storage Room.")
		return
	var fuse_id: String = str(area.get("data_id"))
	var fuse_status: String = str(area.get("data_value"))
	if scanned_fuses.has(fuse_id):
		show_dialogue("SHIP AI", "Diagnostic status: " + str(scanned_fuses[fuse_id]).to_upper() + ".")
		return
	if not GameState.spend_energy(SCAN_ENERGY_COST):
		show_dialogue("SHIP AI", "Each diagnostic scan consumes 20 Energy. Open Inventory with I and use an Energy Cell, or visit the Supply Terminal in the Storage Room to exchange spare salvage for another one.")
		return

	AudioManager.play_sfx("scan")
	scanned_fuses[fuse_id] = fuse_status
	var fuse_sprite := area.get_node_or_null("Sprite2D") as Sprite2D
	if fuse_sprite != null:
		var discovered_texture := "res://assets/items/fuse_compatible.png" if fuse_status == "compatible" else "res://assets/items/fuse_incompatible.png"
		fuse_sprite.texture = load(discovered_texture) as Texture2D
	if fuse_status == "compatible":
		compatible_fuses_found += 1
		GameState.add_item("compatible_fuse", 1)
		GameState.add_score(15)
		show_dialogue("SHIP AI", "This Fuse matches the generator specification (48V / 20A). Compatible Fuse %d of %d recovered. It has been added to the repair inventory." % [compatible_fuses_found, REQUIRED_FUSES])
	else:
		GameState.add_score(5)
		show_dialogue("SHIP AI", "This Fuse rating does not match the generator specification. It cannot be installed. Continue checking the remaining candidates.")
	area.set("prompt_text", "Fuse already scanned  •  " + fuse_status.to_upper())
	area.set_deferred("monitorable", false)
	area.set_deferred("monitoring", false)
	_show_scan_result(fuse_id, fuse_status)
	_fade_out_scanned_fuse(area)
	_update_hud()
	_update_status()


func _fade_out_scanned_fuse(area: Area2D) -> void:
	# Keep the discovered fuse visible briefly while the scan result is shown,
	# then fade and remove the world sprite as if the player recovered it.
	await get_tree().create_timer(1.55).timeout
	if not is_instance_valid(area):
		return
	var fuse_sprite := area.get_node_or_null("Sprite2D") as Sprite2D
	if fuse_sprite != null:
		var tween := create_tween()
		tween.tween_property(fuse_sprite, "modulate:a", 0.0, 0.28)
		await tween.finished
	if is_instance_valid(area):
		area.queue_free()


func _inspect_generator() -> void:
	if installed_fuses >= REQUIRED_FUSES:
		show_dialogue("SHIP AI", "All four compatible Fuses are installed. The generator is ready to restart.")
	elif scanned_fuses.size() < TOTAL_FUSE_CANDIDATES:
		show_dialogue("SHIP AI", "Generator offline. Scan all six Fuse candidates, identify four Compatible units, then install them into the four sockets on the front panel.")
	else:
		show_dialogue("SHIP AI", "Compatible Fuse inventory: %d / %d. Installed: %d / %d. Approach each empty socket on the front panel and press E to install one Fuse." % [GameState.inventory.get("compatible_fuse", 0), REQUIRED_FUSES, installed_fuses, REQUIRED_FUSES])


func _install_fuse(socket: Area2D) -> void:
	var socket_id: String = str(socket.get("data_id"))
	if installed_socket_ids.has(socket_id):
		show_dialogue("SHIP AI", "This generator socket already contains a Compatible Fuse.")
		return
	if scanned_fuses.size() < TOTAL_FUSE_CANDIDATES:
		show_dialogue("SHIP AI", "Scan all six Fuse candidates first. The generator must be checked for four Compatible and two Incompatible units before installation.")
		return
	if not GameState.has_item("compatible_fuse", 1):
		show_dialogue("SHIP AI", "No Compatible Fuse is available in the repair inventory. Scan the remaining candidates and recover all four Compatible units.")
		return
	if not GameState.spend_item("compatible_fuse", 1):
		return

	installed_socket_ids[socket_id] = true
	installed_fuses += 1
	AudioManager.play_sfx("fuse_install")
	var installed_sprite := socket.get_node_or_null("InstalledFuse") as Sprite2D
	if installed_sprite != null:
		installed_sprite.show()
	socket.set("prompt_text", "Fuse socket filled")
	socket.set_deferred("monitoring", false)
	GameState.add_score(20)
	_update_status()
	_update_hud()
	if installed_fuses >= REQUIRED_FUSES:
		_complete_generator_repair()
	else:
		show_dialogue("SHIP AI", "Compatible Fuse installed in socket %d of %d. The socket is now locked in place. Check the bottom mission tracker and approach another empty socket; its prompt will show how many Compatible Fuses remain in Inventory." % [installed_fuses, REQUIRED_FUSES])


func _complete_generator_repair() -> void:
	generator_repaired = true
	GameState.unlocked_stages["stage3"] = true
	AudioManager.play_sfx("generator_clunk")
	AudioManager.play_sfx("puzzle_success")
	var elapsed := GameState.get_elapsed_seconds()
	var result := GameState.calculate_stage_result(TOTAL_STAGE2_PICKUPS, pickups_collected, elapsed)
	_show_success_panel(result)


func _craft_insulation_gloves() -> void:
	if GameState.craft_item("insulation_gloves"):
		AudioManager.play_sfx("craft")
		GameState.add_score(25)
		supply_feedback.text = "INSULATION GLOVES CRAFTED. Use them at the live cable barrier to open the Control Room route."
	else:
		supply_feedback.text = "NOT ENOUGH MATERIALS. Need 2 Copper Wire and 1 Alloy Part."
	_refresh_supply_panel()
	_update_hud()


func _craft_diagnostic_scanner() -> void:
	if GameState.craft_item("diagnostic_scanner"):
		AudioManager.play_sfx("craft")
		GameState.add_score(25)
		supply_feedback.text = "DIAGNOSTIC SCANNER CRAFTED. Use it to inspect all six Fuse candidates."
	else:
		supply_feedback.text = "NOT ENOUGH MATERIALS. Need 1 Copper Wire and 2 Alloy Parts."
	_refresh_supply_panel()
	_update_hud()

func _exchange_for_energy_cell() -> void:
	if not GameState.has_item("copper_wire", 2) or not GameState.has_item("alloy_parts", 2):
		supply_feedback.text = "NOT ENOUGH MATERIALS. Need 2 Copper Wire and 2 Alloy Parts."
		return
	AudioManager.play_sfx("craft")
	GameState.spend_item("copper_wire", 2)
	GameState.spend_item("alloy_parts", 2)
	GameState.add_item("energy_cell", 1)
	supply_feedback.text = "EXCHANGE COMPLETE. 1 Energy Cell added to Inventory."
	_refresh_supply_panel()
	_update_hud()


func _exchange_for_medkit() -> void:
	if not GameState.has_item("static_patch", 1):
		supply_feedback.text = "NO STATIC PATCH AVAILABLE."
		return
	AudioManager.play_sfx("craft")
	GameState.spend_item("static_patch", 1)
	GameState.add_item("medkit", 1)
	supply_feedback.text = "STATIC PATCH CONVERTED. 1 Medkit added to Inventory."
	_refresh_supply_panel()
	_update_hud()


func _show_success_panel(result: Dictionary) -> void:
	success_panel = PanelContainer.new()
	success_panel.set_anchors_preset(Control.PRESET_CENTER)
	success_panel.offset_left = -285.0
	success_panel.offset_top = -220.0
	success_panel.offset_right = 285.0
	success_panel.offset_bottom = 220.0
	success_panel.add_theme_stylebox_override("panel", _make_panel_style())
	success_panel.z_index = 120
	$CanvasLayer/HUD.add_child(success_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	success_panel.add_child(box)
	box.add_child(_make_label("GENERATOR ONLINE", 22, Color(0.35, 1.0, 0.72, 1.0)))
	box.add_child(_make_label("STAGE 02 — MISSION COMPLETE", 14, Color(0.35, 0.9, 1.0, 1.0)))
	box.add_child(_make_label("ALL FOUR COMPATIBLE FUSES INSTALLED", 11, Color(0.78, 0.94, 1.0, 1.0)))
	box.add_child(_make_label("RANK  " + str(result["rank"]), 27, Color(1.0, 0.82, 0.32, 1.0)))
	box.add_child(_make_label("MISSION COMPLETE           +%d\nSURVIVAL BONUS              +%d\nTIME BONUS                  +%d\nEXPLORATION BONUS           +%d" % [int(result["mission"]), int(result["survival"]), int(result["time"]), int(result["exploration"])], 12))
	box.add_child(_make_label("PICKUPS: %d / %d" % [int(result["pickups"]), int(result["total_pickups"])], 11, Color(0.65, 0.81, 0.92, 1.0)))
	box.add_child(_make_label("TOTAL SCORE   %04d / 1000" % int(result["total"]), 18, Color(0.4, 1.0, 0.72, 1.0)))
	var continue_button := Button.new()
	continue_button.text = "CONTINUE TO STAGE 03"
	_style_button(continue_button, 13)
	continue_button.pressed.connect(func(): get_tree().change_scene_to_file(STAGE3_PATH))
	box.add_child(continue_button)
	_refresh_controls()


func _on_lives_changed(value: int) -> void:
	GameState.set_lives(value)
	_update_hud()


func _on_player_died() -> void:
	show_dialogue("SHIP AI", "The Ark's repair attempt has failed. The ship systems are collapsing. Return to the Main Menu and restart the campaign from Stage 1.")
	dialogue_persistent = true
	dialogue_restart_button.show()


func _on_use_energy_cell() -> void:
	if GameState.use_energy_cell():
		AudioManager.play_sfx("pickup")
		show_dialogue("SHIP AI", "Scanner battery restored by 50 Energy.")
	else:
		show_dialogue("SHIP AI", "You need an Energy Cell and Energy must be below maximum.")
	_update_hud()


func _on_use_medkit() -> void:
	if GameState.use_medkit():
		AudioManager.play_sfx("craft")
		player.lives = GameState.lives
		_update_hud()
		show_dialogue("SHIP AI", "One Life restored.")
	else:
		show_dialogue("SHIP AI", "You may already have full Lives or have no Medkit in Inventory.")
	_update_hud()
