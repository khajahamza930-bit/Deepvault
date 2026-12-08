extends Area3D

# how much health this plate gives back
@export var heal_amount = 30

func _ready():
	# connect only if it is not connected already
	if not body_entered.is_connected(_on_body_entered):
		body_entered.connect(_on_body_entered)

func _process(delta):
	# spin the plate slowly
	rotate_y(delta * 2)

func _on_body_entered(body):
	# only the player picks it up
	if body.name != "ProtoController":
		return
	var main = get_tree().current_scene
	# if health is already full, leave the plate for later
	if main.player_health >= 100:
		return
	main.heal_player(heal_amount)
	print("Healed ", heal_amount)
	queue_free()
