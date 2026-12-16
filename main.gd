
extends Node3D

const SECRET_DOOR_SOUND = preload("res://Audio/doorOpen_1.ogg")

const CHEST_OPEN_SOUND = preload("res://Audio/knifeSlice.ogg")
const TREASURE_REWARD_SOUND = preload("res://Audio/knifeSlice2.ogg")
const PLAYER_HURT_SOUND = preload("res://Audio/soundza-pain-grunt.wav")
const ZOMBIE_JUMPSCARE_SOUND = preload("res://Audio/sfxmint-monster-roar-01.wav")

# the red warning starts at this health
const LOW_HEALTH = 35

# the shield block
const BLOCK_DRAIN = 6.0
const BLOCK_COST = 15.0
const BLOCK_KEEP = 0.3

var coins = 0
var total_coins = 0
var player_health = 100
var battery = 100.0
var stamina = 100.0
var tired = false
var has_key = false
var game_over = false
var game_won = false
var boss_defeated = false

var blocking = false
var shield = null
var normal_speed = 0.0

var elapsed = 0.0
var best_time = 0.0

var sword_level = 1
var sword_damage = 1
var sword_reach = 3.0

var base_look_speed = 0.0

var darkness_timer = 0.0
var torch_message_shown = false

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

var boss_bar = null
var boss_label = null

var message_id = 0

var hit_flash = null
var hit_flash_tween = null
var camera = null
var shake_time = 0.0
var shake_power = 0.0
var shake_duration = 0.0
var zombie_jumpscare_cooldown = 0.0

var bob_phase = 0.0
var bob_amount = 0.0

var low_health_material = null
var pulse_time = 0.0

# Secret mechanism
var secret_mechanism_activated = false

# Legendary treasure
var legendary_treasure_area: Area3D = null
var legendary_treasure_chest: Node3D = null
var treasure_nearby = false
var treasure_claimed = false


