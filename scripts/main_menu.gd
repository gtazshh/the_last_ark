extends Control

@onready var play_button: TextureButton = $PlayButton
@onready var quit_button: TextureButton = $QuitButton
@onready var level_select_button: TextureButton = $LevelSelectButton
@onready var about_button: TextureButton = $AboutButton

var level_select_panel: PanelContainer
var ui_font: Font
var _button_base_scales: Dictionary = {}
var _button_base_modulates: Dictionary = {}


func _ready() -> void:
    AudioManager.play_music("menu")
    play_button.pressed.connect(_on_play_pressed)
    quit_button.pressed.connect(_on_quit_pressed)
    level_select_button.pressed.connect(_on_level_select_button_pressed)
    about_button.pressed.connect(_on_about_button_pressed)

    for button in [play_button, quit_button, level_select_button, about_button]:
        _button_base_scales[button.get_instance_id()] = button.scale
        _button_base_modulates[button.get_instance_id()] = button.modulate
        button.mouse_entered.connect(_on_texture_button_hover.bind(button, true))
        button.mouse_exited.connect(_on_texture_button_hover.bind(button, false))

    var font_path := "res://assets/fonts/SpaceMono-Regular.ttf"
    if ResourceLoader.exists(font_path):
        ui_font = load(font_path) as Font
    _build_level_select_panel()


func _play_ui_click() -> void:
    AudioManager.play_sfx("ui_click")


func _on_texture_button_hover(button: TextureButton, hovered: bool) -> void:
    if not is_instance_valid(button):
        return
    var button_id := button.get_instance_id()
    var base_scale: Vector2 = _button_base_scales.get(button_id, Vector2.ONE)
    var base_modulate: Color = _button_base_modulates.get(button_id, Color.WHITE)
    var target_scale := base_scale * 1.035 if hovered else base_scale
    var target_modulate := Color(base_modulate.r * 1.05, base_modulate.g * 1.05, base_modulate.b * 1.05, base_modulate.a) if hovered else base_modulate
    var tween := create_tween()
    tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
    tween.tween_property(button, "scale", target_scale, 0.12)
    tween.parallel().tween_property(button, "modulate", target_modulate, 0.12)


func _panel_style() -> StyleBoxFlat:
    var style := StyleBoxFlat.new()
    style.bg_color = Color(0.008, 0.028, 0.065, 0.97)
    style.border_color = Color(0.12, 0.72, 0.92, 0.98)
    style.set_border_width_all(2)
    style.set_corner_radius_all(14)
    style.shadow_color = Color(0.0, 0.55, 0.95, 0.22)
    style.shadow_size = 18
    style.shadow_offset = Vector2(0, 5)
    style.content_margin_left = 22.0
    style.content_margin_right = 22.0
    style.content_margin_top = 20.0
    style.content_margin_bottom = 20.0
    return style


func _make_label(text_value: String, size: int = 14, color: Color = Color(0.9, 0.96, 1.0, 1.0)) -> Label:
    var label := Label.new()
    label.text = text_value
    label.add_theme_font_size_override("font_size", size)
    label.add_theme_color_override("font_color", color)
    label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
    label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    if ui_font != null:
        label.add_theme_font_override("font", ui_font)
    return label


func _style_button(button: Button, size: int = 12) -> void:
    button.add_theme_font_size_override("font_size", size)
    button.add_theme_color_override("font_color", Color(0.93, 0.98, 1.0, 1.0))
    button.add_theme_color_override("font_disabled_color", Color(0.42, 0.56, 0.68, 1.0))
    button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0, 1.0))
    if ui_font != null:
        button.add_theme_font_override("font", ui_font)
    var normal := StyleBoxFlat.new()
    normal.bg_color = Color(0.02, 0.13, 0.23, 0.98)
    normal.border_color = Color(0.12, 0.72, 0.92, 0.95)
    normal.set_border_width_all(1)
    normal.set_corner_radius_all(8)
    normal.shadow_color = Color(0.0, 0.55, 0.95, 0.18)
    normal.shadow_size = 7
    button.add_theme_stylebox_override("normal", normal)
    var hover := normal.duplicate() as StyleBoxFlat
    hover.bg_color = Color(0.04, 0.24, 0.36, 1.0)
    hover.border_color = Color(0.45, 0.9, 1.0, 1.0)
    button.add_theme_stylebox_override("hover", hover)
    button.add_theme_stylebox_override("focus", hover)
    var pressed := normal.duplicate() as StyleBoxFlat
    pressed.bg_color = Color(0.015, 0.09, 0.19, 1.0)
    pressed.border_color = Color(0.2, 0.82, 1.0, 1.0)
    button.add_theme_stylebox_override("pressed", pressed)
    var disabled := normal.duplicate() as StyleBoxFlat
    disabled.bg_color = Color(0.025, 0.045, 0.07, 1.0)
    disabled.border_color = Color(0.18, 0.28, 0.36, 1.0)
    button.add_theme_stylebox_override("disabled", disabled)


