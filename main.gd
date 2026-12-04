extends Node3D

var coins = 0
var total_coins = 0

@onready var coin_label = $HUD/CoinLabel

func _ready():
	# count the coins placed in the level
	total_coins = get_tree().get_nodes_in_group("coins").size()
	update_label()

# called by a coin when the player picks it up
func add_coin():
	coins += 1
	update_label()
	if coins >= total_coins:
		print("You found all the coins!")

func update_label():
	coin_label.text = "Coins: " + str(coins) + "/" + str(total_coins)
