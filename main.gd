extends Node3D

# drag your sound files into these slots in the Inspector
@export var swing_sound: AudioStream
@export var growl_sound: AudioStream
@export var hurt_sound: AudioStream
@export var hum_sound: AudioStream

var coins = 0
var total_coins = 0
var player_health = 100
var game_over = false
var game_won = false

# becomes true when the walking map for the zombies is ready
var nav_ready = false

var coin_label = null
var health_bar = null
var death_label = null
var win_label = null
var hum_player = null
var nav_region = null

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

	# the background hum plays all the time
	if hum_sound != null:
		hum_player = AudioStreamPlayer.new()
		hum_player.stream = hum_sound
		hum_player.volume_db = -12
		add_child(hum_player)
		# when the hum ends, play it again
		hum_player.finished.connect(hum_player.play)
		hum_player.play()

	# build the walking map for the zombies, the dungeon is already placed
	nav_region = find_child("NavRegion", true, false)
	if nav_region != null:
		nav_region.bake_finished.connect(_on_nav_baked)
		nav_region.bake_navigation_mesh(true)
	else:
		print("NavRegion not found, zombies walk in straight lines")

func _on_nav_baked():
	nav_ready = true
	print("Zombie walking map is ready")

# plays a sound that you hear the same everywhere
func play_sound(sound):
	if sound == null:
		return
	var sound_player = AudioStreamPlayer.new()
	sound_player.stream = sound
	add_child(sound_player)
	# remove the player when the sound ends
	sound_player.finished.connect(sound_player.queue_free)
	sound_player.play()

# plays a sound at a spot in the world, so you hear where it comes from
func play_sound_at(sound, spot):
	if sound == null:
		return
	var sound_player = AudioStreamPlayer3D.new()
	sound_player.stream = sound
	add_child(sound_player)
	sound_player.global_position = spot
	sound_player.finished.connect(sound_player.queue_free)
	sound_player.play()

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
	if player_health <= 0:
		player_died()

func player_died():
	game_over = true
	print("Player is dead")
	var player = get_node_or_null("ProtoController")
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
	var player = get_node_or_null("ProtoController")
	if player != null:
		player.can_move = false
	if win_label != null:
		win_label.visible = true
	# wait 3 seconds, then restart the level
	await get_tree().create_timer(3.0).timeout
	get_tree().reload_current_scene()