func _ready():
	var ambience_stream: AudioStreamOggVorbis = preload("res://Audio/dungeon-ambience.ogg")
	ambience_stream.loop = true

	var ambience_player = AudioStreamPlayer.new()
	ambience_player.name = "DungeonAmbience"
	ambience_player.stream = ambience_stream
	ambience_player.volume_db = -18.0
	add_child(ambience_player)
	ambience_player.play()
	coin_label = find_child("CoinLabel", true, false)
	health_bar = find_child("HealthBar", true, false)

	# HUD visual layout styling
	if coin_label != null:
		coin_label.position = Vector2(18, 18)
		coin_label.add_theme_color_override("font_color", Color(1.0, 0.78, 0.25))
		coin_label.add_theme_font_size_override("font_size", 24)

	if health_bar != null:
		health_bar.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		health_bar.offset_left = -218
		health_bar.offset_top = 18
		health_bar.offset_right = -18
		health_bar.offset_bottom = 44
		health_bar.custom_minimum_size = Vector2(200, 26)

		var health_background = StyleBoxFlat.new()
		health_background.bg_color = Color(0.08, 0.08, 0.10, 0.9)
		health_bar.add_theme_stylebox_override("background", health_background)

		var health_fill = StyleBoxFlat.new()
		health_fill.bg_color = Color(0.8, 0.08, 0.08)
		health_bar.add_theme_stylebox_override("fill", health_fill)
	death_label = find_child("DeathLabel", true, false)
	win_label = find_child("WinLabel", true, false)

	if coin_label == null:
		print("CoinLabel not found, check its name in the Scene panel")

	if death_label != null:
		death_label.visible = false

	if win_label != null:
		win_label.visible = false

	for item in get_tree().get_nodes_in_group("coins"):
		total_coins += item.worth

	update_label()

	var config = ConfigFile.new()
	if config.load("user://deepvault.cfg") == OK:
		best_time = config.get_value("time", "best", 0.0)

	var hud = find_child("HUD", true, false)

	if hud != null:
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

		battery_bar = ProgressBar.new()
		battery_bar.max_value = 100
		battery_bar.value = battery
		battery_bar.show_percentage = false
		battery_bar.position = Vector2(18, 60)
		battery_bar.custom_minimum_size = Vector2(200, 16)
		hud.add_child(battery_bar)

		key_label = Label.new()
		key_label.text = "Key: none"
		key_label.position = Vector2(18, 82)
		key_label.add_theme_font_size_override("font_size", 20)
		hud.add_child(key_label)

		stamina_bar = ProgressBar.new()
		stamina_bar.max_value = 100
		stamina_bar.value = stamina
		stamina_bar.show_percentage = false
		stamina_bar.position = Vector2(18, 112)
		stamina_bar.custom_minimum_size = Vector2(200, 12)

		var green_fill = StyleBoxFlat.new()
		green_fill.bg_color = Color(0.2, 0.75, 0.25)
		stamina_bar.add_theme_stylebox_override("fill", green_fill)
		hud.add_child(stamina_bar)

		time_label = Label.new()
		time_label.text = "Time: 00:00.0\nBest: --:--.-"
		time_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		time_label.add_theme_font_size_override("font_size", 22)
		time_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		time_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
		time_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(time_label)
		time_label.set_anchors_and_offsets_preset(
			Control.PRESET_BOTTOM_RIGHT,
			Control.PRESET_MODE_MINSIZE,
			12
		)

		minimap = Minimap.new()
		hud.add_child(minimap)
		minimap.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
		minimap.offset_left = 12.0
		minimap.offset_top = -147.2
		minimap.offset_right = 261.6
		minimap.offset_bottom = -12.0

		message_label = Label.new()
		message_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		message_label.offset_bottom = -90
		message_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		message_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
		message_label.add_theme_font_size_override("font_size", 28)
		message_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		message_label.visible = false
		hud.add_child(message_label)

		boss_label = Label.new()
		boss_label.text = "BOSS"
		boss_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		boss_label.add_theme_font_size_override("font_size", 22)
		boss_label.visible = false
		hud.add_child(boss_label)
		boss_label.set_anchors_and_offsets_preset(
			Control.PRESET_CENTER_TOP,
			Control.PRESET_MODE_MINSIZE,
			8
		)

		boss_bar = ProgressBar.new()
		boss_bar.show_percentage = false
		boss_bar.custom_minimum_size = Vector2(520, 24)

		var red_fill = StyleBoxFlat.new()
		red_fill.bg_color = Color(0.75, 0.05, 0.05)
		boss_bar.add_theme_stylebox_override("fill", red_fill)
		boss_bar.visible = false
		hud.add_child(boss_bar)
		boss_bar.set_anchors_and_offsets_preset(
			Control.PRESET_CENTER_TOP,
			Control.PRESET_MODE_MINSIZE,
			40
		)

		hit_flash = ColorRect.new()
		hit_flash.color = Color(1, 0, 0, 0)
		hit_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
		hit_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hud.add_child(hit_flash)

	player = get_node_or_null("ProtoController")

	if player != null:
		camera = player.find_child("Camera3D", true, false)

		if "base_speed" in player:
			normal_speed = player.base_speed

	# Set up legendary treasure interaction
	legendary_treasure_area = get_node_or_null("LegendaryTreasureArea")
	legendary_treasure_chest = get_node_or_null("LegendaryTreasureChest")

	if legendary_treasure_area != null:
		if not legendary_treasure_area.body_entered.is_connected(
			_on_legendary_treasure_body_entered
		):
			legendary_treasure_area.body_entered.connect(
				_on_legendary_treasure_body_entered
			)

		if not legendary_treasure_area.body_exited.is_connected(
			_on_legendary_treasure_body_exited
		):
			legendary_treasure_area.body_exited.connect(
				_on_legendary_treasure_body_exited
			)
	else:
		push_error("LegendaryTreasureArea node was not found.")

	if legendary_treasure_chest == null:
		push_error("LegendaryTreasureChest node was not found.")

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

	apply_settings()

	nav_region = find_child("NavRegion", true, false)

	if nav_region != null:
		nav_region.bake_finished.connect(_on_nav_baked)
		nav_region.bake_navigation_mesh(true)
	else:
		print("NavRegion not found, zombies walk in straight lines")


func apply_settings():
	var settings = SettingsPanel.load_settings()
	SettingsPanel.apply_volume(settings["volume"])

	if player == null:
		return

	if not ("look_speed" in player):
		print("The controller has no look_speed setting")
		return

	if base_look_speed == 0.0:
		base_look_speed = player.look_speed

	player.look_speed = base_look_speed * settings["sensitivity"]


func _process(delta):
	if zombie_jumpscare_cooldown > 0.0:
		zombie_jumpscare_cooldown = max(0.0, zombie_jumpscare_cooldown - delta)

	update_timer(delta)
	update_block(delta)
	update_stamina(delta)
	update_camera(delta)
	update_darkness(delta)
	update_low_health(delta)
	update_legendary_treasure()