func _on_level_select_button_pressed() -> void:
    AudioManager.play_sfx("ui_click")
    _refresh_level_select()
    level_select_panel.show()
    _animate_panel_in(level_select_panel)


func _on_about_button_pressed() -> void:
    AudioManager.play_sfx("ui_click")
    var result := get_tree().change_scene_to_file("res://scenes/AboutUs.tscn")
    if result != OK:
        push_error("Could not open About Us scene: " + str(result))


func _animate_panel_in(panel: Control) -> void:
    panel.modulate.a = 0.0
    panel.scale = Vector2(0.96, 0.96)
    var tween := create_tween()
    tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
    tween.tween_property(panel, "modulate:a", 1.0, 0.16)
    tween.parallel().tween_property(panel, "scale", Vector2.ONE, 0.18)


func _build_level_select_panel() -> void:
    level_select_panel = PanelContainer.new()
    level_select_panel.name = "LevelSelectPanel"
    level_select_panel.set_anchors_preset(Control.PRESET_CENTER)
    level_select_panel.offset_left = -285.0
    level_select_panel.offset_top = -220.0
    level_select_panel.offset_right = 285.0
    level_select_panel.offset_bottom = 220.0
    level_select_panel.add_theme_stylebox_override("panel", _panel_style())
    level_select_panel.z_index = 100
    level_select_panel.hide()
    add_child(level_select_panel)
    var box := VBoxContainer.new()
    box.name = "VBoxContainer"
    box.add_theme_constant_override("separation", 14)
    level_select_panel.add_child(box)
    box.add_child(_make_label("MISSION SELECT", 22, Color(0.35, 0.9, 1.0, 1.0)))
    box.add_child(_make_label("All stages are available for free selection.", 11, Color(0.68, 0.82, 0.94, 1.0)))
    for entry in [
        {"id": "stage1", "title": "STAGE 01  /  ACCESS RECOVERY"},
        {"id": "stage2", "title": "STAGE 02  /  GENERATOR REPAIR"},
        {"id": "stage3", "title": "STAGE 03  /  CORE CONTROL"}
    ]:
        var level_button := Button.new()
        level_button.name = "Level_" + str(entry["id"])
        level_button.text = str(entry["title"])
        level_button.custom_minimum_size = Vector2(0, 48)
        _style_button(level_button, 12)
        level_button.pressed.connect(_on_level_selected.bind(str(entry["id"])))
        box.add_child(level_button)
    var close_button := Button.new()
    close_button.text = "BACK TO MENU"
    close_button.custom_minimum_size = Vector2(0, 42)
    _style_button(close_button)
    close_button.pressed.connect(func():
        AudioManager.play_sfx("ui_click")
        level_select_panel.hide()
    )
    box.add_child(close_button)


func _refresh_level_select() -> void:
    var titles := {
        "stage1": "STAGE 01  /  ACCESS RECOVERY",
        "stage2": "STAGE 02  /  GENERATOR REPAIR",
        "stage3": "STAGE 03  /  CORE CONTROL"
    }
    for stage_id in ["stage1", "stage2", "stage3"]:
        var button := level_select_panel.get_node_or_null("VBoxContainer/Level_" + stage_id) as Button
        if button != null:
            button.disabled = false
            button.text = str(titles[stage_id])


func _on_level_selected(stage_id: String) -> void:
    AudioManager.play_sfx("ui_click")
    if stage_id not in ["stage1", "stage2", "stage3"]:
        return
    level_select_panel.hide()
    GameState.prepare_level_select(stage_id)
    var paths := {
        "stage1": "res://scenes/Intro.tscn",
        "stage2": "res://scenes/Stage2.tscn",
        "stage3": "res://scenes/Stage3.tscn"
    }
    get_tree().change_scene_to_file(str(paths[stage_id]))


func _on_play_pressed() -> void:
    AudioManager.play_sfx("ui_click")
    GameState.reset_campaign()
    get_tree().change_scene_to_file("res://scenes/Intro.tscn")


func _on_quit_pressed() -> void:
    AudioManager.play_sfx("ui_click")
    get_tree().quit()
