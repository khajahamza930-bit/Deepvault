extends Node3D

var coins = 0
var total_coins = 0
var player_health = 100
var battery = 100.0
var stamina = 100.0
var tired = false
var has_key = false
var game_over = false
var game_won = false

# becomes true when the walking map for the zombies is ready
var nav_ready = false

var coin_label = null
var health_bar = null
var battery_bar = null
var stamina_bar = null
var key_label = null
var message_label = null
var death_label = null
var win_label = null
var nav_region = null
var player = null

# the boss health bar and its name
var boss_bar = null
var boss_label = null

# counts the messages, so an old message does not hide a new one
var message_id = 0

# the red screen flash and the camera shake
var hit_flash = null
var camera = null
var shake_time = 0.0
var shake_power = 0.0

func _ready():
	# look for the labels by their names anywhere inside Main
	coin_label = find_child("CoinLabel", true, false)
	health_bar = find_child("HealthBar", true, false)
	death_label = find_child("DeathLabel", true, false)
	win_label = find_child("WinLabel", true, false)
	if coin_label == null:
		print("CoinLabel not found, check its name in the Scene panel")
	if death_label != null:
		death_label.visible = false
	if win_label != null:
		win_label.visible = false

	# add up the worth of everything in the coins group
	for item in get_tree().get_nodes_in_group("coins"):
		total_coins += item.worth
	update_label()

	var hud = find_child("HUD", true, false)
	if hud != null:
		# the battery bar, under the coin counter
		battery_bar = ProgressBar.new()
		battery_bar.max_value = 100
		battery_bar.value = battery
		battery_bar.show_percentage = false
		battery_bar.position = Vector2(10, 60)
		battery_bar.custom_minimum_size = Vector2(200, 16)
		hud.add_child(battery_bar)

		# the key text, under the battery bar
		key_label = Label.new()
		key_label.text = "Key: none"
		key_label.position = Vector2(10, 82)
		key_label.add_theme_font_size_override("font_size", 20)
		hud.add_child(key_label)

		# the stamina bar, in green, under the key text
		stamina_bar = ProgressBar.new()
		stamina_bar.max_value = 100
		stamina_bar.value = stamina
		stamina_bar.show_percentage = false
		stamina_bar.position = Vector2(10, 112)
		stamina_bar.custom_minimum_size = Vector2(200, 12)
		var green_fill = StyleBoxFlat.new()
		green_fill.bg_color = Color(0.2, 0.75, 0.25)
		stamina_bar.add_theme_stylebox_override("fill", green_fill)
		hud.add_child(stamina_bar)

		# the message text, near the bottom of the screen
		message_label = Label.new()
		message_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		message_label.offset_bottom = -90
		message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		message_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		message_label.add_theme_font_size_override("font_size", 28)
		message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		message_label.visible = false
		hud.add_child(message_label)

		# the boss name, at the top middle of the screen
		boss_label = Label.new()
		boss_label.text = "BOSS"
		boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		boss_label.add_theme_font_size_override("font_size", 22)
		boss_label.visible = false
		hud.add_child(boss_label)
		boss_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 8)

		# the boss health bar, in red, under the name
		boss_bar = ProgressBar.new()
		boss_bar.show_percentage = false
		boss_bar.custom_minimum_size = Vector2(520, 24)
		var red_fill = StyleBoxFlat.new()
		red_fill.bg_color = Color(0.75, 0.05, 0.05)
		boss_bar.add_theme_stylebox_override("fill", red_fill)
		boss_bar.visible = false
		hud.add_child(boss_bar)
		boss_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 40)

		# make the red layer for the hit flash, it starts invisible
		hit_flash = ColorRect.new()
		hit_flash.color = Color(1, 0, 0, 0)
		hit_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
		# the red layer must not block the mouse
		hit_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(hit_flash)

	# find the player and its camera, the camera is shaken with its offsets
	player = get_node_or_null("ProtoController")
	if player != null:
		camera = player.find_child("Camera3D", true, false)

	# build the walking map for the zombies, the dungeon is already placed
	nav_region = find_child("NavRegion", true, false)
	if nav_region != null:
		nav_region.bake_finished.connect(_on_nav_baked)
		nav_region.bake_navigation_mesh(true)
	else:
		print("NavRegion not found, zombies walk in straight lines")

func _process(delta):
	update_stamina(delta)
	update_shake(delta)

