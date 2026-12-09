class_name SettingsPanel
extends VBoxContainer

# the menus listen to these two signals
signal closed
signal changed

var sens_slider = null
var sens_value = null
var volume_slider = null
var volume_value = null

func _ready():
	add_theme_constant_override("separation", 16)
	custom_minimum_size = Vector2(520, 0)

	var title = Label.new()
	title.text = "SETTINGS"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 56)
	add_child(title)

	# the saved settings
	var settings = SettingsPanel.load_settings()

	# the mouse sensitivity slider, from 0.3x to 3x
	var sens_row = make_row("Mouse sensitivity", 0.3, 3.0, 0.1, settings["sensitivity"])
	sens_slider = sens_row[0]
	sens_value = sens_row[1]

	# the volume slider, from 0 to 100 percent
	var volume_row = make_row("Volume", 0.0, 1.0, 0.05, settings["volume"])
	volume_slider = volume_row[0]
	volume_value = volume_row[1]

	sens_slider.value_changed.connect(_on_slider_changed)
	volume_slider.value_changed.connect(_on_slider_changed)
	show_values()

	var back_button = Button.new()
	back_button.text = "Back"
	back_button.custom_minimum_size = Vector2(280, 52)
	back_button.add_theme_font_size_override("font_size", 24)
	back_button.pressed.connect(_on_back_pressed)
	add_child(back_button)

# makes one row: a name, a slider and a number
func make_row(name_text, min_value, max_value, step, start_value):
	var row = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)

	var name_label = Label.new()
	name_label.text = name_text
	name_label.custom_minimum_size = Vector2(200, 0)
	name_label.add_theme_font_size_override("font_size", 22)
	row.add_child(name_label)

	var slider = HSlider.new()
	slider.min_value = min_value
	slider.max_value = max_value
	slider.step = step
	slider.value = start_value
	slider.custom_minimum_size = Vector2(180, 30)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(slider)

	var value_label = Label.new()
	value_label.custom_minimum_size = Vector2(70, 0)
	value_label.add_theme_font_size_override("font_size", 22)
	row.add_child(value_label)

	add_child(row)
	return [slider, value_label]

func show_values():
	sens_value.text = "%.1fx" % sens_slider.value
	volume_value.text = str(int(volume_slider.value * 100)) + "%"

func _on_slider_changed(value):
	show_values()
	SettingsPanel.save_settings(sens_slider.value, volume_slider.value)
	SettingsPanel.apply_volume(volume_slider.value)
	changed.emit()

func _on_back_pressed():
	closed.emit()

# reads the settings from the save file, with normal values if there are none
static func load_settings():
	var config = ConfigFile.new()
	config.load("user://deepvault.cfg")
	return {
		"sensitivity": config.get_value("settings", "sensitivity", 1.0),
		"volume": config.get_value("settings", "volume", 0.8),
	}

# saves the settings, and keeps everything else in the file (the best time)
static func save_settings(sensitivity, volume):
	var config = ConfigFile.new()
	config.load("user://deepvault.cfg")
	config.set_value("settings", "sensitivity", sensitivity)
	config.set_value("settings", "volume", volume)
	config.save("user://deepvault.cfg")

# changes the volume of the whole game
static func apply_volume(volume):
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(volume, 0.0001)))
	AudioServer.set_bus_mute(0, volume <= 0.001)
