extends CharacterBody3D

const SPEED = 2.5
const SEE_DISTANCE = 8.0     # zombie notices the player inside this distance
const BITE_DISTANCE = 1.2    # zombie can bite the player inside this distance
const BITE_DAMAGE = 10       # health the player loses per bite
const BITE_TIME = 1.0        # seconds between two bites
const KNOCKBACK_POWER = 6.0  # how hard a hit pushes the zombie back
const PATH_TIME = 0.3        # how often the way to the player is updated

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var main = null
var player = null
var agent = null
var bite_timer = 0.0
var path_timer = 0.0
var knockback = Vector3.ZERO
var noticed = false

var health = 3
var dead = false

@onready var model = $Model

func _ready():
	# the player's sword looks for zombies in this group
	add_to_group("zombies")
	main = get_tree().current_scene
	# find the player in the main scene
	player = main.get_node_or_null("ProtoController")
	if player == null:
		print("Player not found")
	# the agent finds a way around walls and pillars
	agent = NavigationAgent3D.new()
	agent.path_desired_distance = 0.6
	agent.target_desired_distance = 0.6
	add_child(agent)

func _physics_process(delta):
	# a dead zombie does nothing
	if dead:
		return

	# gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	# count the bite timer down
	bite_timer -= delta

	var direction = Vector3.ZERO
	if player != null:
		# direction and distance to the player, ignoring height
		var to_player = player.global_position - global_position
		to_player.y = 0
		var distance = to_player.length()

		# growl once when the zombie first notices the player
		if distance < SEE_DISTANCE and not noticed:
			noticed = true
			main.play_sound_at(main.growl_sound, global_position)
		elif distance >= SEE_DISTANCE:
			noticed = false

		if distance < BITE_DISTANCE:
			# close enough: face the player and bite every BITE_TIME seconds
			rotation.y = atan2(to_player.x, to_player.z)
			if bite_timer <= 0:
				bite_timer = BITE_TIME
				main.damage_player(BITE_DAMAGE)
		elif distance < SEE_DISTANCE:
			direction = get_chase_direction(to_player, delta)

	if direction != Vector3.ZERO:
		velocity.x = direction.x * SPEED + knockback.x
		velocity.z = direction.z * SPEED + knockback.z
		# turn the zombie to face where it walks
		rotation.y = atan2(direction.x, direction.z)
		model.play_clip("run")
	else:
		velocity.x = knockback.x
		velocity.z = knockback.z
		model.play_clip("idle")

	# the push from a hit slowly fades away
	knockback = knockback.move_toward(Vector3.ZERO, 20.0 * delta)

	move_and_slide()

# works out which way to walk to reach the player
func get_chase_direction(to_player, delta):
	# until the walking map is ready, walk straight at the player
	if not main.nav_ready:
		return to_player.normalized()

	# update the target every PATH_TIME seconds
	path_timer -= delta
	if path_timer <= 0:
		path_timer = PATH_TIME
		agent.target_position = player.global_position

	# if there is no path, walk straight at the player
	if agent.is_navigation_finished():
		return to_player.normalized()

	# walk to the next point of the path, ignoring height
	var next_spot = agent.get_next_path_position()
	var way = next_spot - global_position
	way.y = 0
	if way.length() < 0.05:
		return to_player.normalized()
	return way.normalized()

# the player's sword calls this
func take_damage(amount):
	# if the zombie is already dead, stop here
	if dead:
		return
	health -= amount
	print("Zombie health: ", health)

	# play the hurt sound where the zombie is
	main.play_sound_at(main.hurt_sound, global_position)

	# push the zombie away from the player
	if player != null:
		var push = global_position - player.global_position
		push.y = 0
		knockback = push.normalized() * KNOCKBACK_POWER

	if health <= 0:
		die()

func die():
	dead = true
	print("Zombie died")
	queue_free()
