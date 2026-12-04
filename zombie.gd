extends CharacterBody3D

const SPEED = 2.5
const SEE_DISTANCE = 8.0     # zombie notices the player inside this distance
const CATCH_DISTANCE = 1.0   # zombie catches the player inside this distance

var gravity = ProjectSettings.get_setting("physics/3d/default_gravity")
var player = null
var caught = false

@onready var model = $Model

func _ready():
	# find the player in the main scene
	player = get_tree().current_scene.get_node_or_null("ProtoController")
	if player == null:
		print("Player not found")

func _physics_process(delta):
	# gravity
	if not is_on_floor():
		velocity.y -= gravity * delta

	var direction = Vector3.ZERO
	if player != null:
		# direction and distance to the player, ignoring height
		var to_player = player.global_position - global_position
		to_player.y = 0
		var distance = to_player.length()

		if distance < CATCH_DISTANCE and not caught:
			caught = true
			print("Zombie caught the player")
		elif distance < SEE_DISTANCE and distance > CATCH_DISTANCE:
			direction = to_player.normalized()

	if direction != Vector3.ZERO:
		velocity.x = direction.x * SPEED
		velocity.z = direction.z * SPEED
		# turn the zombie to face the player (add PI if it walks backwards)
		rotation.y = atan2(direction.x, direction.z)
		model.play_clip("run")
	else:
		velocity.x = 0
		velocity.z = 0
		model.play_clip("idle")

	move_and_slide()
