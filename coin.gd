extends Area3D

# how many coins this item is worth
@export var worth = 1
# turn this off for things that should not spin
@export var spin = true
# a trap chest: how many zombies jump out when it is opened (0 = no trap)
@export var ambush_count = 0
# the zombie scene that the trap uses
@export var zombie_scene: PackedScene

var collected = false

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
	# take it only once
	if collected:
		return
	collected = true

	var main = get_tree().current_scene
	main.add_coin(worth)
	print("Picked up ", worth, " coin(s)")

	# a trap chest lets zombies out
	if ambush_count > 0 and zombie_scene != null:
		main.show_message("It's a trap!", 2.5)
		# zombies are added a moment later, after the physics step ends
		call_deferred("spawn_ambush")
	else:
		queue_free()

func spawn_ambush():
	var main = get_tree().current_scene
	var player = main.get_node_or_null("ProtoController")

	# the direction from the chest to the player, flat on the floor
	var forward = Vector3(0, 0, 1)
	if player != null:
		var way = player.global_position - global_position
		way.y = 0
		if way.length() > 0.1:
			forward = way.normalized()

	for i in range(ambush_count):
		# spread the zombies a little to the left and right
		var angle = 0.0
		if ambush_count > 1:
			angle = lerp(-0.8, 0.8, float(i) / (ambush_count - 1))
		var spot = global_position + forward.rotated(Vector3.UP, angle) * 3.0

		var zombie = zombie_scene.instantiate()
		# these zombies are faster and weaker, and notice the player at once
		zombie.speed = 3.2
		zombie.health = 2
		zombie.see_distance = 25.0
		main.add_child(zombie)
		zombie.global_position = Vector3(spot.x, 0.1, spot.z)

	# the chest is gone after it is opened
	queue_free()