# sprinting uses stamina, resting gives it back
func update_stamina(delta):
	if player == null or game_over or game_won:
		return

	# is the player really moving?
	var flat_speed = Vector2(player.velocity.x, player.velocity.z).length()
	var moving = flat_speed > 1.0
	var wants_sprint = Input.is_action_pressed("sprint") and moving

	# a tired player must rest until the stamina is back to 30
	if tired and stamina >= 30.0:
		tired = false
	var can_run = not tired and stamina > 0.0

	# the controller only sprints when can_sprint is on
	player.can_sprint = can_run

	if wants_sprint and can_run:
		stamina -= 25.0 * delta
		if stamina <= 0.0:
			stamina = 0.0
			tired = true
			show_message("You are out of breath!", 1.5)
	else:
		stamina = min(100.0, stamina + 15.0 * delta)

	if stamina_bar != null:
		stamina_bar.value = stamina

func update_shake(delta):
	if camera == null:
		return
	if shake_time > 0:
		shake_time -= delta
		# move the camera a little in a random direction
		camera.h_offset = randf_range(-shake_power, shake_power)
		camera.v_offset = randf_range(-shake_power, shake_power)
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

func _on_nav_baked():
	nav_ready = true
	print("Zombie walking map is ready")

# the boss calls these three functions
func show_boss_bar(boss_name, max_health, health):
	if boss_bar == null:
		return
	boss_label.text = boss_name
	boss_bar.max_value = max_health
	boss_bar.value = health
	boss_label.visible = true
	boss_bar.visible = true

func update_boss_bar(health):
	if boss_bar != null:
		boss_bar.value = health

func hide_boss_bar():
	if boss_bar != null:
		boss_bar.visible = false
		boss_label.visible = false

# shows a short message near the bottom of the screen
func show_message(text, time):
	if message_label == null:
		return
	message_id += 1
	var my_id = message_id
	message_label.text = text
	message_label.visible = true
	await get_tree().create_timer(time).timeout
	# hide it only if no newer message was shown meanwhile
	if my_id == message_id:
		message_label.visible = false

# the key pickup calls this
func give_key():
	has_key = true
	if key_label != null:
		key_label.text = "Key: found"
	show_message("You found a key!", 2.5)

# shakes the camera for a short time
func shake(power, time):
	shake_power = power
	shake_time = time

# flashes the screen red and fades it out
func flash_screen():
	if hit_flash == null:
		return
	hit_flash.color.a = 0.35
	var tween = create_tween()
	tween.tween_property(hit_flash, "color:a", 0.0, 0.4)

# the flashlight calls this while it is on
func drain_battery(amount):
	battery = max(0.0, battery - amount)
	if battery_bar != null:
		battery_bar.value = battery

# a battery pickup calls this
func add_battery(amount):
	battery = min(100.0, battery + amount)
	if battery_bar != null:
		battery_bar.value = battery

# called by a coin or chest when the player picks it up
func add_coin(amount):
	coins += amount
	update_label()
	if coins >= total_coins:
		win_game()

func update_label():
	if coin_label != null:
		coin_label.text = "Coins: " + str(coins) + "/" + str(total_coins)

# a zombie calls this when it bites the player
func damage_player(amount):
	if game_over or game_won:
		return
	player_health = max(0, player_health - amount)
	if health_bar != null:
		health_bar.value = player_health
	# the bite effects
	flash_screen()
	shake(0.08, 0.25)
	if player_health <= 0:
		player_died()

# a health pickup calls this when the player takes it
func heal_player(amount):
	if game_over or game_won:
		return
	# health can never go above 100
	player_health = min(100, player_health + amount)
	if health_bar != null:
		health_bar.value = player_health

func player_died():
	game_over = true
	print("Player is dead")
	if player != null:
		player.can_move = false
	if death_label != null:
		death_label.visible = true
	# wait 2 seconds, then restart the level
	await get_tree().create_timer(2.0).timeout
	get_tree().reload_current_scene()

func win_game():
	# stop if the game is already over or already won
	if game_over or game_won:
		return
	game_won = true
	print("You found all the coins! YOU WIN")
	if player != null:
		player.can_move = false
	if win_label != null:
		win_label.visible = true
	# wait 3 seconds, then restart the level
	await get_tree().create_timer(3.0).timeout
	get_tree().reload_current_scene()
