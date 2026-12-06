extends CharacterBody3D

const SPEED = 2.5
const SEE_DISTANCE = 8.0     # zombie notices the player inside this distance
const BITE_DISTANCE = 1.2    # zombie can bite the player inside this distance
const BITE_DAMAGE = 10       # health the player loses per bite
const BITE_TIME = 1.0        # seconds between two bites

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var player = null
var bite_timer = 0.0

var health = 3
var dead = false

@onready var model = $Model

func _ready():
	# find the player in the main scene
	player = get_tree().current_scene.get_node_or_null("ProtoController")
	if player == null:
		print("Player not found")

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

		if distance < BITE_DISTANCE:
			# close enough: face the player and bite every BITE_TIME seconds
			rotation.y = atan2(to_player.x, to_player.z)
			if bite_timer <= 0:
				bite_timer = BITE_TIME
				get_tree().current_scene.damage_player(BITE_DAMAGE)
		elif distance < SEE_DISTANCE:
			direction = to_player.normalized()

	if direction != Vector3.ZERO:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		# turn the zombie to face the player
		rotation.y = atan2(direction.x, direction.z)
		model.play_clip("run")
	else:
		velocity.x = 0
		velocity.z = 0
		model.play_clip("idle")

	move_and_slide()

# the player's weapon calls this
func take_damage(amount):
	# if the zombie is already dead, stop here
	if dead:
		return
	health -= amount
	print("Zombie health: ", health)
	if health <= 0:
		die()

func die():
	dead = true
	print("Zombie died")
	queue_free()
