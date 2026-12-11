extends Node2D

const ENDING_SCENE_PATH: String = "res://scenes/Ending.tscn"
const TOTAL_STAGE3_PICKUPS: int = 5
const SCANNER_SCAN_COST: int = 20

@onready var player: Variant = $Player
@onready var world_objects: Node2D = $WorldObjects
@onready var terminal_hazard_blocker: CollisionShape2D = $WorldBounds/CoreTerminalHazardBlocker/CollisionShape2D

var ui_font: Font
var scanner_used: bool = false
var terminal_hazard_disabled: bool = false
var current_step: int = 0
var stage_completed: bool = false
var pickups_collected: int = 0
var expected_sequence: Array[String] = ["auxiliary", "cooling", "main_generator", "core_connection"]
var lever_nodes: Dictionary = {}
var lever_names: Dictionary = {
	"auxiliary": "AUXILIARY POWER",
	"cooling": "COOLING SYSTEM",
	"main_generator": "MAIN GENERATOR",
	"core_connection": "CORE CONNECTION"
}

var lives_label: Label
var score_label: Label
var energy_label: Label
var energy_bar: ProgressBar
var prompt_panel: PanelContainer
var prompt_label: Label
var prompt_key_panel: PanelContainer
var pickup_toast_token: int = 0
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

var objective_panel: PanelContainer
var inventory_panel: PanelContainer
var inventory_summary: Label
var inventory_grid: GridContainer
var energy_cell_button: Button
var medkit_button: Button
var success_panel: PanelContainer
var modal_open: bool = false


func _ready() -> void:
	GameState.start_stage("stage3")
	AudioManager.play_music("stage3")
	player.lives = GameState.lives
	player.interaction_requested.connect(_on_player_interaction)
	player.prompt_changed.connect(_on_prompt_changed)
	player.lives_changed.connect(_on_lives_changed)
	player.died.connect(_on_player_died)
	_register_levers()
	_spawn_stage3_pickups()
	_build_ui()
	GameState.state_changed.connect(_update_hud)
	_update_hud()
	_update_status()
	show_dialogue("SHIP AI", "Core unstable. Use Insulation Gloves to disable the live cable below this terminal. Scan the Core, then activate Auxiliary Power, Cooling, Main Generator, and Core Connection—in that order.")


func _register_levers() -> void:
	lever_nodes = {
		"auxiliary": $WorldObjects/LeverAuxiliary,
		"cooling": $WorldObjects/LeverCooling,
		"main_generator": $WorldObjects/LeverMainGenerator,
		"core_connection": $WorldObjects/LeverCoreConnection
	}


func _spawn_stage3_pickups() -> void:
	var pickup_scene := load("res://scenes/ItemPickup.tscn") as PackedScene
	if pickup_scene == null:
		push_error("ItemPickup.tscn could not be loaded for Stage 3.")
		return
	var pickups: Array[Dictionary] = [
		{"id": "copper_wire", "name": "Copper Wire", "position": Vector2(270, 300)},
		{"id": "copper_wire", "name": "Copper Wire", "position": Vector2(2100, 320)},
		{"id": "alloy_parts", "name": "Alloy Parts", "position": Vector2(210, 1120)},
		{"id": "static_patch", "name": "Static Patch", "position": Vector2(1980, 1110)},
		{"id": "energy_cell", "name": "Energy Cell", "position": Vector2(420, 420)}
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
		pickup.set("position", item["position"])
		world_objects.add_child(pickup)


func _panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.012, 0.035, 0.075, 0.98)
	style.border_color = Color(0.12, 0.72, 0.92, 0.96)
	style.set_border_width_all(2)
	style.set_corner_radius_all(13)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	return style


func _label(text_value: String, size: int = 14, color: Color = Color(0.9, 0.96, 1.0, 1.0)) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_shadow_color", Color(0.0, 0.01, 0.03, 1.0))
	label.add_theme_constant_override("shadow_offset_x", 1)
	label.add_theme_constant_override("shadow_offset_y", 1)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if ui_font != null:
		label.add_theme_font_override("font", ui_font)
	return label


func _button_style(button: Button, size: int = 12) -> void:
	button.add_theme_font_size_override("font_size", size)
	button.add_theme_color_override("font_color", Color(0.94, 0.98, 1.0, 1.0))
	if not button.pressed.is_connected(_play_ui_click):
		button.pressed.connect(_play_ui_click)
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
		_set_prompt_visible(not dialogue_panel.visible and not inventory_panel.visible and not objective_panel.visible and (success_panel == null or not success_panel.visible) and not action_text.is_empty())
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


