extends Node3D

# the red warning starts at this health
const LOW_HEALTH = 35

# the shield block
const BLOCK_DRAIN = 6.0      # stamina lost per second while the shield is up
const BLOCK_COST = 15.0      # stamina lost for every blocked bite
const BLOCK_KEEP = 0.3       # a blocked bite does 30 percent of its damage

var coins = 0
var total_coins = 0
var player_health = 100
var battery = 100.0
var stamina = 100.0
var tired = false
var has_key = false
var game_over = false
var game_won = false

# true while the player holds the shield up
var blocking = false
var shield = null
var normal_speed = 0.0

# the run timer and the best time, in seconds (0 = no best time yet)
var elapsed = 0.0
var best_time = 0.0

# the sword gets stronger with every upgrade gem
var sword_level = 1
var sword_damage = 1
var sword_reach = 3.0

# the normal mouse speed of the controller, before the sensitivity setting
var base_look_speed = 0.0

# torches that go out when the player walks by
var darkness_timer = 0.0
var torch_message_shown = false

# becomes true when the walking map for the zombies is ready
var nav_ready = false

var coin_label = null
var health_bar = null
var battery_bar = null
var stamina_bar = null
var key_label = null
var time_label = null
var message_label = null
var death_label = null
var win_label = null
var nav_region = null
var player = null
var minimap = null

# the boss health bar and its name
var boss_bar = null
var boss_label = null

# counts the messages, so an old message does not hide a new one
var message_id = 0

# the red screen flash and the camera effects
var hit_flash = null
var camera = null
var shake_time = 0.0
var shake_power = 0.0

# the head bob while walking
var bob_phase = 0.0
var bob_amount = 0.0

# the red edges of the screen when the health is low
var low_health_material = null
var pulse_time = 0.0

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

	# load the best time from the save file, if there is one
	var config = ConfigFile.new()
	if config.load("user://deepvault.cfg") == OK:
		best_time = config.get_value("time", "best", 0.0)

	var hud = find_child("HUD", true, false)
	if hud != null:
		# the red edges for low health, they are drawn first, under everything else
		var low_health_rect = ColorRect.new()
		low_health_rect.color = Color(0, 0, 0, 0)
		low_health_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		low_health_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var shader = Shader.new()
		shader.code = """
shader_type canvas_item;
uniform float strength : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 from_middle = UV - vec2(0.5);
	float distance_out = length(from_middle) * 1.6;
	float edge = smoothstep(0.35, 1.0, distance_out);
	COLOR = vec4(0.7, 0.0, 0.0, edge * strength);
}
"""
		low_health_material = ShaderMaterial.new()
		low_health_material.shader = shader
		low_health_rect.material = low_health_material
		hud.add_child(low_health_rect)
		hud.move_child(low_health_rect, 0)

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

		# the timer text, in the bottom right corner
		time_label = Label.new()
		time_label.text = "Time: 00:00.0\nBest: --:--.-"
		time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		time_label.add_theme_font_size_override("font_size", 22)
		time_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		time_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
		time_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(time_label)
		time_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 12)

		# the minimap, in the bottom left corner
		minimap = Minimap.new()
		hud.add_child(minimap)
		minimap.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 12)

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

	# find the player and its camera, the camera moves with its offsets
	player = get_node_or_null("ProtoController")
	if player != null:
		camera = player.find_child("Camera3D", true, false)
		# remember the normal walking speed, the shield slows the player down
		if "base_speed" in player:
			normal_speed = player.base_speed

	# build the shield, it hangs on the camera and starts below the screen
	if camera != null:
		shield = MeshInstance3D.new()
		var plate = BoxMesh.new()
		plate.size = Vector3(0.55, 0.75, 0.05)
		var steel = StandardMaterial3D.new()
		steel.albedo_color = Color(0.4, 0.43, 0.5)
		steel.metallic = 0.7
		steel.roughness = 0.4
		plate.material = steel
		shield.mesh = plate
		shield.position = Vector3(-0.35, -0.9, -0.5)
		camera.add_child(shield)

	# use the saved mouse sensitivity and volume
	apply_settings()

	# build the walking map for the zombies, the dungeon is already placed
	nav_region = find_child("NavRegion", true, false)
	if nav_region != null:
		nav_region.bake_finished.connect(_on_nav_baked)
		nav_region.bake_navigation_mesh(true)
	else:
		print("NavRegion not found, zombies walk in straight lines")

