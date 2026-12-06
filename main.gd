extends Node3D

var coins = 0
var total_coins = 0
var player_health = 100
var game_over = false
var game_won = false

var coin_label = null
var health_bar = null
var death_label = null
var win_label = null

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
