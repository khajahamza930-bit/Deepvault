extends Node3D

var coins = 0
var total_coins = 0
var coin_label = null

func _ready():
	# look for the label by its name anywhere inside Main
	coin_label = find_child("CoinLabel", true, false)
	if coin_label == null:
		print("CoinLabel not found, check its name in the Scene panel")

	# add up the worth of everything in the coins group
	for item in get_tree().get_nodes_in_group("coins"):
		total_coins += item.worth
	update_label()

# called by a coin or chest when the player picks it up
func add_coin(amount):
	coins += amount
	update_label()
	if coins >= total_coins:
		print("You found all the coins!")

func update_label():
	if coin_label != null:
		coin_label.text = "Coins: " + str(coins) + "/" + str(total_coins)