func _build_ui() -> void:
	var font_path := "res://assets/fonts/SpaceMono-Regular.ttf"
	if ResourceLoader.exists(font_path):
		ui_font = load(font_path) as Font
	var hud: Control = $CanvasLayer/HUD

	var life_panel := PanelContainer.new()
	life_panel.offset_left = 16
	life_panel.offset_top = 14
	life_panel.offset_right = 230
	life_panel.offset_bottom = 73
	life_panel.add_theme_stylebox_override("panel", _panel_style())
	hud.add_child(life_panel)
	lives_label = _label("LIVES  ♥ ♥ ♥", 16, Color(1.0, 0.48, 0.56, 1.0))
	life_panel.add_child(lives_label)

	var stats_panel := PanelContainer.new()
	stats_panel.anchor_left = 1.0
	stats_panel.anchor_right = 1.0
	stats_panel.offset_left = -390.0
	stats_panel.offset_right = -16.0
	stats_panel.offset_top = 14.0
	stats_panel.offset_bottom = 88.0
	stats_panel.add_theme_stylebox_override("panel", _panel_style())
	hud.add_child(stats_panel)
	var stats_box := VBoxContainer.new()
	stats_box.add_theme_constant_override("separation", 3)
	stats_panel.add_child(stats_box)
	score_label = _label("SCORE  0000", 13, Color(1.0, 0.83, 0.37, 1.0))
	stats_box.add_child(score_label)
	var energy_row := HBoxContainer.new()
	stats_box.add_child(energy_row)
	energy_label = _label("ENERGY  100/100", 11, Color(0.45, 0.86, 1.0, 1.0))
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

	var objective_button := Button.new()
	objective_button.text = "MISSION: SCAN CORE  →  ACTIVATE 4 LEVERS IN ORDER  →  START CORE"
	objective_button.add_theme_font_size_override("font_size", 10)
	objective_button.focus_mode = Control.FOCUS_NONE
	objective_button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_button.anchor_left = 0.5
	objective_button.anchor_right = 0.5
	objective_button.offset_left = -205.0
	objective_button.offset_right = 205.0
	objective_button.offset_top = 14.0
	objective_button.offset_bottom = 70.0
	_button_style(objective_button, 9)
	hud.add_child(objective_button)

	var inventory_button := Button.new()
	inventory_button.text = "INVENTORY  [I]"
	inventory_button.anchor_left = 1.0
	inventory_button.anchor_right = 1.0
	inventory_button.offset_left = -174.0
	inventory_button.offset_right = -16.0
	inventory_button.offset_top = 96.0
	inventory_button.offset_bottom = 136.0
	_button_style(inventory_button, 12)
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
	var key_label := _label("E", 17, Color(0.96, 1.0, 1.0, 1.0))
	key_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	key_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_key_panel.add_child(key_label)
	prompt_label = _label("", 14, Color(0.96, 0.99, 1.0, 1.0))
	prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prompt_label.custom_minimum_size = Vector2(0, 46)
	prompt_row.add_child(prompt_label)

	_build_dialogue_panel(hud)
	_build_inventory_panel(hud)
	_build_objective_panel(hud)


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
	_button_style(dialogue_restart_button, 10)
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
	inventory_panel.add_theme_stylebox_override("panel", _panel_style())
	inventory_panel.z_index = 100
	inventory_panel.hide()
	hud.add_child(inventory_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	inventory_panel.add_child(box)
	box.add_child(_label("INVENTORY / MISSION SUPPLIES", 18, Color(0.35, 0.9, 1.0, 1.0)))
	box.add_child(_label("Supplies and crafted equipment are carried between stages.", 10, Color(0.62, 0.78, 0.9, 1.0)))
	inventory_grid = GridContainer.new()
	inventory_grid.columns = 3
	inventory_grid.add_theme_constant_override("h_separation", 7)
	inventory_grid.add_theme_constant_override("v_separation", 7)
	box.add_child(inventory_grid)
	inventory_summary = _label("", 10, Color(0.76, 0.9, 0.98, 1.0))
	box.add_child(inventory_summary)
	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 8)
	box.add_child(action_row)
	energy_cell_button = Button.new()
	energy_cell_button.text = "USE ENERGY CELL  (+50 ENERGY)"
	_button_style(energy_cell_button)
	energy_cell_button.pressed.connect(_on_use_energy_cell)
	energy_cell_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(energy_cell_button)
	medkit_button = Button.new()
	medkit_button.text = "USE MEDKIT  (+1 LIFE)"
	_button_style(medkit_button)
	medkit_button.pressed.connect(_on_use_medkit)
	medkit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	action_row.add_child(medkit_button)
	var close_button := Button.new()
	close_button.text = "CLOSE"
	_button_style(close_button)
	close_button.pressed.connect(_close_inventory)
	box.add_child(close_button)


