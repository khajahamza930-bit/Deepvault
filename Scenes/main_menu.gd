extends Control

# drag your main.tscn into this slot in the Inspector
@export var game_scene: PackedScene

var play_button = null
var box = null
var settings_panel = null

func _ready():
	# the mouse must be visible so the buttons can be clicked
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	# make sure the game is not paused
	get_tree().paused = false
	# use the saved volume right away
	SettingsPanel.apply_volume(SettingsPanel.load_settings()["volume"])

	# fill the whole screen
	set_anchors_preset(Control.PRESET_FULL_RECT)

	# a very dark background
	var background = ColorRect.new()
	background.color = Color(0.02, 0.02, 0.04)
	background.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(background)

	# a container that keeps its content in the middle of the screen
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# a column for the title, the best time and the buttons
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	center.add_child(box)

	var title = Label.new()
	title.text = "DEEPVAULT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 96)
	title.add_theme_color_override("font_color", Color(0.8, 0.12, 0.1))
	box.add_child(title)

	var subtitle = Label.new()
	subtitle.text = "Find the coins. Survive the dark."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 24)
	subtitle.add_theme_color_override("font_color", Color(0.65, 0.65, 0.7))
	box.add_child(subtitle)

	# show the best time, if the player already won once
	var best_time = load_best_time()
	if best_time > 0:
		var best_label = Label.new()
		best_label.text = "Best time: " + format_time(best_time)
		best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		best_label.add_theme_font_size_override("font_size", 22)
		best_label.add_theme_color_override("font_color", Color(0.9, 0.75, 0.2))
		box.add_child(best_label)

	# a little space before the buttons
	var space = Control.new()
	space.custom_minimum_size = Vector2(0, 24)
	box.add_child(space)

	play_button = make_button("Play", start_game)
	box.add_child(play_button)
	box.add_child(make_button("Settings", open_settings))
	box.add_child(make_button("Quit", quit_game))

	# the settings screen, hidden until the player opens it
	settings_panel = SettingsPanel.new()
	settings_panel.visible = false
	settings_panel.closed.connect(close_settings)
	center.add_child(settings_panel)

	# the whole menu fades in slowly
	modulate.a = 0.0
	var tween = create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 1.0)

	play_button.grab_focus()

# makes one button and connects it to a function
func make_button(label_text, action):
	var button = Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(280, 56)
	button.add_theme_font_size_override("font_size", 26)
	button.pressed.connect(action)
	return button

# reads the best time from the save file, 0 if there is none
func load_best_time():
	var config = ConfigFile.new()
	if config.load("user://deepvault.cfg") == OK:
		return config.get_value("time", "best", 0.0)
	return 0.0

# turns seconds into text like 01:05.3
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

func start_game():
	if game_scene == null:
		print("Put main.tscn in the Game Scene slot of the MainMenu")
		return
	get_tree().change_scene_to_packed(game_scene)

func quit_game():
	get_tree().quit()
