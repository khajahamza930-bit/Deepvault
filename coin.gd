extends Area3D

# how many coins this item is worth
@export var worth = 1
# turn this off for things that should not spin
@export var spin = true

func _ready():
	# main.gd counts everything in the coins group
	add_to_group("coins")
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _process(delta):
	# spin the item slowly
	if spin:
		rotate_y(delta * 2)

func _on_body_entered(body):
	# only the player picks things up
	if body.name != "ProtoController":
		return
	get_tree().current_scene.add_coin(worth)
	print("Picked up ", worth, " coin(s)")
	queue_free()