func update_block(delta):
	var can_block = not tired and stamina > 0.0 and not game_over and not game_won
	blocking = Input.is_action_pressed("block") and can_block

	if shield != null:
		var target = Vector3(-0.35, -0.9, -0.5)

		if blocking:
			target = Vector3(-0.12, -0.12, -0.5)

		shield.position = shield.position.lerp(target, delta * 14.0)

	if player != null and normal_speed > 0.0:
		if blocking:
			player.base_speed = normal_speed * 0.5
		else:
			player.base_speed = normal_speed


func update_low_health(delta):
	if low_health_material == null:
		return

	var strength = 0.0

	if game_over:
		strength = 1.0
	elif not game_won and player_health <= LOW_HEALTH:
		pulse_time += delta
		var danger = float(LOW_HEALTH - player_health) / LOW_HEALTH
		strength = (0.35 + 0.65 * danger) * (0.6 + 0.4 * sin(pulse_time * 6.0))
		strength = clamp(strength, 0.0, 1.0)

	low_health_material.set_shader_parameter("strength", strength)


func update_camera(delta):
	if camera == null:
		return

	var flat_speed = 0.0
	var on_floor = false

	if player != null:
		flat_speed = Vector2(player.velocity.x, player.velocity.z).length()
		on_floor = player.is_on_floor()

	var target_bob = 0.0

	if on_floor and flat_speed > 1.0 and not game_over and not game_won:
		target_bob = clamp(flat_speed / 6.0, 0.5, 1.3)

	bob_amount = lerp(bob_amount, target_bob, delta * 8.0)
	bob_phase += delta * flat_speed * 1.4

	var offset_y = sin(bob_phase * 2.0) * 0.035 * bob_amount
	var offset_x = sin(bob_phase) * 0.02 * bob_amount

	if shake_time > 0.0:
		shake_time = max(0.0, shake_time - delta)
		var shake_ratio = clamp(shake_time / max(shake_duration, 0.001), 0.0, 1.0)
		var current_shake = shake_power * pow(shake_ratio, 1.5)
		offset_x += randf_range(-current_shake, current_shake)
		offset_y += randf_range(-current_shake, current_shake)
	else:
		shake_power = 0.0
		shake_duration = 0.0

	camera.h_offset = offset_x
	camera.v_offset = offset_y


func update_darkness(delta):
	if player == null or game_over or game_won:
		return

	if elapsed < 20.0:
		return

	darkness_timer -= delta

	if darkness_timer > 0:
		return

	darkness_timer = 1.0

	var dark_count = 0
	var near_torches = []

	for torch in get_tree().get_nodes_in_group("torch_lights"):
		if not torch.is_lit():
			dark_count += 1
		else:
			var distance = torch.global_position.distance_to(player.global_position)

			if distance < 7.0:
				near_torches.append(torch)

	if dark_count >= 5 or near_torches.is_empty():
		return

	if randf() < 0.10:
		var chosen = near_torches.pick_random()
		chosen.go_out(40.0)

		if not torch_message_shown:
			torch_message_shown = true
			show_message("A torch goes out...", 2.5)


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


func format_time(seconds_total):
	var minutes = int(seconds_total / 60.0)
	var seconds = seconds_total - minutes * 60
	return "%02d:%04.1f" % [minutes, seconds]


func save_best_time():
	var config = ConfigFile.new()
	config.load("user://deepvault.cfg")
	config.set_value("time", "best", best_time)
	config.save("user://deepvault.cfg")


func update_stamina(delta):
	if player == null or game_over or game_won:
		return

	var flat_speed = Vector2(player.velocity.x, player.velocity.z).length()
	var moving = flat_speed > 1.0
	var wants_sprint = Input.is_action_pressed("sprint") and moving and not blocking

	if tired and stamina >= 30.0:
		tired = false

	var can_run = not tired and stamina > 0.0 and not blocking
	player.can_sprint = can_run

	if blocking:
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


func upgrade_sword():
	sword_level += 1
	sword_damage = sword_level
	sword_reach = 3.0 + 0.4 * (sword_level - 1)
	show_message("Sword upgraded! Level " + str(sword_level), 2.5)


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


func show_message(text, time):
	if message_label == null:
		return

	message_id += 1
	var my_id = message_id

	message_label.text = text
	message_label.visible = true

	await get_tree().create_timer(time).timeout

	if my_id == message_id:
		message_label.visible = false