# applies the saved settings, the pause menu calls this too
func apply_settings():
	var settings = SettingsPanel.load_settings()
	SettingsPanel.apply_volume(settings["volume"])
	if player == null:
		return
	if not ("look_speed" in player):
		print("The controller has no look_speed setting")
		return
	# remember the normal mouse speed the first time
	if base_look_speed == 0.0:
		base_look_speed = player.look_speed
	player.look_speed = base_look_speed * settings["sensitivity"]

func _process(delta):
	update_timer(delta)
	update_block(delta)
	update_stamina(delta)
	update_camera(delta)
	update_darkness(delta)
	update_low_health(delta)

# holding the right mouse button raises the shield
func update_block(delta):
	# the shield can only be raised with some stamina left
	var can_block = not tired and stamina > 0.0 and not game_over and not game_won
	blocking = Input.is_action_pressed("block") and can_block

	# the shield slides up and down in front of the camera
	if shield != null:
		var target = Vector3(-0.35, -0.9, -0.5)
		if blocking:
			target = Vector3(-0.12, -0.12, -0.5)
		shield.position = shield.position.lerp(target, delta * 14.0)

	# the player walks slower with the shield up
	if player != null and normal_speed > 0.0:
		if blocking:
			player.base_speed = normal_speed * 0.5
		else:
			player.base_speed = normal_speed

# the red edges get stronger and pulse like a heartbeat when health is low
func update_low_health(delta):
	if low_health_material == null:
		return
	var strength = 0.0
	if game_over:
		# on the death screen the red edges stay full
		strength = 1.0
	elif not game_won and player_health <= LOW_HEALTH:
		pulse_time += delta
		# 0 at the start of the warning, 1 when the health is zero
		var danger = float(LOW_HEALTH - player_health) / LOW_HEALTH
		# a slow pulse, and the lower the health the stronger the red
		strength = (0.35 + 0.65 * danger) * (0.6 + 0.4 * sin(pulse_time * 6.0))
		strength = clamp(strength, 0.0, 1.0)
	low_health_material.set_shader_parameter("strength", strength)

# the head bob and the shake move the camera together
func update_camera(delta):
	if camera == null:
		return

	# how fast the player moves on the floor
	var flat_speed = 0.0
	var on_floor = false
	if player != null:
		flat_speed = Vector2(player.velocity.x, player.velocity.z).length()
		on_floor = player.is_on_floor()

	# the bob is strong while walking, and it fades out when standing still
	var target_bob = 0.0
	if on_floor and flat_speed > 1.0 and not game_over and not game_won:
		target_bob = clamp(flat_speed / 6.0, 0.5, 1.3)
	bob_amount = lerp(bob_amount, target_bob, delta * 8.0)
	bob_phase += delta * flat_speed * 1.4

	# up and down twice for every sway left and right
	var offset_y = sin(bob_phase * 2.0) * 0.035 * bob_amount
	var offset_x = sin(bob_phase) * 0.02 * bob_amount

	# the shake is added on top
	if shake_time > 0:
		shake_time -= delta
		offset_x += randf_range(-shake_power, shake_power)
		offset_y += randf_range(-shake_power, shake_power)

	camera.h_offset = offset_x
	camera.v_offset = offset_y

# sometimes a torch near the player goes out
func update_darkness(delta):
	if player == null or game_over or game_won:
		return
	# the first 20 seconds are always safe
	if elapsed < 20.0:
		return
	# only check once every second
	darkness_timer -= delta
	if darkness_timer > 0:
		return
	darkness_timer = 1.0

	# count the dark torches and collect the burning torches close to the player
	var dark_count = 0
	var near_torches = []
	for torch in get_tree().get_nodes_in_group("torch_lights"):
		if not torch.is_lit():
			dark_count += 1
		else:
			var distance = torch.global_position.distance_to(player.global_position)
			if distance < 7.0:
				near_torches.append(torch)

	# no more than 5 dark torches at the same time
	if dark_count >= 5 or near_torches.is_empty():
		return

	# each second there is a 10 percent chance that one torch goes out
	if randf() < 0.10:
		var chosen = near_torches.pick_random()
		chosen.go_out(40.0)
		# the message shows only the first time
		if not torch_message_shown:
			torch_message_shown = true
			show_message("A torch goes out...", 2.5)

