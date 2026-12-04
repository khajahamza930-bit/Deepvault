extends Area3D

func _ready():
	# main.gd counts everything in the coins group
	add_to_group("coins")
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _process(delta):
	# spin the coin slowly
	rotate_y(delta * 2)

func _on_body_entered(body):
	# only the player picks up coins
	if body.name != "ProtoController":
		return
	get_tree().current_scene.add_coin()
	print("Coin collected")
	queue_free()