func give_key():
	has_key = true

	if key_label != null:
		key_label.text = "Key: found"

	show_message("You found a key!", 2.5)


func shake(power, time):
	shake_power = power
	shake_time = time
	shake_duration = time

func flash_screen(intensity = 0.35, fade_time = 0.4):
	if hit_flash == null:
		return

	if hit_flash_tween != null and hit_flash_tween.is_running():
		hit_flash_tween.kill()

	hit_flash.color.a = intensity
	hit_flash_tween = create_tween()
	hit_flash_tween.tween_property(hit_flash, "color:a", 0.0, fade_time)


func drain_battery(amount):
	battery = max(0.0, battery - amount)

	if battery_bar != null:
		battery_bar.value = battery


func add_battery(amount):
	battery = min(100.0, battery + amount)

	if battery_bar != null:
		battery_bar.value = battery


func add_coin(amount):
	coins += amount
	update_label()

func update_label():
	if coin_label != null:
		coin_label.text = "Coins: " + str(coins) + "/" + str(total_coins)


func trigger_zombie_jumpscare():
	if game_over or game_won or zombie_jumpscare_cooldown > 0.0:
		return

	zombie_jumpscare_cooldown = 0.85
	play_game_sound(ZOMBIE_JUMPSCARE_SOUND, -8.0)
	flash_screen(0.62, 0.48)
	shake(0.24, 0.52)

func damage_player(amount, can_block = true):
	if game_over or game_won:
		return

	var final_damage = amount

	if blocking and can_block:
		if stamina >= BLOCK_COST:
			stamina -= BLOCK_COST
			final_damage = int(amount * BLOCK_KEEP)
			shake(0.04, 0.12)
			show_message("Blocked!", 0.5)
		else:
			stamina = 0.0
			tired = true
			blocking = false
			show_message("Your guard breaks!", 1.5)

	player_health = max(0, player_health - final_damage)
	if final_damage > 0:
		play_game_sound(PLAYER_HURT_SOUND)

	if health_bar != null:
		health_bar.value = player_health

	flash_screen()
	shake(0.08, 0.25)

	if player_health <= 0:
		player_died()


func heal_player(amount):
	if game_over or game_won:
		return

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

	await get_tree().create_timer(2.0).timeout
	get_tree().reload_current_scene()


func on_boss_defeated() -> void:
	if boss_defeated:
		return

	boss_defeated = true
	print("BRUTE KING DEFEATED!")
	show_message("BRUTE KING DEFEATED!", 3.0)
	check_victory_conditions()


func check_victory_conditions() -> void:
	if boss_defeated and treasure_claimed:
		win_game()


func win_game() -> void:
	if game_over or game_won:
		return

	game_won = true
	print("DEEPVAULT CONQUERED! Time: ", format_time(elapsed))

	if player != null:
		player.can_move = false
		player.release_mouse()
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)

	var new_best = false

	if best_time <= 0 or elapsed < best_time:
		best_time = elapsed
		new_best = true
		save_best_time()

	update_time_label()
	create_victory_screen(new_best)