func _build_objective_panel(hud: Control) -> void:
	objective_panel = PanelContainer.new()
	objective_panel.set_anchors_preset(Control.PRESET_CENTER)
	objective_panel.offset_left = -300.0
	objective_panel.offset_top = -175.0
	objective_panel.offset_right = 300.0
	objective_panel.offset_bottom = 175.0
	objective_panel.add_theme_stylebox_override("panel", _panel_style())
	objective_panel.z_index = 100
	objective_panel.hide()
	hud.add_child(objective_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	objective_panel.add_child(box)
	box.add_child(_label("STAGE 03 / CORE STABILIZATION", 17, Color(0.35, 0.9, 1.0, 1.0)))
	box.add_child(_label("1. Disable the electric hazard directly below the Core Diagnostics Terminal using Insulation Gloves.\n2. Use the Circuit Diagnostic Scanner at the terminal.\n3. Read the system sequence hints.\n4. Activate the four levers in the correct order.\n5. If a lever is activated out of order, the sequence resets and one Life is lost.\n6. Activate the Core Connection to stabilize the Ark.", 12))
	var close_button := Button.new()
	close_button.text = "CLOSE"
	_button_style(close_button)
	close_button.pressed.connect(_close_objective)
	box.add_child(close_button)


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
	_add_inventory_slot(inventory_grid, "CORE LEVERS", "%d / 4 ACTIVE" % current_step, "res://assets/items/lever_on.png" if current_step > 0 else "res://assets/items/lever_off.png", current_step == 4)
	inventory_summary.text = "LIVES: %d/3    ENERGY: %d/%d    SCANNER: %s" % [GameState.lives, GameState.energy, GameState.MAX_ENERGY, "USED / DATA LOADED" if scanner_used else "REQUIRED"]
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
	var name_label := _label(title, 10, Color(0.75, 0.88, 0.97, 1.0))
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	labels.add_child(name_label)
	labels.add_child(_label(value, 12, Color(0.40, 1.0, 0.74, 1.0) if active else Color(0.65, 0.76, 0.86, 1.0)))
	grid.add_child(card)


func _toggle_inventory() -> void:
	if dialogue_panel.visible or objective_panel.visible or (success_panel != null and success_panel.visible):
		return
	inventory_panel.visible = not inventory_panel.visible
	if inventory_panel.visible:
		objective_panel.hide()
		prompt_panel.hide()
		_refresh_inventory()
	else:
		_set_prompt_visible(not dialogue_panel.visible and not inventory_panel.visible and not objective_panel.visible and (success_panel == null or not success_panel.visible) and not prompt_label.text.is_empty())
	_refresh_controls()


func _close_inventory() -> void:
	inventory_panel.hide()
	_set_prompt_visible(not dialogue_panel.visible and not inventory_panel.visible and not objective_panel.visible and (success_panel == null or not success_panel.visible) and not prompt_label.text.is_empty())
	_refresh_controls()


func _toggle_objective() -> void:
	if dialogue_panel.visible or inventory_panel.visible or (success_panel != null and success_panel.visible):
		return
	objective_panel.visible = not objective_panel.visible
	if objective_panel.visible:
		prompt_panel.hide()
	else:
		_set_prompt_visible(not dialogue_panel.visible and not inventory_panel.visible and not objective_panel.visible and (success_panel == null or not success_panel.visible) and not prompt_label.text.is_empty())
	_refresh_controls()


func _close_objective() -> void:
	objective_panel.hide()
	_set_prompt_visible(not dialogue_panel.visible and not inventory_panel.visible and not objective_panel.visible and (success_panel == null or not success_panel.visible) and not prompt_label.text.is_empty())
	_refresh_controls()


func _refresh_controls() -> void:
	modal_open = dialogue_panel.visible or inventory_panel.visible or objective_panel.visible or (success_panel != null and success_panel.visible)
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
		var safe_lives := clampi(GameState.lives, 0, 3)
		lives_label.text = "LIVES   " + "♥ ".repeat(safe_lives) + "♡ ".repeat(3 - safe_lives)
	if is_instance_valid(score_label):
		score_label.text = "SCORE  %04d" % GameState.score
	if is_instance_valid(energy_label):
		energy_label.text = "ENERGY  %d/%d" % [GameState.energy, GameState.MAX_ENERGY]
	if is_instance_valid(energy_bar):
		energy_bar.value = GameState.energy
	if is_instance_valid(inventory_panel) and inventory_panel.visible:
		_refresh_inventory()
	_update_status()


func _update_status() -> void:
	# Progress is no longer pinned in a large HUD panel. The next-step guidance
	# is delivered contextually by each lever's on-screen interaction prompt.
	_refresh_lever_prompts()
	var terminal := world_objects.get_node_or_null("CoreDiagnosticTerminal") as Area2D
	if terminal != null:
		if not terminal_hazard_disabled:
			terminal.set("prompt_text", "Terminal blocked by electrical hazard below — disable it first")
		elif scanner_used:
			terminal.set("prompt_text", "Core diagnostic data loaded — inspect sequence again")
		else:
			terminal.set("prompt_text", "Run Core Diagnostic Scan  •  Costs 20 Energy")
	var core_console := world_objects.get_node_or_null("CoreActivation") as Area2D
	if core_console != null:
		if current_step >= expected_sequence.size():
			core_console.set("prompt_text", "Activate the stabilized Core Reactor to complete the mission")
		else:
			core_console.set("prompt_text", "Core locked — activate all four levers in the correct order first")


func _refresh_lever_prompts() -> void:
	for lever_id in lever_nodes.keys():
		var lever: Area2D = lever_nodes[lever_id]
		if current_step >= expected_sequence.size():
			lever.set("prompt_text", "All systems active — proceed to Core Activation Console")
		elif not scanner_used:
			lever.set("prompt_text", "Scan the Core Diagnostics Terminal first")
		elif str(lever_id) == expected_sequence[current_step]:
			lever.set("prompt_text", "Activate " + str(lever_names[lever_id]) + "  •  Correct next step")
		else:
			lever.set("prompt_text", "Wrong order — activate " + str(lever_names[expected_sequence[current_step]]) + " first")


func _on_prompt_changed(text_value: String) -> void:
	if prompt_label.text != text_value:
		prompt_label.text = text_value
	_set_prompt_visible(not dialogue_panel.visible and not inventory_panel.visible and not objective_panel.visible and (success_panel == null or not success_panel.visible) and not text_value.is_empty())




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
		_set_prompt_visible(not inventory_panel.visible and not objective_panel.visible and (success_panel == null or not success_panel.visible) and not prompt_label.text.is_empty())
		_refresh_controls()


func _close_dialogue() -> void:
	dialogue_token += 1
	dialogue_skip_requested = false
	dialogue_persistent = false
	dialogue_label.visible_characters = -1
	dialogue_panel.hide()
	dialogue_restart_button.hide()
	_set_prompt_visible(not inventory_panel.visible and not objective_panel.visible and (success_panel == null or not success_panel.visible) and not prompt_label.text.is_empty())
	_refresh_controls()


func _on_dialogue_restart_pressed() -> void:
	AudioManager.play_sfx("ui_click")
	GameState.reset_campaign()
	get_tree().change_scene_to_file("res://scenes/MainMenu.tscn")


func _on_player_interaction(area: Area2D) -> void:
	if not is_instance_valid(area) or stage_completed:
		return
	if area.has_method("collect_item"):
		var collected_name: String = str(area.call("collect_item"))
		pickups_collected += 1
		AudioManager.play_sfx("pickup")
		GameState.add_score(10)
		_show_pickup_toast(collected_name)
		return
	match int(area.get("kind")):
		12:
			_use_core_diagnostic_scanner()
		13:
			_activate_lever(area)
		14:
			_activate_core()
		15:
			_disable_terminal_hazard()


func _disable_terminal_hazard() -> void:
	if terminal_hazard_disabled:
		show_dialogue("SHIP AI", "The electrical hazard below the Core Diagnostics Terminal is already disabled. The terminal is safe to access.")
		return
	if not GameState.has_tool("insulation_gloves"):
		show_dialogue("SHIP AI", "A live electrical discharge is blocking access to the Core Diagnostics Terminal. Return to the Stage 2 Supply Terminal or your carried equipment and obtain the Insulation Gloves before touching this hazard.")
		return
	var hazard := world_objects.get_node_or_null("CoreTerminalElectricHazard") as Area2D
	var hazard_shape: CollisionShape2D = null
	if is_instance_valid(hazard):
		hazard_shape = hazard.get_node_or_null("CollisionShape2D") as CollisionShape2D
	var control := world_objects.get_node_or_null("TerminalHazardControl") as Area2D
	var diagnostic_terminal := world_objects.get_node_or_null("CoreDiagnosticTerminal") as Area2D
	if not is_instance_valid(terminal_hazard_blocker) or not is_instance_valid(hazard) or not is_instance_valid(hazard_shape) or not is_instance_valid(control) or not is_instance_valid(diagnostic_terminal):
		push_error("Stage 3 Core Terminal hazard is missing an interaction, blocker, visual hazard, or collision node. Terminal remains locked.")
		show_dialogue("SHIP AI", "The terminal's electric barrier control is unavailable. The Core Diagnostic Terminal remains locked; please report this room to the developer.")
		return

	terminal_hazard_disabled = true
	terminal_hazard_blocker.set_deferred("disabled", true)
	hazard.set_deferred("monitoring", false)
	hazard.set_deferred("monitorable", false)
	hazard_shape.set_deferred("disabled", true)
	hazard.hide()
	diagnostic_terminal.set("prompt_text", "Run Core Diagnostic Scan  •  Costs 20 Energy")
	control.set("prompt_text", "Electrical hazard disabled")
	control.set_deferred("monitoring", false)
	control.set_deferred("monitorable", false)
	AudioManager.play_sfx("electrical_arc")
	AudioManager.play_sfx("door_open", -4.0)
	GameState.add_score(50)
	show_dialogue("SHIP AI", "The Insulation Gloves safely isolate the exposed cable beneath the Core Diagnostics Terminal. The terminal is now safe to use.")
	_update_status()


func _use_core_diagnostic_scanner() -> void:
	if not terminal_hazard_disabled:
		show_dialogue("SHIP AI", "Disable the electric hazard directly below this terminal first. Use the Insulation Gloves and interact with the hazard.")
		return
	if scanner_used:
		show_dialogue("SHIP AI", "Diagnostic data is already loaded. The system order is Auxiliary Power → Cooling System → Main Generator → Core Connection.")
		return
	if not GameState.has_tool("diagnostic_scanner"):
		show_dialogue("SHIP AI", "The Circuit Diagnostic Scanner from the Stage 2 Supply Terminal is required to read the Core Control sequence.")
		return
	if not GameState.spend_energy(SCANNER_SCAN_COST):
		show_dialogue("SHIP AI", "The diagnostic scan needs 20 Energy. Open Inventory with I and use an Energy Cell.")
		return
	scanner_used = true
	AudioManager.play_sfx("scan")
	GameState.add_score(25)
	show_dialogue("SHIP AI", "The startup log reveals four dependencies: Auxiliary Power must start first. Cooling must stabilize before the Main Generator is engaged. Core Connection must always be last. Follow this sequence: AUXILIARY POWER → COOLING SYSTEM → MAIN GENERATOR → CORE CONNECTION.")
	_update_hud()


func _activate_lever(area: Area2D) -> void:
	if not scanner_used:
		show_dialogue("SHIP AI", "Scan the Core Diagnostics Terminal first. The Circuit Diagnostic Scanner reveals the safe activation sequence.")
		return
	var lever_id: String = str(area.get("data_id"))
	if current_step >= expected_sequence.size():
		show_dialogue("SHIP AI", "All four systems have already been activated. Proceed to the Core Connection console.")
		return
	if lever_id != expected_sequence[current_step]:
		AudioManager.play_sfx("puzzle_fail")
		current_step = 0
		_reset_levers()
		GameState.add_score(-100)
		player.take_damage()
		if player.lives > 0:
			show_dialogue("SHIP AI", "Incorrect activation order. The reactor rejected the sequence and reset all four levers. One Life has been lost. Use the diagnostic clues and start again from Auxiliary Power.")
		_update_hud()
		return
	_set_lever_visual_state(area, true)
	area.set("prompt_text", "Activated: " + str(lever_names[lever_id]))
	area.set_deferred("monitoring", false)
	AudioManager.play_sfx("fuse_install")
	GameState.add_score(35)
	current_step += 1
	_update_status()
	if current_step >= expected_sequence.size():
		AudioManager.play_sfx("puzzle_success")
		show_dialogue("SHIP AI", "All four systems are stabilized. The Core Connection console is now ready. Activate it to complete the Ark restoration.")
	else:
		show_dialogue("SHIP AI", str(lever_names[lever_id]) + " is online. Next required system: " + str(lever_names[expected_sequence[current_step]]) + ".")
	_update_hud()


func _set_lever_visual_state(lever: Area2D, is_on: bool) -> void:
	# OFF and ON are separate Sprite2D children so both states can be
	# positioned and scaled independently in the Stage3 2D editor.
	var visual_root := lever.get_node_or_null("LeverVisualRoot") as Node2D
	if visual_root == null:
		return
	var off_sprite := visual_root.get_node_or_null("LeverOffSprite") as Sprite2D
	var on_sprite := visual_root.get_node_or_null("LeverOnSprite") as Sprite2D
	if off_sprite != null:
		off_sprite.visible = not is_on
	if on_sprite != null:
		on_sprite.visible = is_on


func _reset_levers() -> void:
	for lever_id in lever_nodes.keys():
		var lever: Area2D = lever_nodes[lever_id]
		lever.set_deferred("monitoring", true)
		lever.set("prompt_text", "Activate " + str(lever_names[lever_id]))
		_set_lever_visual_state(lever, false)
	_update_status()


func _activate_core() -> void:
	if not scanner_used:
		show_dialogue("SHIP AI", "Scan the Core Diagnostic Terminal before attempting to activate the Core.")
		return
	if current_step < expected_sequence.size():
		show_dialogue("SHIP AI", "The four control levers must be activated in the correct order before the Core Connection can be engaged.")
		return
	stage_completed = true
	AudioManager.play_sfx("core_pulse")
	AudioManager.play_sfx("victory")
	player.set_controls_enabled(false)
	var elapsed := GameState.get_elapsed_seconds()
	var result := GameState.calculate_stage_result(TOTAL_STAGE3_PICKUPS, pickups_collected, elapsed)
	_show_success_panel(result)


func _show_success_panel(result: Dictionary) -> void:
	success_panel = PanelContainer.new()
	success_panel.set_anchors_preset(Control.PRESET_CENTER)
	success_panel.offset_left = -285.0
	success_panel.offset_top = -220.0
	success_panel.offset_right = 285.0
	success_panel.offset_bottom = 220.0
	success_panel.add_theme_stylebox_override("panel", _panel_style())
	success_panel.z_index = 120
	$CanvasLayer/HUD.add_child(success_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	success_panel.add_child(box)
	box.add_child(_label("CORE STABILIZED", 22, Color(0.35, 1.0, 0.72, 1.0)))
	box.add_child(_label("STAGE 03 — MISSION COMPLETE", 14, Color(0.35, 0.9, 1.0, 1.0)))
	box.add_child(_label("RANK  " + str(result["rank"]), 27, Color(1.0, 0.82, 0.32, 1.0)))
	box.add_child(_label("MISSION COMPLETE           +%d\nSURVIVAL BONUS              +%d\nTIME BONUS                  +%d\nEXPLORATION BONUS           +%d" % [int(result["mission"]), int(result["survival"]), int(result["time"]), int(result["exploration"])], 12))
	box.add_child(_label("PICKUPS: %d / %d" % [int(result["pickups"]), int(result["total_pickups"])], 11, Color(0.65, 0.81, 0.92, 1.0)))
	box.add_child(_label("TOTAL SCORE   %04d / 1000" % int(result["total"]), 18, Color(0.4, 1.0, 0.72, 1.0)))
	var continue_button := Button.new()
	continue_button.text = "VIEW EPILOGUE"
	_button_style(continue_button, 13)
	continue_button.pressed.connect(func(): get_tree().change_scene_to_file(ENDING_SCENE_PATH))
	box.add_child(continue_button)
	_refresh_controls()


func _on_lives_changed(value: int) -> void:
	GameState.set_lives(value)
	_update_hud()


func _on_player_died() -> void:
	show_dialogue("SHIP AI", "The Core Reactor has overloaded. The Ark cannot be restored. Return to the Main Menu to restart the campaign.")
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