# the clock counts up until the player dies or wins
func update_timer(delta):
	if game_over or game_won:
		return
	elapsed += delta
	update_time_label()

func update_time_label():
	if time_label == null:
		return
	var best_text = "--:--.-"
	if best_time > 0:
		best_text = format_time(best_time)
	time_label.text = "Time: " + format_time(elapsed) + "\nBest: " + best_text

# turns seconds into text like 01:05.3
func format_time(seconds_total):
	var minutes = int(seconds_total / 60.0)
	var seconds = seconds_total - minutes * 60
	return "%02d:%04.1f" % [minutes, seconds]

# saves the best time, and keeps the settings that are in the same file
func save_best_time():
	var config = ConfigFile.new()
	config.load("user://deepvault.cfg")
	config.set_value("time", "best", best_time)
	config.save("user://deepvault.cfg")

# sprinting and the shield use stamina, resting gives it back
func update_stamina(delta):
	if player == null or game_over or game_won:
		return

	# is the player really moving?
	var flat_speed = Vector2(player.velocity.x, player.velocity.z).length()
	var moving = flat_speed > 1.0
	# no sprinting with the shield up
	var wants_sprint = Input.is_action_pressed("sprint") and moving and not blocking

	# a tired player must rest until the stamina is back to 30
	if tired and stamina >= 30.0:
		tired = false
	var can_run = not tired and stamina > 0.0 and not blocking

	# the controller only sprints when can_sprint is on
	player.can_sprint = can_run

	if blocking:
		# holding the shield up slowly uses stamina
		stamina -= BLOCK_DRAIN * delta
		if stamina <= 0.0:
			stamina = 0.0
			tired = true
			show_message("Your arms are tired!", 1.5)
	elif wants_sprint and can_run:
		stamina -= 25.0 * delta
		if stamina <= 0.0:
			stamina = 0.0
			tired = true
			show_message("You are out of breath!", 1.5)
	else:
		stamina = min(100.0, stamina + 15.0 * delta)

	if stamina_bar != null:
		stamina_bar.value = stamina

func _on_nav_baked():
	nav_ready = true
	print("Zombie walking map is ready")

# the upgrade gem calls this
func upgrade_sword():
	sword_level += 1
	sword_damage = sword_level
	sword_reach = 3.0 + 0.4 * (sword_level - 1)
	show_message("Sword upgraded! Level " + str(sword_level), 2.5)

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

# a zombie or a trap calls this, the shield can only block what can_block allows
func damage_player(amount, can_block = true):
	if game_over or game_won:
		return

	var final_damage = amount
	if blocking and can_block:
		if stamina >= BLOCK_COST:
			# the shield takes the bite, it costs stamina
			stamina -= BLOCK_COST
			final_damage = int(amount * BLOCK_KEEP)
			shake(0.04, 0.12)
			show_message("Blocked!", 0.5)
		else:
			# not enough stamina, the guard breaks and the bite hits in full
			stamina = 0.0
			tired = true
			blocking = false
			show_message("Your guard breaks!", 1.5)

	player_health = max(0, player_health - final_damage)
	if health_bar != null:
		health_bar.value = player_health
	# the hit effects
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
	print("You found all the coins! YOU WIN, time: ", format_time(elapsed))
	if player != null:
		player.can_move = false

	# is this the fastest win so far?
	var new_best = false
	if best_time <= 0 or elapsed < best_time:
		best_time = elapsed
		new_best = true
		save_best_time()
	update_time_label()

	# show the win text with the time
	if win_label != null:
		win_label.text = "YOU WIN\nTime: " + format_time(elapsed)
		if new_best:
			win_label.text += "\nNEW BEST TIME!"
		win_label.visible = true
	# wait 4 seconds, then restart the level
	await get_tree().create_timer(4.0).timeout
	get_tree().reload_current_scene()
