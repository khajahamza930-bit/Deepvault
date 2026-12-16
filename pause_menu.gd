extends CanvasLayer

var resume_button = null
var box = null
var settings_panel = null

func _ready():
	# this menu must keep working while the game is paused
	process_mode = Node.PROCESS_MODE_ALWAYS
	# draw it on top of everything else
	layer = 10

	# a dark see-through background over the whole screen
	var dim = ColorRect.new()
	dim.color = Color(0, 0, 0, 0.65)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	# a container that keeps its content in the middle of the screen
	var center = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	# a column for the title and the buttons
	box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title = Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	box.add_child(title)

	resume_button = make_button("Resume", resume)
	box.add_child(resume_button)
	box.add_child(make_button("Settings", open_settings))
	box.add_child(make_button("Restart", restart))
	box.add_child(make_button("Quit", quit_game))

	# the settings screen, hidden until the player opens it
	settings_panel = SettingsPanel.new()
	settings_panel.visible = false
	settings_panel.closed.connect(close_settings)
	# when a slider moves, the game uses the new value at once
	settings_panel.changed.connect(_on_settings_changed)
	center.add_child(settings_panel)

	# the menu is hidden until the player pauses
	visible = false

# makes one button and connects it to a function
func make_button(label_text, action):
	var button = Button.new()
	button.text = label_text
	button.custom_minimum_size = Vector2(260, 52)
	button.add_theme_font_size_override("font_size", 24)
	button.pressed.connect(action)
	return button

func _input(event: InputEvent) -> void:
	var escape_pressed := false

	if event is InputEventKey:
		escape_pressed = event.pressed and not event.echo and (event.keycode == KEY_ESCAPE or event.physical_keycode == KEY_ESCAPE)

	var cancel_pressed := InputMap.has_action("ui_cancel") and event.is_action_pressed("ui_cancel")

	if escape_pressed or cancel_pressed:
		if visible and settings_panel.visible:
			close_settings()
		else:
			toggle_pause()

		get_viewport().set_input_as_handled()

func toggle_pause():
	var main = get_tree().current_scene
	# no pause menu on the death or win screen
	if main.game_over or main.game_won:
		return
	if get_tree().paused:
		resume()
	else:
		pause()

func pause():
	get_tree().paused = true
	visible = true
	# always start on the pause menu, not on the settings
	settings_panel.visible = false
	box.visible = true
	# show the mouse so the buttons can be clicked
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	resume_button.grab_focus()

func resume():
	get_tree().paused = false
	visible = false
	# give the mouse back to the player
	var player = get_tree().current_scene.get_node_or_null("ProtoController")
	if player != null and player.has_method("capture_mouse"):
		player.capture_mouse()

func open_settings():
	box.visible = false
	settings_panel.visible = true

func close_settings():
	settings_panel.visible = false
	box.visible = true
	resume_button.grab_focus()

func _on_settings_changed():
	get_tree().current_scene.apply_settings()

func restart():
	get_tree().paused = false
	get_tree().reload_current_scene()

func quit_game():
	get_tree().quit()
