extends CanvasLayer

var resume_button = null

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

	# a column for the title and the three buttons
	var box = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	center.add_child(box)

	var title = Label.new()
	title.text = "PAUSED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 64)
	box.add_child(title)

	resume_button = make_button("Resume", resume)
	box.add_child(resume_button)
	box.add_child(make_button("Restart", restart))
	box.add_child(make_button("Quit", quit_game))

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

func _input(event):
	# the Esc key opens and closes the menu
	if event.is_action_pressed("ui_cancel"):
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

func restart():
	get_tree().paused = false
	get_tree().reload_current_scene()

func quit_game():
	get_tree().quit()
