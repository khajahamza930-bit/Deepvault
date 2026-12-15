extends Control

@export var game_scene: PackedScene

var play_button = null
var box = null
var settings_panel = null
var tutorial_panel = null

const STONE = Color(0.035, 0.028, 0.03, 0.74)
const STONE_LIGHT = Color(0.10, 0.065, 0.055, 0.52)
const CRIMSON = Color(0.62, 0.10, 0.09, 1.0)
const GOLD = Color(0.91, 0.70, 0.34, 1.0)
const PARCHMENT = Color(0.83, 0.79, 0.69, 1.0)

func _ready():
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = false
	SettingsPanel.apply_volume(SettingsPanel.load_settings()["volume"])
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var background_container = SubViewportContainer.new()
	background_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	background_container.stretch = true
	background_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(background_container)

	var background_viewport = SubViewport.new()
	background_viewport.size = Vector2i(1920, 1080)
	background_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	background_container.add_child(background_viewport)

	var dungeon_background = preload("res://Scenes/Menu/menu_background.tscn").instantiate()
	background_viewport.add_child(dungeon_background)


	var background = ColorRect.new()
	background.color = Color(0.012, 0.009, 0.012, 0.42)
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)

	var title = Label.new()
	title.text = "DEEPVAULT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 82)
	title.add_theme_color_override("font_color", CRIMSON)
	box.add_child(title)

	var subtitle = Label.new()
	subtitle.text = "Find the coins. Survive the dark."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 22)
	subtitle.add_theme_color_override("font_color", PARCHMENT)
	box.add_child(subtitle)

	var best_time = load_best_time()
	if best_time > 0:
		var best_label = Label.new()
		best_label.text = "Best time: " + format_time(best_time)
		best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		best_label.add_theme_font_size_override("font_size", 20)
		best_label.add_theme_color_override("font_color", GOLD)
		box.add_child(best_label)

	var space = Control.new()
	space.custom_minimum_size = Vector2(0, 20)
	box.add_child(space)

	play_button = make_button("ENTER THE DUNGEON", open_tutorial)
	box.add_child(play_button)
	box.add_child(make_button("SETTINGS", open_settings))
	box.add_child(make_button("QUIT", quit_game))

	settings_panel = SettingsPanel.new()
	settings_panel.visible = false
	settings_panel.closed.connect(close_settings)
	center.add_child(settings_panel)

	tutorial_panel = create_tutorial_panel()
	tutorial_panel.visible = false
	center.add_child(tutorial_panel)

	modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 1.0)

	play_button.grab_focus()

func make_stone_style(bg_color: Color, border_color: Color, border_size: int = 1) -> StyleBoxFlat:
	var style = StyleBoxFlat.new()
	style.bg_color = bg_color
	style.border_color = border_color
	style.set_border_width_all(border_size)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	style.shadow_size = 10
	style.shadow_offset = Vector2(0, 3)
	style.set_corner_radius_all(6)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style

func make_button(label_text: String, action: Callable) -> Button:
	var button = Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(290, 54)
	button.add_theme_font_size_override("font_size", 21)
	button.add_theme_color_override("font_color", PARCHMENT)
	button.add_theme_color_override("font_hover_color", GOLD)
	button.add_theme_color_override("font_pressed_color", GOLD)
	button.add_theme_stylebox_override("normal", make_stone_style(STONE_LIGHT, Color(0.55, 0.36, 0.19, 0.65), 1))
	button.add_theme_stylebox_override("hover", make_stone_style(Color(0.19, 0.065, 0.055, 0.82), CRIMSON, 2))
	button.add_theme_stylebox_override("pressed", make_stone_style(Color(0.12, 0.035, 0.03, 0.88), GOLD, 2))
	button.add_theme_stylebox_override("focus", make_stone_style(Color(0.10, 0.065, 0.055, 0.68), GOLD, 2))
	button.pressed.connect(action)
	return button

func create_tutorial_panel() -> PanelContainer:
	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(720, 0)
	panel.add_theme_stylebox_override("panel", make_stone_style(Color(0.055, 0.04, 0.035, 0.38), Color(0.72, 0.48, 0.22, 0.78), 2))

	var margin = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 24)
	margin.add_theme_constant_override("margin_right", 24)
	margin.add_theme_constant_override("margin_top", 20)
	margin.add_theme_constant_override("margin_bottom", 20)
	panel.add_child(margin)

	var content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	margin.add_child(content)

	var heading = Label.new()
	heading.text = "BEFORE YOU ENTER"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 34)
	heading.add_theme_color_override("font_color", CRIMSON)
	content.add_child(heading)

	var description = Label.new()
	description.text = "Learn the controls. The darkness offers no second chance."
	description.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	description.add_theme_font_size_override("font_size", 16)
	description.add_theme_color_override("font_color", PARCHMENT)
	content.add_child(description)

	var separator = HSeparator.new()
	content.add_child(separator)

	var controls = [
		["W A S D", "Move"],
		["MOUSE", "Look around"],
		["SPACE", "Jump"],
		["SHIFT", "Sprint"],
		["LEFT CLICK", "Attack"],
		["RIGHT CLICK", "Block"],
		["E", "Interact"],
		["F", "Flashlight"],
		["ESC", "Release mouse"]
	]

	var grid = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 10)
	content.add_child(grid)

	for control in controls:
		var item = PanelContainer.new()
		item.custom_minimum_size = Vector2(320, 48)
		item.add_theme_stylebox_override("panel", make_stone_style(Color(0.10, 0.065, 0.055, 0.52), Color(0.48, 0.32, 0.19, 0.48), 1))
		grid.add_child(item)

		var row = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		item.add_child(row)

		var key = Label.new()
		key.text = control[0]
		key.custom_minimum_size = Vector2(112, 0)
		key.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		key.add_theme_font_size_override("font_size", 15)
		key.add_theme_color_override("font_color", GOLD)
		row.add_child(key)

		var action_label = Label.new()
		action_label.text = control[1]
		action_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		action_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		action_label.add_theme_font_size_override("font_size", 16)
		action_label.add_theme_color_override("font_color", PARCHMENT)
		row.add_child(action_label)

	var tip = Label.new()
	tip.text = "SURVIVAL TIP: Listen for enemies, watch your health, and explore carefully."
	tip.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_font_size_override("font_size", 15)
	tip.add_theme_color_override("font_color", GOLD)
	content.add_child(tip)

	var buttons = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 16)
	content.add_child(buttons)

	buttons.add_child(make_button("BACK", close_tutorial))
	buttons.add_child(make_button("START DUNGEON", start_game))

	return panel

func load_best_time():
	var config = ConfigFile.new()
	if config.load("user://deepvault.cfg") == OK:
		return config.get_value("time", "best", 0.0)
	return 0.0

func format_time(seconds_total):
	var minutes = int(seconds_total / 60.0)
	var seconds = seconds_total - minutes * 60
	return "%02d:%04.1f" % [minutes, seconds]

func open_settings():
	box.visible = false
	settings_panel.visible = true

func close_settings():
	settings_panel.visible = false
	box.visible = true
	play_button.grab_focus()

func open_tutorial():
	box.visible = false
	tutorial_panel.visible = true

func close_tutorial():
	tutorial_panel.visible = false
	box.visible = true
	play_button.grab_focus()

func start_game():
	if game_scene == null:
		push_error("MainMenu: Game Scene is not assigned.")
		return
	get_tree().change_scene_to_packed(game_scene)

func quit_game():
	get_tree().quit()