func create_victory_screen(new_best: bool) -> void:
	var hud = find_child("HUD", true, false)

	if hud == null:
		if win_label != null:
			win_label.text = "DEEPVAULT CONQUERED!\nTime: " + format_time(elapsed)
			win_label.visible = true
		print("HUD not found. Displaying basic victory label.")
		return

	var overlay = Control.new()
	overlay.name = "VictoryScreen"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	hud.add_child(overlay)

	var background = ColorRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.color = Color(0.015, 0.02, 0.035, 0.96)
	background.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.add_child(background)

	var center = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 430)

	var panel_style = StyleBoxFlat.new()
	panel_style.bg_color = Color(0.055, 0.07, 0.09, 1.0)
	panel_style.border_color = Color(0.65, 0.48, 0.20, 1.0)
	panel_style.set_border_width_all(2)
	panel_style.set_corner_radius_all(14)
	panel_style.content_margin_left = 38
	panel_style.content_margin_right = 38
	panel_style.content_margin_top = 32
	panel_style.content_margin_bottom = 32
	panel.add_theme_stylebox_override("panel", panel_style)
	center.add_child(panel)

	var layout = VBoxContainer.new()
	layout.add_theme_constant_override("separation", 18)
	panel.add_child(layout)

	var title = Label.new()
	title.text = "DEEPVAULT CONQUERED"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 36)
	title.add_theme_color_override("font_color", Color(0.88, 0.69, 0.31))
	layout.add_child(title)

	var subtitle = Label.new()
	subtitle.text = "The Brute King has fallen.\nThe Legendary Treasure is yours."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 19)
	subtitle.add_theme_color_override("font_color", Color(0.85, 0.87, 0.90))
	layout.add_child(subtitle)

	var stats = Label.new()
	stats.text = "COMPLETION TIME\n" + format_time(elapsed) + "\n\nCOINS COLLECTED\n" + str(coins) + " / " + str(total_coins)
	stats.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stats.add_theme_font_size_override("font_size", 23)
	stats.add_theme_color_override("font_color", Color(0.92, 0.92, 0.92))
	layout.add_child(stats)

	var best_label = Label.new()
	if new_best:
		best_label.text = "NEW BEST TIME!"
	else:
		best_label.text = "Best time: " + format_time(best_time)
	best_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	best_label.add_theme_font_size_override("font_size", 18)
	best_label.add_theme_color_override("font_color", Color(0.45, 0.85, 0.55))
	layout.add_child(best_label)

	var buttons = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 20)
	layout.add_child(buttons)

	var play_button = Button.new()
	play_button.text = "PLAY AGAIN"
	play_button.custom_minimum_size = Vector2(190, 48)
	play_button.pressed.connect(restart_after_victory)
	buttons.add_child(play_button)

	var menu_button = Button.new()
	menu_button.text = "MAIN MENU"
	menu_button.custom_minimum_size = Vector2(190, 48)
	menu_button.pressed.connect(return_to_main_menu)
	buttons.add_child(menu_button)


func restart_after_victory() -> void:
	get_tree().reload_current_scene()


func return_to_main_menu() -> void:
	get_tree().change_scene_to_file("res://Scenes/main_menu.tscn")

func play_game_sound(sound: AudioStream, volume_db: float = -5.0) -> void:
	var audio = AudioStreamPlayer.new()
	audio.stream = sound
	audio.volume_db = volume_db
	add_child(audio)
	audio.finished.connect(audio.queue_free)
	audio.play()
	# LEGENDARY TREASURE

func _on_legendary_treasure_body_entered(body: Node3D) -> void:
	if body != player:
		return

	if treasure_claimed:
		return

	treasure_nearby = true
	show_message("Press E to open the legendary chest!", 3.0)
	print("Player entered legendary treasure area.")


func _on_legendary_treasure_body_exited(body: Node3D) -> void:
	if body != player:
		return

	treasure_nearby = false
	print("Player left legendary treasure area.")


func update_legendary_treasure() -> void:
	if not treasure_nearby:
		return

	if treasure_claimed or game_over or game_won:
		return

	if Input.is_action_just_pressed("interact"):
		treasure_claimed = true
		play_game_sound(CHEST_OPEN_SOUND)
		play_game_sound(TREASURE_REWARD_SOUND)

		print("LEGENDARY TREASURE CLAIMED!")

		if legendary_treasure_chest != null:
			legendary_treasure_chest.visible = false
			legendary_treasure_chest.collision_layer = 0
			legendary_treasure_chest.collision_mask = 0

		upgrade_sword()

		show_message(
			"LEGENDARY TREASURE DISCOVERED!\nSword upgraded to Level " + str(sword_level),
			4.0
		)
		check_victory_conditions()


# SECRET MECHANISM

func _on_secret_pressure_plate_body_entered(body: Node3D) -> void:
	if body != player:
		return

	if secret_mechanism_activated:
		return

	secret_mechanism_activated = true

	print("SECRET MECHANISM ACTIVATED!")
	show_message("A hidden stone door is opening!", 3.0)

	var door_animation = get_node_or_null("SecretMechanism/SecretDoorAnimation")

	if door_animation != null:
		play_game_sound(SECRET_DOOR_SOUND)
		door_animation.play("open_secret_door")
		await door_animation.animation_finished

		var door_collision = get_node_or_null("SecretMechanism/SecretDoor/DoorBody/DoorCollision")

		if door_collision is CollisionShape3D:
			door_collision.set_deferred("disabled", true)
			print("SECRET DOOR COLLISION DISABLED!")
		else:
			push_error("Secret door collision was not found.")
	else:
		push_error("SecretDoorAnimation node was not found.")
